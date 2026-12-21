import { hashDomain, maxUint256, type PublicClient } from 'viem';
import { CONTRACTS } from '../../lib/borrow-contract';
import { USDG } from '../../lib/usdg-borrow';

const WAD = 10n ** 18n;
export const owner = '0x1111111111111111111111111111111111111111';
const exchange = '0xf7ab3619841813FFdb84aE0c8cAA2E31573d53d2';
const oracle = '0xD3F55480CFC3B3a47084d7E8c82a430a128aDf4b';
const domain = { name: 'Fixture SPY', version: '1', chainId: 46630n, verifyingContract: CONTRACTS.spyToken };
const domainTypes = { EIP712Domain: [
	{ name: 'name', type: 'string' }, { name: 'version', type: 'string' },
	{ name: 'chainId', type: 'uint256' }, { name: 'verifyingContract', type: 'address' },
] } as const;
const json = (value: unknown) => JSON.parse(JSON.stringify(value, (_, v) => typeof v === 'bigint' ? v.toString() : v));
type Call = { functionName: string; address: string; args?: readonly unknown[] };
type Held = { amount: string; resolve: () => void };
export const fixture = {
	usdgAnswer: '100000000',
	walletCalls: [] as { method: string; params?: unknown }[],
	simulations: [] as Record<string, any>[],
	unexpected: [] as string[],
	held: [] as Held[],
	holdAmounts: [] as string[],
	holdAll: false,
	pending: 0,
	queries: 0,
	feeReads: [] as string[],
	completedFees: [] as string[],
	release(amount?: string) {
		if (amount === undefined) { this.holdAll = false; this.holdAmounts = []; }
		else this.holdAmounts = this.holdAmounts.filter(a => a !== amount);
		const release = this.held.filter(h => amount === undefined || h.amount === amount);
		this.held = this.held.filter(h => !release.includes(h));
		release.forEach(h => h.resolve());
	},
};
declare global { interface Window { openingFixture: typeof fixture } }
window.openingFixture = fixture;

function unexpected(message: string): never {
	fixture.unexpected.push(message);
	throw new Error(message);
}

async function readContract({ functionName: name, address, args = [] }: Call): Promise<unknown> {
	if (name === 'predictOpenTroveUpfrontFee') {
		const amount = String(args[1]);
		fixture.feeReads.push(amount);
		if (fixture.holdAll || fixture.holdAmounts.includes(amount)) {
			await new Promise<void>(resolve => fixture.held.push({ amount, resolve }));
		}
		fixture.completedFees.push(amount);
		// Chain boundary fixture: same integer fee formula as the documented pool,
		// not a replacement for the production capacity/Max/quote algorithms.
		const principal = args[1] as bigint;
		const rate = args[2] as bigint;
		const average = (100_000n * WAD * (5n * 10n ** 16n) + principal * rate) / (100_000n * WAD + principal);
		return principal * average * 7n / (365n * WAD);
	}
	const values: Record<string, unknown> = {
		MCR: 11n * WAD / 10n, CCR: 15n * WAD / 10n,
		getEntireBranchColl: 10_000n * WAD, getEntireBranchDebt: 100_000n * WAD,
		activePool: CONTRACTS.activePool, hasBeenShutDown: false,
		aggRecordedDebt: 100_000n * WAD, calcPendingAggInterest: 0n,
		aggWeightedDebtSum: 100_000n * WAD * (5n * 10n ** 16n),
		allowance: maxUint256, size: 0n, nonces: 0n,
		exchange, usdg: USDG, boldToken: CONTRACTS.boldToken,
		troveManager: CONTRACTS.troveManager, borrowerOperations: CONTRACTS.borrowerOperations,
		WETH: CONTRACTS.weth, priceFeed: oracle, priceScale: 10n ** 12n, oracleScale: 10n ** 8n,
		latestRoundData: [1n, BigInt(fixture.usdgAnswer), 1n, 1n, 1n],
		eip712Domain: ['0x0f', domain.name, domain.version, domain.chainId, domain.verifyingContract, `0x${'0'.repeat(64)}`, []],
		DOMAIN_SEPARATOR: hashDomain({ domain, types: domainTypes }),
	};
	if (name === 'balanceOf') return address.toLowerCase() === USDG.toLowerCase() ? 1_000_000n * 10n ** 6n : 100n * WAD;
	if (name === 'collToken') return address.toLowerCase() === exchange.toLowerCase() ? USDG : CONTRACTS.spyToken;
	if (name === 'decimals') return address.toLowerCase() === USDG.toLowerCase() ? 6 : address.toLowerCase() === oracle.toLowerCase() ? 8 : 18;
	if (name in values) return values[name];
	return unexpected(`Unexpected readContract: ${name}`);
}

// Only the external client is aliased; production readBranchState, permit,
// quoteOpening, USDG wiring checks and the Max solver run unmodified.
export const robinhoodPublicClient = {
	chain: { id: 46630 },
	async getChainId() { return 46630; },
	async getBlock() { return { number: 10n, hash: `0x${'a'.repeat(64)}`, timestamp: 1_800_000_000n }; },
	async getBalance() { return WAD; },
	async readContract(call: Call) {
		fixture.pending++;
		try { return await readContract(call); } finally { fixture.pending--; }
	},
	async simulateContract(request: Call) {
		if (request.functionName === 'fetchPrice') return { result: [500n * WAD, false] };
		if (!['openTroveWithRawETHPermit', 'openTroveWithRawETHPermitSwap'].includes(request.functionName)) return unexpected(`Unexpected simulation: ${request.functionName}`);
		fixture.simulations.push(json(request));
		return { request, result: 1n };
	},
	async estimateContractGas() { return 100_000n; },
	async waitForTransactionReceipt() { return unexpected('Broadcast must never succeed'); },
} as unknown as PublicClient;

export const provider = {
	async request(call: { method: string; params?: unknown }) {
		fixture.walletCalls.push(json(call));
		switch (call.method) {
			case 'eth_accounts': case 'eth_requestAccounts': return [owner];
			case 'eth_chainId': return '0xb626';
			case 'eth_signTypedData_v4':
				// Structurally valid dummy bytes, NOT a signature or private key.
				// Allows real ABI construction to reach the rejecting send boundary.
				return `0x${'11'.repeat(64)}1b`;
			case 'eth_sendTransaction': throw Object.assign(new Error('Fixture rejected transaction; nothing broadcast'), { code: 4001 });
			default: return unexpected(`Unexpected wallet method: ${call.method}`);
		}
	},
};
