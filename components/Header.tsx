'use client';

import { ErrorSupport } from './error-support';
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { useHydrated } from '../lib/use-hydrated';
import { useId, useState } from 'react';
import { useWallet } from './wallet/wallet';
import { Button } from './ui';
import { captureEvent } from '../lib/analytics';

const NAV = [
  { href: '/', label: 'Borrow' },
  { href: '/leverage', label: 'Leverage' },
  { href: '/stability', label: 'Earn' },
  { href: '/position', label: 'Manage' },
];

// Address and network in one control, because they answer the same question:
// which account am I acting as, and on what. Three separate pills spent the
// whole right-hand side of the header on a chain name that is the same on
// every visit.
//
// Quiet when correct: a dot and the truncated address, with the full chain
// name on hover. Loud when not: the pill turns red and says so, which is the
// only moment the network is worth a reader's attention. Clicking opens the
// account sheet, including network selection and disconnect.
//
// SDK details stay behind the lazy wallet backend.
function ReownAccountControl({ short }: { short: string }) {
  const wallet = useWallet();
  const net = wallet.chainName ?? null;
  // No network yet reads as wrong rather than right: better to prompt than to
  // imply a connection that is not there.
  const onExpected = wallet.onExpectedChain;

  return (
    <button
      type="button"
      className={onExpected ? 'account-pill' : 'account-pill account-pill--wrong'}
      title={net ? `Connected to ${net}` : 'No network selected'}
      onClick={() => {
        captureEvent('wallet_account_opened', { current_chain: net ?? 'none' });
        void wallet.openAccount?.();
      }}
    >
      <span className="account-pill__dot" aria-hidden="true" />
      <span className="account-pill__text">{onExpected ? <ShortAddress short={short} /> : 'Wrong network'}</span>
    </button>
  );
}

// Phones show only the start of the address, so the header fits one row.
function ShortAddress({ short }: { short: string }) {
  return (
    <>
      <span className="site-header__wide">{short}</span>
      <span className="site-header__narrow">{short.slice(0, 6)}</span>
    </>
  );
}

export function Header() {
  const w = useWallet();
  const path = usePathname();
  // The active link is only marked after hydration; see useHydrated.
  const activePath = useHydrated() ? path : null;
  const [walletError, setWalletError] = useState(false);
  const accountPopupId = useId();

  async function toggleWallet() {
    setWalletError(false);
    if (w.connected) {
      try {
        await w.disconnect();
        captureEvent('wallet_disconnected', { source: 'header', route: path, wallet_kind: w.kind });
      } catch {
        setWalletError(true);
      }
      return;
    }

    captureEvent('wallet_connection_requested', { source: 'header', route: path, wallet_kind: w.kind });
    try {
      await w.connect();
      captureEvent('wallet_connection_succeeded', { source: 'header', route: path, wallet_kind: w.kind });
    } catch {
      setWalletError(true);
      captureEvent('wallet_connection_failed', { source: 'header', route: path, wallet_kind: w.kind });
    }
  }

  return (
    <header className="site-header">
      <div className="site-header__row">
        <Link href="/" className="brand" aria-label="Florin home">
          <span className="brand__mark" aria-hidden="true" />
          <span className="brand__name">Florin</span>
        </Link>

        <nav className="site-nav" aria-label="Main">
          {NAV.map((n) => (
            <Link
              key={n.href}
              href={n.href}
              className={activePath === n.href ? 'site-nav__link site-nav__link--active' : 'site-nav__link'}
            >
              {n.label}
            </Link>
          ))}
        </nav>

        <div className="site-header__conn">
          {w.connected ? (
            w.kind === 'reown' ? <ReownAccountControl short={w.short ?? 'Wallet'} /> : (
              <>
                <button type="button" className="account-pill" popoverTarget={accountPopupId} aria-haspopup="dialog">
                  <span className="account-pill__text"><ShortAddress short={w.short ?? 'Wallet'} /></span>
                </button>
                <div id={accountPopupId} popover="auto" role="dialog" aria-label="Wallet account" className="wallet-account-popup">
                  <p>{w.short ?? 'Wallet'}</p>
                  {walletError && <p role="alert">Could not disconnect. Please try again.<ErrorSupport /></p>}
                  <Button onClick={() => void toggleWallet()}>Disconnect</Button>
                </div>
              </>
            )
          ) : (
            <>
              {walletError && <span role="alert">Wallet unavailable<ErrorSupport /></span>}
              <Button data-connect-wallet={true} variant="primary" disabled={w.connecting} onClick={() => void toggleWallet()}>
                {w.connecting ? 'Opening' : 'Connect'}<span className="site-header__wide"> wallet</span>{w.connecting && '…'}
              </Button>
            </>
          )}
        </div>
      </div>
    </header>
  );
}