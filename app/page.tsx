import type { Metadata } from 'next';

import { Landing } from '../components/landing/landing';
import { fetchFlorinMarkets } from '../lib/florin-graph';
import { graphSpyDisplayPrice } from '../lib/spy-display-price';

export const metadata: Metadata = {
	title: 'Borrow without selling a share -- Florin',
};

export default async function HomePage() {
	const markets = await fetchFlorinMarkets();
	const initialSpyPrice = graphSpyDisplayPrice(markets.spyPrice);
	return <Landing markets={markets} initialSpyPrice={initialSpyPrice} />;
}
