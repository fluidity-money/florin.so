import { getAddress, isAddress, parseAbi, zeroAddress, type Address, type PublicClient } from 'viem';
import { CONTRACTS } from './borrow-contract';

// BorrowerOperations.InterestBatchManager and Types/LatestBatchData.sol.
export const openingBatchAbi = parseAbi([
	'function BCR() view returns (uint256)',
	'function getInterestBatchManager(address account) view returns ((uint128 minInterestRate, uint128 maxInterestRate, uint256 minInterestRateChangePeriod))',
	'function getLatestBatchData(address manager) view returns ((uint256 totalDebtShares, uint256 entireDebtWithoutRedistribution, uint256 entireCollWithoutRedistribution, uint256 accruedInterest, uint256 recordedDebt, uint256 annualInterestRate, uint256 weightedRecordedDebt, uint256 annualManagementFee, uint256 accruedManagementFee, uint256 weightedRecordedBatchManagementFee, uint256 lastDebtUpdateTime, uint256 lastInterestRateAdjTime))',
]);

export function openingBatchSelection(input: string, enabled: boolean, loanToken: string, accounts: boolean) {
	if (!enabled || !input.trim()) return { address: undefined, error: null };
	if (!isAddress(input.trim()) || input.trim().toLowerCase() === zeroAddress) return { address: undefined, error: 'Enter a valid nonzero batch-manager address.' };
	if (loanToken === 'USDG') return { address: undefined, error: 'Batch selection is not supported for USDG opening. Select FUSD or clear the manager.' };
	if (accounts) return { address: undefined, error: 'Batch selection is not supported by account-based opening. Clear the manager to continue.' };
	return { address: getAddress(input.trim()), error: null };
}

export async function readOpeningBatch(client: Pick<PublicClient, 'readContract'>, address: Address, blockNumber: bigint) {
	const registration = await client.readContract({ address: CONTRACTS.borrowerOperations, abi: openingBatchAbi, functionName: 'getInterestBatchManager', args: [address], blockNumber });
	if (registration.maxInterestRate === 0n) throw new Error('This address is not a registered batch manager for SPY.');
	const [data, buffer] = await Promise.all([
		client.readContract({ address: CONTRACTS.troveManager, abi: openingBatchAbi, functionName: 'getLatestBatchData', args: [address], blockNumber }),
		client.readContract({ address: CONTRACTS.borrowerOperations, abi: openingBatchAbi, functionName: 'BCR', blockNumber }),
	]);
	return { ...data, address, buffer };
}

export type OpeningBatch = Awaited<ReturnType<typeof readOpeningBatch>>;

export function requireSameOpeningBatch(previous?: OpeningBatch, fresh?: OpeningBatch) {
	if (previous?.address !== fresh?.address || previous?.annualInterestRate !== fresh?.annualInterestRate || previous?.annualManagementFee !== fresh?.annualManagementFee) {
		throw new Error('Batch manager terms changed. Review the refreshed interest rate and management fee before submitting.');
	}
}
