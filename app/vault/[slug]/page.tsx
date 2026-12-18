import type { Metadata } from 'next';
import { pageMetadata } from '../../../lib/page-metadata';
import { notFound } from 'next/navigation';
import { getMockStrategy } from '../../../lib/mock-vaults';
import { VaultDetail } from '../../../components/vault-detail';

export const metadata: Metadata = {
  ...pageMetadata(
    'Demo vault strategy | Florin',
    'Explore a Florin demo vault strategy with fictitious performance and balance figures. This is a preview, not a live investment product.',
  ),
  robots: { index: false, follow: true },
};

export default async function VaultStrategyPage({ params }: { params: Promise<{ slug: string }> }) {
  const { slug } = await params;
  const strategy = getMockStrategy(slug);
  if (!strategy) notFound();
  return <VaultDetail key={strategy.slug} strategy={strategy} />;
}
