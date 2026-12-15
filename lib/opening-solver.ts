import { MIN_DEBT } from './borrow-contract';
import { OPENING_STEP, openingFeeLowerBound } from './opening-capacity';

const WAD = 10n ** 18n;
const UINT256_MAX = (1n << 256n) - 1n;

// Find the highest cent allowed by the local lower-fee envelope before RPC checks.
function openingPrincipalUpperBound(capacity: bigint, feeDebt: bigint, weightedDebt: bigint, rate: bigint) {
	let low = 0n;
  let high = capacity / OPENING_STEP;
  // At most 256 local bigint iterations. Find an upper bound on the highest
  // executable cent, then check actual contract predictions descending from it.
  while (low < high) {
    const mid = (low + high + 1n) / 2n;
    const principal = mid * OPENING_STEP;
    if (principal + openingFeeLowerBound(principal, feeDebt, weightedDebt, rate) <= capacity) low = mid;
    else high = mid - 1n;
  }
	return low;
}

export async function solveOpeningMax(capacity: bigint, feeDebt: bigint, weightedDebt: bigint, rate: bigint, predict: (principal: bigint) => Promise<bigint>) {
	if (capacity < 0n || capacity > UINT256_MAX || feeDebt < 0n || weightedDebt < 0n || rate < 1n) throw new Error('Invalid opening solver inputs.');
	if (capacity < MIN_DEBT) return 0n;
	let low = openingPrincipalUpperBound(capacity, feeDebt, weightedDebt, rate);
  // Usually one RPC: the envelope differs by < principal * 7 / (365 * 1e18)
  // wei. Bound pathological magnitudes explicitly; never return an approximation.
  for (let calls = 0; calls < 256 && low > 0n; calls++, low--) {
    const principal = low * OPENING_STEP;
    const fee = await predict(principal);
    if (fee < openingFeeLowerBound(principal, feeDebt, weightedDebt, rate)) throw new Error('Opening fee model changed.');
    if (principal + fee <= capacity && principal + fee >= MIN_DEBT) return principal;
    // The continuous (unfloored-rate) fee is a monotone upper envelope.
    // If even it is below the minimum, no smaller principal can open a trove.
    const upperFee = principal * (weightedDebt + principal * rate) * 7n / ((feeDebt + principal) * 365n * WAD);
    if (principal + upperFee < MIN_DEBT) return 0n;
  }
  if (low === 0n) return 0n;
  throw new Error('Exact opening Max could not be resolved. Try a smaller collateral amount.');
}

