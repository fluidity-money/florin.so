import type { Metadata } from 'next';
import { pageMetadata } from '../../lib/page-metadata';
import { StabilityPool } from '../../components/stability-pool';
import { fetchFlorinMarkets } from '../../lib/florin-graph';

export const metadata: Metadata = pageMetadata(
  'FUSD Stability Pool: Rewards and Risks | Florin',
  'Explore the FUSD Stability Pool on Robinhood Chain. Learn how borrower interest and SPY liquidations fund variable rewards, and review the risks.',
  '/stability',
);

export default async function StabilityPage() {
  const markets = await fetchFlorinMarkets();
  return <StabilityPool initialMarkets={markets} />;
}
