'use client';
import { usePathname } from 'next/navigation';
import { useSpyPrice } from '../lib/use-spy-price';
import { money } from '../lib/format';
import { setThemeMode, useThemeMode } from '../lib/theme-mode';
import { useHydrated } from '../lib/use-hydrated';
import { TokenIcon } from './token-icon';

// Inline rather than a file in /public so the glyph inherits `currentColor`
// and picks up the link's hover state without a second copy of the asset.
function XLogo() {
  return (
    <svg viewBox="0 0 24 24" width="14" height="14" fill="currentColor" aria-hidden="true">
      <path d="M18.244 2.25h3.308l-7.227 8.26 8.502 11.24H16.17l-5.214-6.817L4.99 21.75H1.68l7.73-8.835L1.254 2.25H8.08l4.713 6.231zm-1.161 17.52h1.833L7.084 4.126H5.117z" />
    </svg>
  );
}

// One FUSD redeems for a dollar of collateral. Shown until FUSD has a market.
const FUSD_REDEMPTION_USD = 1;

// Keep the release source link, but display the deployed commit's date.
const COMMIT_DATE = process.env.NEXT_PUBLIC_COMMIT_DATE;
const RELEASE_TAG = process.env.NEXT_PUBLIC_RELEASE_TAG;

function VersionStamp() {
  if (!COMMIT_DATE) return null;
  const label = <>Updated at <time dateTime={COMMIT_DATE}>{COMMIT_DATE}</time></>;
  if (!RELEASE_TAG) {
    return <span className="site-footer__version">{label}</span>;
  }
  return (
    <a
      className="site-footer__version"
      href={`https://github.com/fluidity-money/florin.so/tree/${encodeURIComponent(RELEASE_TAG)}`}
      target="_blank"
      rel="noopener noreferrer"
    >
      {label}
    </a>
  );
}

// Day and night. The thumb's position is drawn from <html data-theme> in CSS,
// so it is already on the right side before this component hydrates.
function ThemeSwitch() {
  const dark = useThemeMode() === 'dark';
  return (
    <button
      type="button"
      role="switch"
      className="theme-switch"
      aria-checked={dark}
      aria-label="Dark mode"
      onClick={() => setThemeMode(dark ? 'light' : 'dark')}
    >
      <span className="theme-switch__thumb" aria-hidden="true" />
      <svg className="theme-switch__icon theme-switch__icon--sun" viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" aria-hidden="true">
        <circle cx="12" cy="12" r="4" />
        <path d="M12 2.5v2.5M12 19v2.5M2.5 12H5M19 12h2.5M5.3 5.3l1.8 1.8M16.9 16.9l1.8 1.8M5.3 18.7l1.8-1.8M16.9 7.1l1.8-1.8" />
      </svg>
      <svg className="theme-switch__icon theme-switch__icon--moon" viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
        <path d="M20 14.5A8.5 8.5 0 0 1 9.5 4a8.5 8.5 0 1 0 10.5 10.5z" />
      </svg>
    </button>
  );
}

export function Footer() {
  const path = usePathname();
  const hydrated = useHydrated();
  const { price, live } = useSpyPrice();

  // Landing page only. The route is only trusted after hydration.
  if (!hydrated || path !== '/') return null;

  return (
    <footer className="site-footer">
      <div className="site-footer__inner">
        <div className="site-footer__start">
          <a
            className="site-footer__social"
            href="https://x.com/FlorinProtocol"
            target="_blank"
            rel="noopener noreferrer"
            aria-label="Florin on X"
          >
            <XLogo />
          </a>
          <VersionStamp />
      <a
        className="site-footer__link"
        href="https://status.florin.so"
        target="_blank"
        rel="noopener noreferrer"
      >
        Status
      </a>
      <a
        className="site-footer__link"
        href="https://docs.florin.so/common-errors/"
        target="_blank"
        rel="noopener noreferrer"
      >
        Support
      </a>
        </div>

        <div className="site-footer__end">
          <div className="site-footer__prices">
            <span
              className="site-footer__price"
              title={live ? 'SPY oracle price · ONCHAIN' : 'SPY oracle price · UNAVAILABLE'}
            >
              <TokenIcon symbol="SPY" size={18} />
              SPY
              <strong>{live ? `$${money(price)}` : '—'}</strong>
            </span>
            {/* FUSD has no market yet, so this is what the protocol redeems it
                for, not a traded price. */}
            <span className="site-footer__price" title="FUSD redemption value">
              <TokenIcon symbol="FUSD" size={18} />
              FUSD
              <strong>${money(FUSD_REDEMPTION_USD)}</strong>
            </span>
          </div>
          <ThemeSwitch />
        </div>
      </div>
    </footer>
  );
}
