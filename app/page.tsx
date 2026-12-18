import type { Metadata } from 'next';
import { pageMetadata } from '../lib/page-metadata';

import { Landing } from '../components/landing/landing';
import { fetchFlorinMarkets } from '../lib/florin-graph';
import { graphSpyDisplayPrice } from '../lib/spy-display-price';

export const metadata: Metadata = pageMetadata(
  'Borrow against SPY Stock Tokens | Florin',
  'Try borrowing FUSD against SPY Stock Tokens on Robinhood Chain. Choose your interest rate and explore liquidation risk before connecting a wallet.',
  '/',
);

export default async function HomePage() {
  const markets = await fetchFlorinMarkets();
  const initialSpyPrice = graphSpyDisplayPrice(markets.spyPrice);
  return <Landing markets={markets} initialSpyPrice={initialSpyPrice} />;
}
