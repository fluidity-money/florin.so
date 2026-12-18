import type { Metadata } from 'next';
import { pageMetadata } from '../../lib/page-metadata';
import { MultiplyForm } from '../../components/multiply-form';
import { fetchFlorinMarkets } from '../../lib/florin-graph';

export const metadata: Metadata = pageMetadata(
  'Leverage SPY Stock Tokens on Robinhood Chain | Florin',
  'Explore leveraged SPY Stock Token exposure on Robinhood Chain. Choose your leverage and interest rate, and review borrowing costs and liquidation risk.',
  '/leverage',
);

// Market data carries the average interest rate the rate box compares against.
export default async function LeveragePage() {
  const markets = await fetchFlorinMarkets();
  return <MultiplyForm initialMarkets={markets} />;
}
