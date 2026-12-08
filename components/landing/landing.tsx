'use client';

import Link from 'next/link';
import { useEffect, useRef, useState, type MouseEvent } from 'react';
import { OpenPositionForm } from '../open-position-form';
import { MarketsClient } from '../markets-client';
import { parseDisplayNumber, spyMarket, type FlorinMarkets } from '../../lib/florin-markets';
import { useFlorinMarkets } from '../../lib/use-florin-markets';
import { useSpyPrice } from '../../lib/use-spy-price';
import { captureEvent } from '../../lib/analytics';
import { Calculators } from './calculators';
import { goToBorrowForm } from './scroll';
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

	const faucetClick = (source: string) => () => captureEvent('faucet_link_clicked', { source, destination_host: 'faucet.florin.so' });
	const productClick = (product: string, source: string, destination: string) => () =>
		captureEvent('product_cta_clicked', { product, source, destination });
	const borrowClick = (source: string) => (event: MouseEvent) => {
		event.preventDefault();
		captureEvent('product_cta_clicked', { product: 'borrow', source, destination: '#borrow' });
		goToBorrowForm();
	};

	return (
		<div className={s.page}>
			<section className={s.hero} id="borrow" aria-label="Borrow FUSD against SPY">
				<OpenPositionForm initialMarkets={markets} showNotes={false} collapsible />
				<div className={s.heroLinks}>
					<a href={FAUCET} onClick={faucetClick('landing_hero')}>No SPY yet? Get 100 free testnet SPY ↗</a>
					<a href="#calculators">See what you could earn ↓</a>
				</div>
			</section>

			<section className={s.section} aria-labelledby="landing-stats">
				<div>
					<h2 className={s.h2} id="landing-stats">People are already borrowing.</h2>
					<div className={s.ctaRow}>
						<Link className={s.btn} href="/open" onClick={productClick('borrow', 'landing_stats', '/open')}>Start borrowing →</Link>
					</div>
				</div>
				<Stats items={stats} />
			</section>

			<nav className="home-action-grid" aria-label="Products">
				<Link href="/open" className="card home-action" onClick={productClick('borrow', 'landing_cards', '/open')}>
					<span className="card__row">
						<span className="card__title">Borrow</span>
						<span className="card__arrow">→</span>
					</span>
					<span className="card__body">Mint FUSD against your collateral at whatever interest rate you want</span>
				</Link>
				<Link href="/multiply" className="card home-action" onClick={productClick('multiply', 'landing_cards', '/multiply')}>
					<span className="card__row">
						<span className="card__title">Multiply</span>
						<span className="card__arrow">→</span>
					</span>
					<span className="card__body">Increase your exposure to tokenized equities and their dividends with a single click</span>
				</Link>
				<Link href="/stability" className="card home-action" onClick={productClick('earn', 'landing_cards', '/stability')}>
					<span className="card__row">
						<span className="card__title">Earn with FUSD</span>
						<span className="card__arrow">→</span>
					</span>
					<span className="card__body">Deposit FUSD to earn protocol revenues and liquidation proceeds</span>
				</Link>
			</nav>

			<MarketsClient initialData={markets} />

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
						<h3>Borrow FUSD</h3>
						<p>Deposit SPY, choose how much FUSD to borrow and set your own interest rate. One transaction.</p>
						<div className={s.ctaRow}>
							<a className={s.btn} href="#borrow" onClick={borrowClick('landing_steps')}>Borrow now ↑</a>
						</div>
					</li>
					<li className={s.step}>
						<span className={s.stepNum}>03</span>
						<h3>Earn or Multiply</h3>
						<p>Put your FUSD to work in the Stability Pool, or turn your SPY into up to 6x SPY exposure.</p>
						<div className={s.ctaRow}>
							<Link className={`${s.btn} ${s.btnGhost}`} href="/stability" onClick={productClick('earn', 'landing_steps', '/stability')}>Earn</Link>
							<Link className={`${s.btn} ${s.btnGhost}`} href="/multiply" onClick={productClick('multiply', 'landing_steps', '/multiply')}>Multiply</Link>
						</div>
					</li>
				</ol>
			</section>

			{/* The original home hero, kept as the closing band: same painting, scrim and copy. */}
			<section className={`hero ${s.closer}`} aria-labelledby="landing-closer">
				<div className="hero__bg" aria-hidden="true" />
				<div className="hero__scrim" aria-hidden="true" />
				<div className="hero__inner">
					<span className="hero__badge">
						Built on
						<img className="hero__badge-logo" src="/robinhood-chain.svg" alt="Robinhood Chain" />
					</span>
					<h2 className="hero__title" id="landing-closer">Never sell a share.</h2>
					<p className="hero__lead">
						Florin is a lending market for tokenized equities. Deposit SPY as
						collateral, mint FUSD, and borrow dollars without giving up your
						position or the dividends it pays.
					</p>
					<div className="hero__cta">
						<div className="hero__cta-row">
							<a className="hero__btn hero__btn--solid" href="#borrow" onClick={borrowClick('landing_closer')}>Borrow</a>
							<Link className="hero__btn hero__btn--ghost" href="/stability" onClick={productClick('earn', 'landing_closer', '/stability')}>Earn with FUSD</Link>
							<a className="hero__btn hero__btn--faucet" href={FAUCET} onClick={faucetClick('landing_closer')}>
								<span className="hero__btn-spark" aria-hidden="true">✦</span>
								Florin SPY Faucet
								<span className="hero__btn-arrow" aria-hidden="true">↗</span>
							</a>
						</div>
					</div>
				</div>
			</section>
		</div>
	);
}

// Numbers count up once, the first time the row scrolls into view.
function Stats({ items }: { items: { label: string; value: number | null; format: (n: number) => string }[] }) {
	const ref = useRef<HTMLDivElement>(null);
	const [progress, setProgress] = useState(0);

	useEffect(() => {
		const el = ref.current;
		if (!el) return;
		if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
			setProgress(1);
			return;
		}
		let frame = 0;
		const observer = new IntersectionObserver(([entry]) => {
			if (!entry.isIntersecting) return;
			observer.disconnect();
			const start = performance.now();
			const tick = (now: number) => {
				const t = Math.min(1, (now - start) / 1400);
				setProgress(1 - (1 - t) ** 3);
				if (t < 1) frame = requestAnimationFrame(tick);
			};
			frame = requestAnimationFrame(tick);
		}, { threshold: 0.4 });
		observer.observe(el);
		return () => {
			observer.disconnect();
			cancelAnimationFrame(frame);
		};
	}, []);

	return (
		<div className={s.stats} ref={ref}>
			{items.map(({ label, value, format }) => (
				<div className={s.stat} key={label}>
					<div className={s.statLabel}>{label}</div>
					<div className={s.statValue}>
						{/* Screen readers get the final figure, not the animation. */}
						<span aria-hidden="true">{value === null ? '—' : format(value * progress)}</span>
						<span className={s.srOnly}>{value === null ? 'Not available' : format(value)}</span>
					</div>
				</div>
			))}
		</div>
	);
}
