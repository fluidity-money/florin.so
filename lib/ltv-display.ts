import { formatUnits } from 'viem';

// Display only. Never feed graph ratios into capacity, fees, or transaction guards.
export function displayMaxLtv(rpcMcr: bigint | undefined, graphMcr: unknown): number | null {
	let amount = rpcMcr;
	if (amount === undefined) {
		if (typeof graphMcr !== 'string' || !/^\d{1,78}$/.test(graphMcr)) return null;
		amount = BigInt(graphMcr);
	}
	if (amount < 10n ** 18n || amount >= 2n ** 256n) return null;
	return 100 / Number(formatUnits(amount, 18));
}
