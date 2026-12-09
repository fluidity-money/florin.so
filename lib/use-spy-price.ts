'use client';

import { formatUnits } from 'viem';
import { useBranchState } from './use-branch-state';
import { OPENING_MAX_AGE_MS } from './opening-capacity';
import { useFlorinMarkets } from './use-florin-markets';
import { graphSpyDisplayPrice } from './spy-display-price';

const EMPTY_MARKETS = { borrowDetails: [], earnRewards: [] };

export interface SpyPrice {
	price: number;
	live: boolean;
	change24h: number | null;
}

export function useSpyPrice(initialPrice: number | null = null): SpyPrice {
	const markets = useFlorinMarkets(EMPTY_MARKETS);
	const query = useBranchState();
	// React Query retains the last successful snapshot on refresh failure.
	// Graph prices are display-only and never overwrite a validated RPC price.
	const fallback = graphSpyDisplayPrice(markets.spyPrice)
		?? (initialPrice !== null && Number.isFinite(initialPrice) && initialPrice > 0 ? initialPrice : 0);
	const age = query.data ? Date.now() - query.data.readAt : Infinity;
	return {
		price: query.data ? Number(formatUnits(query.data.price, 18)) : fallback,
		live: !query.isError && age >= 0 && age <= OPENING_MAX_AGE_MS,
		change24h: null,
	};
}
