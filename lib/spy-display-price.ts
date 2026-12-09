import { formatUnits } from 'viem';

// Query.spyPrice is Amount! (a decimal integer string). Its resolver reads
// SPYPriceFeed.lastGoodPrice(), which is normalized to 18 decimals, not the
// aggregator's native decimals. Never use this optimistic value for risk checks.
export function graphSpyDisplayPrice(raw: unknown): number | null {
	if (typeof raw !== 'string' || !/^\d{1,78}$/.test(raw)) return null;
	const amount = BigInt(raw);
	if (amount <= 0n || amount >= 2n ** 256n) return null;
	const price = Number(formatUnits(amount, 18));
	return Number.isFinite(price) && price > 0 ? price : null;
}
