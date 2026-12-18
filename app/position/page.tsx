import type { Metadata } from 'next';
import { pageMetadata } from '../../lib/page-metadata';
import { ManagePosition } from '../../components/manage-position';
import { fetchFlorinMarkets } from '../../lib/florin-graph';

export const metadata: Metadata = {
  ...pageMetadata(
    'Manage position | Florin',
    'Manage your Florin borrowing position, collateral, debt and interest rate on Robinhood Chain.',
  ),
  robots: { index: false, follow: true },
};

// No page header: the component carries its own title, matching /open and
// /stability.
export default async function PositionPage({ searchParams }: {
  searchParams: Promise<{ position?: string | string[] }>;
}) {
  const { position } = await searchParams;
  const markets = await fetchFlorinMarkets();
  return <ManagePosition initialMarkets={markets} requestedPosition={position === undefined ? null : typeof position === 'string' ? position : ''} />;
}
