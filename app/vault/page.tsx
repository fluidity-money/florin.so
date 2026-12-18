import type { Metadata } from 'next';
import { pageMetadata } from '../../lib/page-metadata';
import { Vault } from '../../components/vault';

export const metadata: Metadata = {
  ...pageMetadata(
    'Vault | Florin',
    'Preview demo vault strategies on Florin. Displayed strategy returns and balances are fictitious, not live investment results.',
  ),
  robots: { index: false, follow: true },
};

export default function VaultPage() {
  return <Vault />;
}
