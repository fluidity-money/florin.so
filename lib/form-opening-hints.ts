import { BaseError, type PublicClient } from 'viem';
import { CONTRACTS, getApproxHintBatched, multiTroveGetterAbi, sortedTrovesAbi } from './borrow-contract';

// Each step reads a whole position (~31k gas), so a page stays well under
// the 50M gas Robinhood's public RPC allows per eth_call.
const SORTED_WALK_PAGE = 1000n;

type HintClient = Pick<PublicClient, 'readContract'>;

// Keep these reads out of the client's multicall batching. Inside a multicall
// a revert loses its RPC message, so the fallback check below can't recognise
// it, and every batched call shares one 50M gas cap. viem's readContract
// forwards `batch` to `call` but leaves it out of its parameter types.
const UNBATCHED = { batch: false } as const;

/** Resolve insertion hints without sampling an empty sorted-trove list. */
export async function getFormOpeningHints(
	client: HintClient,
	rateWei: bigint,
	troveCount: bigint,
) {
	if (troveCount <= 0n) return { upperHint: 0n, lowerHint: 0n };
	const approxHint = await getApproxHintBatched(client, rateWei, troveCount);
	try {
		return await findInsertPosition(client, rateWei, approxHint);
	} catch (sampledError) {
		// Inspect the underlying RPC failure, not viem's generic contract wrapper:
		// even an internal RPC error can be labelled "contract reverted".
		const cause = sampledError instanceof BaseError ? sampledError.walk() : sampledError;
		const message = cause && typeof cause === 'object' && 'message' in cause ? cause.message : undefined;
		if (typeof message !== 'string'
			|| !/execution reverted|out of gas|gas required exceeds allowance/i.test(message)) {
			throw sampledError;
		}
		// A new position goes after every position at the same rate. When the
		// sampled hint lands inside a long run at that rate (thousands sit at
		// the default rate), walking to the run's end exceeds the RPC gas cap.
		try {
			return await walkToInsertPosition(client, rateWei);
		} catch (fallbackError) {
			throw new AggregateError(
				[sampledError, fallbackError],
				'Opening hint lookup and its paginated fallback both failed.',
				{ cause: fallbackError },
			);
		}
	}
}

async function findInsertPosition(client: HintClient, rateWei: bigint, hint: bigint) {
	const [upperHint, lowerHint] = await client.readContract({
		address: CONTRACTS.sortedTroves,
		abi: sortedTrovesAbi,
		functionName: 'findInsertPosition',
		args: [rateWei, hint, hint],
		...UNBATCHED,
	});
	return { upperHint, lowerHint };
}

// Page up from the lowest rate to the page where rates reach `rateWei`, then
// let the contract ascend the last stretch from a position below it.
async function walkToInsertPosition(client: HintClient, rateWei: bigint) {
	const tail = await client.readContract({ address: CONTRACTS.sortedTroves, abi: sortedTrovesAbi, functionName: 'getLast' });
	let start = tail;
	let below = 0n;
	while (start !== 0n) {
		const [page, next] = await client.readContract({
			address: CONTRACTS.multiTroveGetter,
			abi: multiTroveGetterAbi,
			functionName: 'getDebtPerInterestRateAscending',
			args: [0n, start, SORTED_WALK_PAGE],
			...UNBATCHED,
		});
		if (page[0].interestRate >= rateWei) break;
		below = start;
		if (page[page.length - 1].interestRate >= rateWei) break;
		start = next;
	}
	if (below === 0n) return { upperHint: tail, lowerHint: 0n };
	return findInsertPosition(client, rateWei, below);
}
