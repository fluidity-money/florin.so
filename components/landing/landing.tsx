'use client';

import Link from 'next/link';
import { useEffect, useRef, useState, type MouseEvent } from 'react';
import { OpenPositionForm } from '../open-position-form';
import { parseDisplayNumber, parseDisplayPercent, spyMarket, type FlorinMarkets } from '../../lib/florin-markets';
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

const percent = (n: number | null) => (n === null ? '—' : `${(n * 100).toFixed(2)}%`);

const FAUCET = 'https://faucet.florin.so';

// Borrow-first landing: the real borrow form opens the page, and everything
// below it is there to answer "what would that do for me?" and send the
// reader back up to the form.
export function Landing({ markets, initialSpyPrice }: { markets: FlorinMarkets; initialSpyPrice: number | null }) {
	const live = useFlorinMarkets(markets);
	const { borrow, earn } = spyMarket(live);
	const { price } = useSpyPrice(initialSpyPrice);
	const borrowRate = parseDisplayPercent(borrow?.avgRatePa);
	const earnApr = aprFraction(earn?.apr7dAvg);
	const deposited = parseDisplayNumber(borrow?.deposited);

	const stats: { label: string; value: number | null; format: (n: number) => string }[] = [
		{ label: 'Collateral deposited', value: deposited !== null && price > 0 ? deposited * price : null, format: big },
		{ label: 'FUSD borrowed', value: parseDisplayNumber(borrow?.debtIssued), format: big },
		{ label: 'In the Stability Pool', value: parseDisplayNumber(earn?.poolSize), format: big },
		{ label: 'Average borrow rate', value: borrowRate, format: (n) => percent(n) },
		{ label: 'Earn APR, 7-day average', value: earnApr, format: (n) => percent(n) },
	];

	const faucetClick = (source: string) => () => captureEvent('faucet_link_clicked', { source, destination_host: 'faucet.florin.so' });
	const borrowClick = (source: string) => (event: MouseEvent) => {
		event.preventDefault();
		captureEvent('product_cta_clicked', { product: 'borrow', source, destination: '#borrow' });
		goToBorrowForm();
	};

	return (
		<div className={s.page}>
			<section className={s.hero} id="borrow" aria-label="Borrow FUSD against SPY">
				<div className={s.pitch}>
					<div className={s.paint} aria-hidden="true" />
					<div>
						<span className={s.badge}>
							Built on
							<img src="/robinhood-chain.svg" alt="Robinhood Chain" />
						</span>
						<h1 className={s.title}>Never sell a share.</h1>
						<p className={s.lead}>
							Borrow dollars against your SPY in one transaction. Keep the upside, keep the dividends, and pay
							back whenever you like.
						</p>
						<div className={s.pitchLinks}>
							<a href={FAUCET} onClick={faucetClick('landing_hero')}>No SPY yet? Get 100 free testnet SPY ↗</a>
							<a href="#calculators">See what your SPY can do ↓</a>
						</div>
					</div>
					<ul className={s.hooks}>
						<li><strong>90.9%</strong><span>Borrow up to this much of your SPY&apos;s value</span></li>
						<li><strong>{percent(borrowRate)}</strong><span>Average borrow rate, and you pick yours</span></li>
						<li><strong>{percent(earnApr)}</strong><span>Earn APR on FUSD, 7-day average</span></li>
					</ul>
				</div>
				<div className={s.formCol}>
					<OpenPositionForm initialMarkets={markets} />
				</div>
			</section>

			<section className={s.section} aria-labelledby="landing-stats">
				<div>
					<p className={s.kicker}>Live on Robinhood Chain testnet</p>
					<h2 className={s.h2} id="landing-stats">People are already borrowing.</h2>
				</div>
				<Stats items={stats} />
			</section>

			<section className={s.section} id="calculators" aria-labelledby="landing-calc">
				<div>
					<p className={s.kicker}>Calculators</p>
					<h2 className={s.h2} id="landing-calc">Do the math before you connect.</h2>
					<p className={s.sub}>Move the sliders to see what you could borrow, earn or multiply at today&apos;s numbers.</p>
				</div>
				<Calculators spyPrice={price} borrowRate={borrowRate} earnApr={earnApr} />
			</section>

			<section className={s.section} aria-labelledby="landing-steps">
				<div>
					<p className={s.kicker}>Get started</p>
					<h2 className={s.h2} id="landing-steps">Three steps. A few minutes.</h2>
				</div>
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
							<Link className={`${s.btn} ${s.btnGhost}`} href="/stability" onClick={() => captureEvent('product_cta_clicked', { product: 'earn', source: 'landing_steps', destination: '/stability' })}>Earn</Link>
							<Link className={`${s.btn} ${s.btnGhost}`} href="/multiply" onClick={() => captureEvent('product_cta_clicked', { product: 'multiply', source: 'landing_steps', destination: '/multiply' })}>Multiply</Link>
						</div>
					</li>
				</ol>
			</section>

			<section className={s.closer} aria-labelledby="landing-closer">
				<div className={s.paint} aria-hidden="true" />
				<h2 className={s.title} id="landing-closer">Keep your SPY. Spend the dollars.</h2>
				<p className={s.lead}>Borrow FUSD against SPY on Robinhood Chain in one transaction.</p>
				<div className={s.ctaRow}>
					<a className={`${s.btn} ${s.btnLight}`} href="#borrow" onClick={borrowClick('landing_closer')}>Borrow against SPY ↑</a>
					<a className={`${s.btn} ${s.btnGlass}`} href={FAUCET} onClick={faucetClick('landing_closer')}>Get free testnet SPY ↗</a>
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
