import { Landing } from '../components/landing/landing';
import { fetchFlorinMarkets } from '../lib/florin-graph';
import { fetchSpyDisplayPrice } from '../lib/spy-price-server';

export default async function HomePage() {
  const [markets, initialSpyPrice] = await Promise.all([fetchFlorinMarkets(), fetchSpyDisplayPrice()]);
  return <Landing markets={markets} initialSpyPrice={initialSpyPrice} />;
}
