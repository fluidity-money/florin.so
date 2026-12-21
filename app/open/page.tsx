import type { Metadata } from 'next';
import { pageMetadata } from '../../lib/page-metadata';
import { OpenPositionForm } from '../../components/open-position-form';
import { fetchFlorinMarkets } from '../../lib/florin-graph';

// The standalone borrow form is an alternative entry to the homepage product.
export const metadata: Metadata = pageMetadata(
  'Borrow FUSD against SPY Stock Tokens | Florin',
  'Open a loan against SPY Stock Tokens on Robinhood Chain. Set your collateral, FUSD borrowing amount and interest rate, and review liquidation risk.',
  '/',
);

// No page header: the form carries its own title, and a second heading above
// it just said the same thing twice.
export default async function OpenPage() {
  const markets = await fetchFlorinMarkets();
  return <OpenPositionForm initialMarkets={markets} allowBatchManager />;
}
