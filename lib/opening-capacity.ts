import { formatUnits, parseAbi, type Address, type PublicClient } from 'viem';
import { readOpeningBatch, type OpeningBatch } from './opening-batch';
import { CONTRACTS, hintHelpersAbi, priceFeedAbi, validatedOraclePrice, MIN_DEBT, validateOpenTrove, maxUpfrontFee } from './borrow-contract';

const WAD = 10n ** 18n;
export const OPENING_STEP = 10n ** 16n; // Max fills cents; manual input can retain wei precision.
export const OPENING_MAX_AGE_MS = 30_000;
const branchAbi = parseAbi([
  'function MCR() view returns (uint256)',
  'function CCR() view returns (uint256)',
  'function getEntireBranchColl() view returns (uint256)',
  'function getEntireBranchDebt() view returns (uint256)',
  'function activePool() view returns (address)',
  'function hasBeenShutDown() view returns (bool)',
]);
const poolAbi = parseAbi([
  'function aggRecordedDebt() view returns (uint256)',
  'function calcPendingAggInterest() view returns (uint256)',
  'function aggWeightedDebtSum() view returns (uint256)',
]);
type Client = Pick<PublicClient, 'getBlock' | 'readContract' | 'simulateContract'>;
export type OpeningState = {
  blockNumber: bigint; blockHash: string; readAt: number;
  price: bigint; mcr: bigint; ccr: bigint; collateral: bigint; debt: bigint;
  feeDebt: bigint; weightedDebt: bigint;
	batch?: OpeningBatch;
};

export type BranchState = Omit<OpeningState, 'feeDebt' | 'weightedDebt'> & { pool: `0x${string}` };

export async function readBranchState(client: Client): Promise<BranchState> {
  const readAt = Date.now();
  const block = await client.getBlock({ blockTag: 'latest' });
  if (block.number === null || !block.hash) throw new Error('Opening block unavailable.');
  const blockNumber = block.number;
  const read = <N extends 'MCR' | 'CCR' | 'getEntireBranchColl' | 'getEntireBranchDebt' | 'activePool' | 'hasBeenShutDown'>(functionName: N) =>
    client.readContract({ address: CONTRACTS.borrowerOperations, abi: branchAbi, functionName, blockNumber });
  const [oracle, mcr, ccr, collateral, debt, pool, shutDown] = await Promise.all([
    client.simulateContract({ address: CONTRACTS.spyPriceFeed, abi: priceFeedAbi, functionName: 'fetchPrice', blockNumber }),
    read('MCR'), read('CCR'), read('getEntireBranchColl'), read('getEntireBranchDebt'), read('activePool'), read('hasBeenShutDown'),
  ]);
  if (shutDown) throw new Error('This borrowing branch is shut down.');
  const state = { blockNumber, blockHash: block.hash, readAt, price: validatedOraclePrice(oracle.result), mcr, ccr, collateral, debt, pool };
  openingDebtCapacity(state, 0n); // Reject invalid parameters even before an amount is entered.
	// Validate the snapshot before publishing it independently of an amount quote.
	const canonical = await client.getBlock({ blockNumber });
	if (canonical.hash !== state.blockHash) throw new Error('Opening block changed. Refresh and review.');
	return requireOpeningQuote({ isError: false, data: state });
}

export async function readOpeningState(client: Client, branch?: BranchState, manager?: Address): Promise<OpeningState> {
	const state = requireOpeningQuote({ isError: false, data: branch ?? await readBranchState(client) });
	const { pool, blockNumber } = state;
	const [recorded, interest, weightedDebt] = await Promise.all([
		client.readContract({ address: pool, abi: poolAbi, functionName: 'aggRecordedDebt', blockNumber }),
		client.readContract({ address: pool, abi: poolAbi, functionName: 'calcPendingAggInterest', blockNumber }),
		client.readContract({ address: pool, abi: poolAbi, functionName: 'aggWeightedDebtSum', blockNumber }),
	]);
	const batch = manager ? await readOpeningBatch(client, manager, blockNumber) : undefined;
	const canonical = await client.getBlock({ blockNumber });
	if (canonical.hash !== state.blockHash) throw new Error('Opening block changed. Refresh and review.');
	return requireOpeningQuote({ isError: false, data: { ...state, batch, feeDebt: recorded + interest, weightedDebt } });
}

export function openingDebtCapacity(state: Pick<OpeningState, 'price' | 'mcr' | 'ccr' | 'collateral' | 'debt'>, deposit: bigint) {
  if (state.price <= 0n || state.mcr <= 0n || state.ccr <= 0n || deposit < 0n) throw new Error('Invalid opening capacity inputs.');
  const individual = deposit * state.price / state.mcr;
  const branch = (state.collateral + deposit) * state.price / state.ccr - state.debt;
  return branch <= 0n ? 0n : branch < individual ? branch : individual;
}

// HintHelpers -> ActivePool: floor((weightedDebt + principal * rate) /
// (recordedDebt + pendingInterest + principal)). The fee is NOT linear.
// Dropping the average-rate floor gives a continuous fee; subtracting one unit
// of rate gives a lower envelope. Its positive part is monotone for rate >= 1.
// This avoids assuming the rounded onchain fee itself is monotone at every wei.
export function openingFeeLowerBound(principal: bigint, feeDebt: bigint, weightedDebt: bigint, rate: bigint) {
  const denominator = feeDebt + principal;
  if (denominator === 0n) return 0n;
  const numerator = weightedDebt + principal * rate - denominator;
  return numerator <= 0n ? 0n : principal * numerator * 7n / (denominator * 365n * WAD);
}

export async function solveOpeningMax(...args: Parameters<typeof import('./opening-solver').solveOpeningMax>) {
  const { solveOpeningMax } = await import('./opening-solver');
  return solveOpeningMax(...args);
}

export function formatOpeningMax(amount: bigint) {
  const cents = amount / OPENING_STEP;
  return `${cents / 100n}.${(cents % 100n).toString().padStart(2, '0')}`;
}

export function validateOpeningAmount(deposit: bigint, principal: bigint, rate: bigint, fee: bigint, capacity: bigint) {
  // Shared legacy validation is principal-based. Normal opening must instead
  // use BorrowerOperations' entireDebt >= MIN_DEBT rule (leverage unchanged).
  const base = validateOpenTrove(deposit, principal + fee, rate);
  if (base) return principal + fee < MIN_DEBT ? `Total debt including the upfront fee must be at least ${formatUnits(MIN_DEBT, 18)} FUSD.` : base;
  if (principal <= 0n) return 'Enter an amount to borrow.';
  if (fee < 0n || principal + fee > capacity) return 'Amount exceeds the current individual or branch borrowing limit. Review the amount and try again.';
  return null;
}

export function requireOpeningQuote<T extends { readAt: number }>(query: { data?: T; isError: boolean }, now = Date.now()): T {
  if (query.isError || !query.data || now - query.data.readAt > OPENING_MAX_AGE_MS || now < query.data.readAt) throw new Error('Opening limits are unavailable or stale. Refresh and review before submitting.');
  return query.data;
}

export async function quoteOpening(client: Client, deposit: bigint, principal: bigint, rate: bigint, includeMax = true, manager?: Address) {
	// Submission always takes this uncached path, even when the UI snapshot is fresh.
	return quoteOpeningFromState(client, await readOpeningState(client, undefined, manager), deposit, principal, rate, includeMax);
}

export async function quoteOpeningFromState(client: Client, state: OpeningState, deposit: bigint, principal: bigint, rate: bigint, includeMax = true) {
	requireOpeningQuote({ isError: false, data: state });
	const batch = state.batch;
	const minimumOpeningRatio = state.mcr + (batch?.buffer ?? 0n);
	const capacity = openingDebtCapacity({ ...state, mcr: minimumOpeningRatio }, deposit);
	// HintHelpers replaces the batch's old weight and realizes its accrued fee.
	const feeDebt = state.feeDebt + (batch?.accruedManagementFee ?? 0n);
	const weightedDebt = batch ? state.weightedDebt - batch.weightedRecordedDebt + batch.entireDebtWithoutRedistribution * batch.annualInterestRate : state.weightedDebt;
	rate = batch?.annualInterestRate ?? rate;
	const predict = (amount: bigint) => batch
		? client.readContract({ address: CONTRACTS.hintHelpers, abi: hintHelpersAbi, functionName: 'predictOpenTroveAndJoinBatchUpfrontFee', args: [0n, amount, batch.address], blockNumber: state.blockNumber })
		: client.readContract({ address: CONTRACTS.hintHelpers, abi: hintHelpersAbi, functionName: 'predictOpenTroveUpfrontFee', args: [0n, amount, rate], blockNumber: state.blockNumber });
  const [fee, maxPrincipal] = await Promise.all([
    principal > 0n ? predict(principal) : Promise.resolve(0n),
    includeMax ? solveOpeningMax(capacity, feeDebt, weightedDebt, rate, predict) : Promise.resolve(0n),
  ]);
  // Number-pinned calls must also refer to the same canonical block across a reorg.
  const block = await client.getBlock({ blockNumber: state.blockNumber });
  if (block.hash !== state.blockHash) throw new Error('Opening block changed. Refresh and review.');
  return requireOpeningQuote({ isError: false, data: { ...state, minimumOpeningRatio, capacity, fee, maxPrincipal } });
}

export function reviewOpeningRefresh(previous: { capacity: bigint; fee: bigint }, fresh: { capacity: bigint; fee: bigint }, deposit: bigint, principal: bigint, rate: bigint) {
  const error = validateOpeningAmount(deposit, principal, rate, fresh.fee, fresh.capacity);
  if (error) throw new Error(error);
  // Harmless capacity changes must not force endless retries as interest accrues.
  // Keep the existing reviewed fee tolerance, but cap it to actual debt headroom.
  const reviewedFeeLimit = maxUpfrontFee(previous.fee);
  const headroom = fresh.capacity - principal;
  const feeLimit = headroom < reviewedFeeLimit ? headroom : reviewedFeeLimit;
  if (fresh.fee > feeLimit) throw new Error('Upfront fee changed beyond the reviewed limit. Review the refreshed amounts and submit again.');
  return feeLimit;
}
