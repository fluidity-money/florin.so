import 'server-only';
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
export async function fetchFlorinMarkets(): Promise<FlorinMarkets> {
  try {
    return await queryFlorinMarkets({ next: { revalidate: 60 } });
  } catch (error) {
    console.error('Unable to load cached Florin market data:', error);
    return { borrowDetails: [], earnRewards: [] };
  }
}
