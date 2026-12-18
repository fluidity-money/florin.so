'use client';

import Link from 'next/link';
import { useRef, type MouseEvent } from 'react';
import { OpenPositionForm } from '../open-position-form';
import { MarketsClient } from '../markets-client';
import { parseDisplayNumber, spyMarket, type FlorinMarkets } from '../../lib/florin-markets';
import { useFlorinMarkets } from '../../lib/use-florin-markets';
import { useSpyPrice } from '../../lib/use-spy-price';
import { captureEvent } from '../../lib/analytics';
import { Calculators } from './calculators';
import { goToBorrowForm } from './scroll';
import { usePastBorrowForm } from './use-past-borrow-form';
import s from './landing.module.css';

// The graph sends APRs either as "29.22%" or as a bare fraction.
function aprFraction(value: string | undefined): number | null {
  if (!value) return null;
  const trimmed = value.trim();
  const n = trimmed.endsWith('%') ? Number.parseFloat(trimmed) / 100 : Number.parseFloat(trimmed);
  return Number.isFinite(n) && n > 0 ? n : null;
}

// $1.87B, $443.8M, $12.4K: short enough for five figures across one row.
function big(n: number): string {
  const abs = Math.abs(n);
  if (abs >= 1e9) return `$${(n / 1e9).toFixed(2)}B`;
  if (abs >= 1e6) return `$${(n / 1e6).toFixed(1)}M`;
  if (abs >= 1e3) return `$${(n / 1e3).toFixed(1)}K`;
  return `$${n.toFixed(0)}`;
}

const FAUCET = 'https://faucet.florin.so';

// Four short answers, taken from the docs FAQ.
const FAQ = [
  {
    q: 'What is Florin?',
    a: 'A borrowing protocol on Robinhood Chain and a Liquity Friendly Fork. Deposit SPY Stock Tokens as collateral and borrow FUSD, a dollar stablecoin, without selling your SPY.',
  },
  {
    q: 'How much can I borrow?',
    a: "Up to 90.9% of your collateral's value, a collateral ratio of 110%. The minimum loan is 1,000 FUSD. Borrowing less gives you a buffer against liquidation.",
  },
  {
    q: 'What happens if SPY falls?',
    a: 'If your collateral falls below 110% of your debt, your loan can be liquidated. You keep the FUSD you borrowed. Add collateral or repay some debt to stay clear of it.',
  },
  {
    q: 'Can I try Florin without real funds?',
    a: 'Yes. Florin is live on Robinhood Chain testnet, where tokens have no value. Get testnet ETH from the Robinhood Chain faucet and 100 free SPY from the Florin faucet every 2 hours.',
  },
];

// Borrow-first landing: the real borrow form opens the page, and everything
// below it is there to answer "what would that do for me?" and send the
// reader back up to the form.
export function Landing({ markets, initialSpyPrice }: { markets: FlorinMarkets; initialSpyPrice: number | null }) {
  const live = useFlorinMarkets(markets);
  const { borrow, earn } = spyMarket(live);
  const { price } = useSpyPrice(initialSpyPrice);
  const earnApr = aprFraction(earn?.apr7dAvg);
  const deposited = parseDisplayNumber(borrow?.deposited);

  const stats: { label: string; value: number | null; format: (n: number) => string }[] = [
    { label: 'Collateral deposited', value: deposited !== null && price > 0 ? deposited * price : null, format: big },
    { label: 'FUSD borrowed', value: parseDisplayNumber(borrow?.debtIssued), format: big },
    { label: 'In the Stability Pool', value: parseDisplayNumber(earn?.poolSize), format: big },
  ];

  const formRef = useRef<HTMLDivElement>(null);
  const pastBorrowForm = usePastBorrowForm(formRef);
  const scrollDown = (event: MouseEvent) => {
    event.preventDefault();
    const smooth = !window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    document.getElementById('stats')?.scrollIntoView({ behavior: smooth ? 'smooth' : 'auto', block: 'start' });
  };

  const faucetClick = (source: string) => () => captureEvent('faucet_link_clicked', { source, destination_host: 'faucet.florin.so' });
  const productClick = (product: string, source: string, destination: string) => () =>
    captureEvent('product_cta_clicked', { product, source, destination });
  const borrowClick = (source: string) => (event: MouseEvent) => {
    event.preventDefault();
    captureEvent('product_cta_clicked', { product: 'borrow', source, destination: '#borrow' });
    goToBorrowForm();
  };

  return (
    <div className={s.page} data-past-borrow-form={pastBorrowForm}>
      <div className={s.heroBg} aria-hidden="true" />
      <section className={s.hero} id="borrow" aria-label="Borrow FUSD against SPY" data-landing-hero>
        <div className={s.borrowForm} ref={formRef}>
          <OpenPositionForm initialMarkets={markets} showNotes={false} collapsible animateLoanToken={false} />
        </div>
        <div className={s.heroLinks}>
          <a href={FAUCET} onClick={faucetClick('landing_hero')}>No SPY yet? Get 100 free testnet SPY ↗</a>
        </div>
        <a className={s.scrollCue} href="#stats" onClick={scrollDown}>
          Scroll to learn more
          <span className={s.scrollArrow} aria-hidden="true">↓</span>
        </a>
      </section>

      <section className={s.split} id="stats" aria-labelledby="landing-about">
        <div className={s.about}>
          <span className={s.badge}>
            Built on
            {/* alt carries the wordmark, so the badge reads "Built on Robinhood Chain". */}
            <img className={s.badgeLogo} src="/robinhood-chain.svg" alt="Robinhood Chain" />
          </span>
          <h2 className={s.h2} id="landing-about">Never sell a share.</h2>
          <p className={s.aboutLead}>
            Florin is a lending market for tokenized equities. Deposit the S&P 500 ETF token
            (SPY) as collateral, mint FUSD, and borrow dollars without giving up your
            position or the dividends it pays.
          </p>
          <a className={s.btn} href="#borrow" onClick={borrowClick('landing_about')}>Borrow now ↑</a>
        </div>
        <Stats items={stats} />
      </section>


      <section className={s.section} id="calculators" aria-labelledby="landing-calc">
        <h2 className={s.h2} id="landing-calc">Do the math before you connect.</h2>
        <Calculators spyPrice={price} earnApr={earnApr} />
      </section>

      <section className={s.section} aria-labelledby="landing-steps">
        <h2 className={s.h2} id="landing-steps">Three steps.</h2>
        <ol className={s.steps}>
          <li className={s.step}>
            <span className={s.stepNum}>01</span>
            <h3>Get testnet SPY</h3>
            <p>Claim 100 free SPY from the Florin faucet every 2 hours. Testnet tokens have no value, so nothing is at stake.</p>
            <div className={s.ctaRow}>
              <a className={`${s.btn} ${s.btnGhost}`} href={FAUCET} onClick={faucetClick('landing_steps')}>Open the faucet ↗</a>
            </div>
          </li>
          <li className={s.step}>
            <span className={s.stepNum}>02</span>
            <h3>Borrow or Leverage</h3>
            <p>Borrow FUSD against your SPY at a rate you set, or leverage your SPY up to 6x exposure in one click.</p>
            <div className={s.ctaRow}>
              <a className={s.btn} href="#borrow" onClick={borrowClick('landing_steps')}>Borrow now ↑</a>
              <Link className={`${s.btn} ${s.btnGhost}`} href="/leverage" onClick={productClick('multiply', 'landing_steps', '/leverage')}>Leverage</Link>
            </div>
          </li>
          <li className={s.step}>
            <span className={s.stepNum}>03</span>
            <h3>Earn with FUSD</h3>
            <p>Put your FUSD in the Stability Pool to earn borrower interest and liquidation proceeds.</p>
            <div className={s.ctaRow}>
              <Link className={`${s.btn} ${s.btnGhost}`} href="/stability" onClick={productClick('earn', 'landing_steps', '/stability')}>Earn</Link>
            </div>
          </li>
        </ol>
        {/* The live tables sit with the steps so the page answers "where do I go"
            right after "what do I do". */}
        <div className={s.marketsBlock}>
          <h2 className={s.h2} id="landing-markets">Live markets.</h2>
          <MarketsClient initialData={markets} />
        </div>
      </section>

      <section className={`${s.split} ${s.splitTop}`} aria-labelledby="landing-faq">
        <div className={s.about}>
          <h2 className={s.h2} id="landing-faq">FAQs.</h2>
          <a className={s.textLink} href="https://docs.florin.so/faq/" target="_blank" rel="noopener noreferrer" onClick={() => captureEvent('docs_link_clicked', { source: 'landing_faq' })}>
            More in the docs ↗
          </a>
        </div>
        <div className={s.faq}>
          {FAQ.map(({ q, a }) => (
            <details className={s.faqItem} key={q}>
              <summary>
                {q}
                <span className={s.faqIcon} aria-hidden="true" />
              </summary>
              <p>{a}</p>
            </details>
          ))}
        </div>
      </section>

      <section className={s.section} aria-labelledby="landing-connect">
        <h2 className={s.h2} id="landing-connect">Connect with us.</h2>
        <div className={s.connect}>
          <a
            className={s.connectCard}
            href="https://x.com/FlorinProtocol"
            target="_blank"
            rel="noopener noreferrer"
            onClick={() => captureEvent('social_follow_clicked', { account: 'florinprotocol', source: 'landing_connect' })}
          >
            <svg className={s.connectIcon} viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
              <path d="M18.244 2.25h3.308l-7.227 8.26 8.502 11.24H16.17l-5.214-6.817L4.99 21.75H1.68l7.73-8.835L1.254 2.25H8.08l4.713 6.231zm-1.161 17.52h1.833L7.084 4.126H5.117z" />
            </svg>
            <span className={s.connectTitle}>Stay connected</span>
            <span className={s.connectBody}>Follow @FlorinProtocol on X for news and updates.</span>
          </a>
          <a
            className={s.connectCard}
            href="https://docs.florin.so"
            target="_blank"
            rel="noopener noreferrer"
            onClick={() => captureEvent('docs_link_clicked', { source: 'landing_connect' })}
          >
            <svg className={s.connectIcon} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
              <path d="M4 5.5A2.5 2.5 0 0 1 6.5 3H20v15H6.5A2.5 2.5 0 0 0 4 20.5z" />
              <path d="M4 20.5A2.5 2.5 0 0 0 6.5 23H20v-5" />
            </svg>
            <span className={s.connectTitle}>Docs</span>
            <span className={s.connectBody}>How Florin works, from your first loan to liquidations.</span>
          </a>
          <a
            className={s.connectCard}
            href="https://blog.florin.so"
            target="_blank"
            rel="noopener noreferrer"
            onClick={() => captureEvent('blog_link_clicked', { source: 'landing_connect' })}
          >
            <svg className={s.connectIcon} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
              <path d="M4 4.5h12.5V20H6a2 2 0 0 1-2-2z" />
              <path d="M16.5 9H20v9a2 2 0 0 1-2 2h-1.5M7.5 8.5h5.5M7.5 12h5.5M7.5 15.5h3.5" />
            </svg>
            <span className={s.connectTitle}>Blog</span>
            <span className={s.connectBody}>Learn how DeFi works in the Florin Field Guide.</span>
          </a>
          <a
            className={`${s.connectCard} ${s.connectHalf}`}
            href="https://calendly.com/florin-bd/15min"
            target="_blank"
            rel="noopener noreferrer"
            onClick={() => captureEvent('talk_to_team_clicked', { source: 'landing_connect' })}
          >
            <svg className={s.connectIcon} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
              <rect x="3" y="4.5" width="18" height="16.5" rx="2.5" />
              <path d="M3 9.5h18M8 2.5v4M16 2.5v4" />
            </svg>
            <span className={s.connectTitle}>Talk to the team</span>
            <span className={s.connectBody}>Book a 15-minute call with the Florin team.</span>
          </a>
          <a
            className={`${s.connectCard} ${s.connectHalf} ${s.connectFaucet}`}
            href={FAUCET}
            target="_blank"
            rel="noopener noreferrer"
            onClick={faucetClick('landing_connect')}
          >
            <svg className={s.connectIcon} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
              <path d="M12 3s-7 8-7 12a7 7 0 0 0 14 0c0-4-7-12-7-12Z" />
            </svg>
            <span className={s.connectTitle}>Get Testnet SPY</span>
            <span className={s.connectBody}>Get free testnet SPY from the Florin faucet.</span>
          </a>
        </div>
      </section>
    </div>
  );
}

// Render the actual graph totals in HTML; visibility never depends on JS or scroll.
function Stats({ items }: { items: { label: string; value: number | null; format: (n: number) => string }[] }) {
  return (
    <div className={s.stats}>
      {items.map(({ label, value, format }) => (
        <div className={s.stat} key={label}>
          <div className={s.statLabel}>{label}</div>
          <div className={s.statValue}>
            {value === null ? '—' : format(value)}
          </div>
        </div>
      ))}
    </div>
  );
}
