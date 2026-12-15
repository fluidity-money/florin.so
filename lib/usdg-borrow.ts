import { parseUnits, maxUint256, type Address } from 'viem';
import type { OpeningState } from './opening-capacity';

// Default USDG zapper deployment; an environment override is validated at runtime.
export const USDG_ZAPPER = (process.env.NEXT_PUBLIC_USDG_ZAPPER_ADDRESS || '0xfE1dc1e65aa7CF4D35BdF46326d3a9C92b01101d') as Address;
export const USDG = '0x15470D3791D7179FeA1b9a82c5E64Eed3e057168' as const;
export type UsdgState = {
	decimals: number; answer: bigint; priceScale: bigint; oracleScale: bigint;
	liquidity: bigint; allowance: bigint;
};
export type BorrowState = OpeningState & { swap?: UsdgState };
export function usdgOutput(principal: bigint, swap: UsdgState) {
	return principal * swap.oracleScale / (swap.answer * swap.priceScale);
}
export function usdgPrincipal(output: bigint, swap: UsdgState) {
	const principal = (output * swap.answer * swap.priceScale + swap.oracleScale - 1n) / swap.oracleScale;
	if (output < 0n || principal > maxUint256 || usdgOutput(principal, swap) < output) throw new Error('Invalid USDG amount.');
	return principal;
}
export function parseUsdgAmount(value: string, decimals: number) {
	if (!value.trim()) return 0n;
	if (!/^\d*(\.\d*)?$/.test(value) || (value.split('.')[1]?.length ?? 0) > decimals) throw new Error(`Enter a USDG amount with at most ${decimals} decimal places.`);
	const amount = parseUnits(value, decimals);
	if (amount > maxUint256) throw new Error('USDG amount is too large.');
	return amount;
}
export function validateUsdgSwap(principal: bigint, output: bigint, swap: UsdgState) {
	if (principal > swap.allowance) throw new Error('USDG zapper FUSD allowance is insufficient.');
	const proceeds = usdgOutput(principal, swap);
	if (proceeds < output) throw new Error('USDG price changed. Review the new FUSD debt before submitting.');
	if (proceeds > swap.liquidity) throw new Error('Insufficient USDG exchange liquidity for this swap.');
}

// Loading errors propagate through the query/action's existing failure path.
export async function readUsdgOpeningState(...args: Parameters<typeof import('./usdg-opening').readUsdgOpeningState>) {
  const { readUsdgOpeningState } = await import('./usdg-opening');
  return readUsdgOpeningState(...args);
}

export async function quoteUsdgOpening(...args: Parameters<typeof import('./usdg-opening').quoteUsdgOpening>) {
  const { quoteUsdgOpening } = await import('./usdg-opening');
  return quoteUsdgOpening(...args);
}
