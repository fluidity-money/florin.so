import 'server-only';
import { cache } from 'react';
import { withMarketCheckpoint } from './market-adjustments';

import { isFlorinMarkets, type FlorinMarkets } from './florin-markets';
import { fetchMarketResponse } from './market-response';

interface GraphResponse {
  extensions?: unknown;
  data?: unknown;
  errors?: { message: string }[];
}

type FlorinFetchOptions = RequestInit & {
  next?: { revalidate: number };
};

async function queryFlorinMarkets(options: FlorinFetchOptions): Promise<FlorinMarkets> {
  const response = await fetchMarketResponse({
    method: 'POST',
    // Bypass the GraphQL edge cache, independently of Next's data cache below.
    headers: { 'content-type': 'application/json', 'cache-control': 'no-cache' },
    ...options,
  });

  if (!response.ok) {
    throw new Error(`Florin GraphQL returned HTTP ${response.status}`);
  }

  const result = (await response.json()) as GraphResponse;
  if (result.errors?.length) {
    throw new Error(result.errors.map(({ message }) => message).join('; '));
  }
  if (!isFlorinMarkets(result.data)) {
    throw new Error('Florin GraphQL returned invalid market data');
  }

  return withMarketCheckpoint(result.data, result.extensions);
}

// Initial HTML uses Next's shared server data cache. A stale value can be served
// while the browser independently asks Florin GraphQL for the latest value.
// Layout and page share one snapshot per server render. Bound the cold-cache
// read so an unavailable graph cannot prevent the HTML shell from rendering.
export const fetchFlorinMarkets = cache(async (): Promise<FlorinMarkets> => {
  try {
    return await queryFlorinMarkets({ next: { revalidate: 60 }, signal: AbortSignal.timeout(5_000) });
  } catch (error) {
    console.error('Unable to load cached Florin market data:', error);
    return { borrowDetails: [], earnRewards: [] };
  }
});
