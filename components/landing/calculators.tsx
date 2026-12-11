'use client';

import Link from 'next/link';
import { useState, type ReactNode } from 'react';
import { money, xnum } from '../../lib/format';
import { MIN_COLLATERAL_RATIO } from '../../lib/protocol-constants';
import { captureEvent } from '../../lib/analytics';
import { LineChart } from './line-chart';
import { goToBorrowForm } from './scroll';
import s from './landing.module.css';

const usd = (n: number, decimals = 0) => `$${money(n, decimals)}`;
const signed = (n: number, decimals = 0) => `${n < 0 ? '−' : '+'}${usd(Math.abs(n), decimals)}`;
const signedPct = (n: number, decimals = 0) => `${n < 0 ? '−' : '+'}${Math.abs(n).toFixed(decimals)}%`;

type Tab = 'earn' | 'multiply';
const TABS: { id: Tab; label: string }[] = [
	{ id: 'earn', label: 'Earn' },
	{ id: 'multiply', label: 'Leverage' },
];

export function Calculators({ spyPrice, earnApr }: { spyPrice: number; earnApr: number | null }) {
	const [tab, setTab] = useState<Tab>('earn');
	return (
		<>
			<div className={s.tabs} role="tablist" aria-label="Calculators">
				{TABS.map(({ id, label }) => (
					<button
						key={id}
						type="button"
						role="tab"
						id={`calc-tab-${id}`}
						aria-selected={tab === id}
						aria-controls="calc-panel"
						className={s.tab}
						onClick={() => {
							setTab(id);
							captureEvent('landing_calculator_tab', { tab: id });
						}}
					>
						{label}
					</button>
				))}
			</div>
			<div id="calc-panel" role="tabpanel" aria-labelledby={`calc-tab-${tab}`}>
				{tab === 'earn' && <EarnCalc apr={earnApr} />}
				{tab === 'multiply' && <MultiplyCalc price={spyPrice} />}
			</div>
		</>
	);
}

function Amount({ label, hint, value, onChange, unit, min, max, step, id }: {
	label: string; hint?: ReactNode; value: string; onChange: (v: string) => void; unit: string; min: number; max: number; step: number; id: string;
}) {
	const n = xnum(value);
	return (
		<div className={s.field}>
			<div className={s.fieldHead}>
				<label className={s.fieldLabel} htmlFor={id}>{label}</label>
				{hint && <span className={s.fieldHint}>{hint}</span>}
			</div>
			<div className={s.amount}>
				<input id={id} inputMode="decimal" autoComplete="off" value={value} onChange={(e) => onChange(e.target.value)} />
				<span className={s.unit}>{unit}</span>
			</div>
			<input
				className={s.range}
				type="range"
				min={min}
				max={max}
				step={step}
				value={Math.min(max, Math.max(min, n))}
				onChange={(e) => onChange(e.target.value)}
				aria-label={`${label} slider`}
			/>
		</div>
	);
}

function Slider({ label, display, value, onChange, min, max, step, chips, id }: {
	label: string; display: string; value: number; onChange: (v: number) => void; min: number; max: number; step: number; chips?: { label: string; value: number }[]; id: string;
}) {
	return (
		<div className={s.field}>
			<div className={s.fieldHead}>
				<label className={s.fieldLabel} htmlFor={id}>{label}</label>
				<span className={s.headlineValue} style={{ fontSize: 'clamp(26px, 2.6vw, 34px)' }}>{display}</span>
			</div>
			<input id={id} className={s.range} type="range" min={min} max={max} step={step} value={value} onChange={(e) => onChange(Number(e.target.value))} />
			{chips && (
				<div className={s.chips}>
					{chips.map((chip) => (
						<button key={chip.label} type="button" className={s.chip} aria-pressed={value === chip.value} onClick={() => onChange(chip.value)}>
							{chip.label}
						</button>
					))}
				</div>
			)}
		</div>
	);
}

function Rows({ items }: { items: [string, ReactNode][] }) {
	return (
		<dl className={s.rows}>
			{items.map(([label, value]) => (
				<div key={label}><dt>{label}</dt><dd>{value}</dd></div>
			))}
		</dl>
	);
}

const PERIODS = [
	{ label: '1 month', months: 1 },
	{ label: '6 months', months: 6 },
	{ label: '1 year', months: 12 },
	{ label: '3 years', months: 36 },
];

function EarnCalc({ apr }: { apr: number | null }) {
	const [amount, setAmount] = useState('10000');
	const [months, setMonths] = useState(12);
	const [compound, setCompound] = useState(true);
	const p = xnum(amount);
	const r = apr ?? 0;
	const balance = (m: number) => (compound ? p * (1 + r / 12) ** m : p * (1 + (r * m) / 12));
	const end = balance(months);
	const earned = end - p;
	const steps = 48;
	const xs = Array.from({ length: steps + 1 }, (_, i) => (months * i) / steps);
	const formatX = (m: number) => (m === 0 ? 'Today' : m < 1.5 ? `Day ${Math.round(m * 30)}` : `Month ${Math.round(m)}`);
	const period = PERIODS.find((one) => one.months === months)?.label ?? `${months} months`;

	return (
		<div className={s.calc}>
			<div className={s.inputs}>
				<Amount id="calc-earn-fusd" label="I deposit" value={amount} onChange={setAmount} unit="FUSD" min={1000} max={100000} step={1000} />
				<div className={s.field}>
					<span className={s.fieldLabel}>For</span>
					<div className={s.chips}>
						{PERIODS.map((one) => (
							<button key={one.months} type="button" className={s.chip} aria-pressed={months === one.months} onClick={() => setMonths(one.months)}>
								{one.label}
							</button>
						))}
					</div>
				</div>
				<label className={s.toggle}>
					<input type="checkbox" checked={compound} onChange={(e) => setCompound(e.target.checked)} />
					Compound my rewards every month
				</label>
			</div>
			<div className={s.result} aria-live="polite">
				<div className={s.headline}>
					<span className={s.headlineLabel}>You could earn</span>
					<span className={s.headlineValue}>{apr !== null ? signed(earned) : '—'}</span>
					<span className={s.headlineNote}>
						in {period} at the current {apr !== null ? `${(apr * 100).toFixed(2)}%` : '—'} APR, ending with {apr !== null ? usd(end) : '—'}.
					</span>
				</div>
				{apr !== null && p > 0 && (
					<LineChart
						label={`Balance growing from ${usd(p)} to ${usd(end)} over ${period}`}
						xs={xs}
						formatX={formatX}
						formatY={(y) => (y >= 10000 ? `$${money(y / 1000, y % 1000 ? 1 : 0)}K` : usd(y))}
						height={200}
						zero={false}
						series={[
							{ name: 'Balance', color: 'var(--sp-biscay)', area: true, values: xs.map(balance) },
							{ name: 'Deposited', color: 'var(--gray-2)', dashed: true, values: xs.map(() => p) },
						]}
					/>
				)}
				<div className={s.ctaRow}>
					{/* Most visitors have no FUSD yet, so borrowing it comes first. The
							form is filled in with the amount this calculator shows. */}
					<a href="#borrow" className={s.btn} onClick={(e) => { e.preventDefault(); captureEvent('product_cta_clicked', { product: 'borrow', source: 'landing_calc_earn', destination: '#borrow' }); goToBorrowForm(p > 0 ? { fusd: String(Math.round(p)) } : undefined); }}>
						Borrow FUSD to start earning ↑
					</a>
					<Link href="/stability" className={s.textLink} onClick={() => captureEvent('product_cta_clicked', { product: 'earn', source: 'landing_calc_earn', destination: '/stability' })}>
						Already have FUSD? Start earning →
					</Link>
				</div>
				<p className={s.fine}>
					Earn pays you borrower interest and SPY from liquidations. This uses the current 7-day average testnet APR, which moves with borrowing and liquidations and isn&apos;t guaranteed.
				</p>
			</div>
		</div>
	);
}

function MultiplyCalc({ price }: { price: number }) {
	const [spy, setSpy] = useState('10');
	const [mult, setMult] = useState(3);
	const [move, setMove] = useState(10);
	const n = xnum(spy);
	const equity = n * price;
	const exposure = n * mult;
	const debt = equity * (mult - 1);
	// Liquidation once exposure * price / debt falls under the minimum ratio.
	const liqPrice = mult > 1 ? (MIN_COLLATERAL_RATIO * price * (mult - 1)) / mult : 0;
	const liqMove = price > 0 ? (liqPrice / price - 1) * 100 : -100;
	const liquidated = move <= liqMove;
	const gain = equity * mult * (move / 100);
	const hold = equity * (move / 100);
	const xs = Array.from({ length: 91 }, (_, i) => i - 40);

	return (
		<div className={s.calc}>
			<div className={s.inputs}>
				<Amount id="calc-multiply-spy" label="I have" value={spy} onChange={setSpy} unit="SPY" min={1} max={500} step={1}
					hint={price > 0 ? `${usd(price, 2)} per SPY` : undefined} />
				<Slider id="calc-multiply-x" label="Leverage" display={`${mult.toFixed(1)}x`} value={mult} onChange={setMult} min={1.1} max={6} step={0.1}
					chips={[{ label: '2x', value: 2 }, { label: '3x', value: 3 }, { label: '5x', value: 5 }]} />
				<Slider id="calc-multiply-move" label="If SPY moves" display={signedPct(move)} value={move} onChange={setMove} min={-40} max={50} step={1}
					chips={[{ label: '−10%', value: -10 }, { label: '+10%', value: 10 }, { label: '+25%', value: 25 }]} />
			</div>
			<div className={s.result} aria-live="polite">
				<div className={s.headline}>
					<span className={s.headlineLabel}>Your position {liquidated ? 'would be' : 'gains'}</span>
					<span className={`${s.headlineValue} ${liquidated ? s.bad : ''}`}>
						{price <= 0 ? '—' : liquidated ? 'Liquidated' : signed(gain)}
					</span>
					<span className={s.headlineNote}>
						{liquidated
							? `At ${mult.toFixed(1)}x, a ${Math.abs(liqMove).toFixed(0)}% drop in SPY liquidates the position.`
							: `${signedPct(mult * move)} on your SPY, versus ${signed(hold)} just holding it.`}
					</span>
				</div>
				{price > 0 && (
					<LineChart
						label={`Return at ${mult.toFixed(1)}x compared with holding SPY, for SPY moves from −40% to +50%`}
						xs={xs}
						formatX={(x) => `SPY ${signedPct(x)}`}
						formatY={(y) => signedPct(y)}
						marker={move}
						band={liqMove > -40 ? { from: -40, to: liqMove, label: 'Liquidation' } : undefined}
						height={200}
						series={[
							{ name: `Leverage ${mult.toFixed(1)}x`, color: 'var(--sp-biscay)', values: xs.map((x) => (x <= liqMove ? null : mult * x)) },
							{ name: 'Holding SPY', color: 'var(--gray-2)', dashed: true, values: xs.map((x) => x) },
						]}
					/>
				)}
				<Rows items={[
					['Exposure', `${money(exposure, 1)} SPY`],
					['Borrowed to buy it', price > 0 ? `${usd(debt)} FUSD` : '—'],
					['Liquidated if SPY falls below', price > 0 ? `${usd(liqPrice, 2)}, a ${Math.abs(liqMove).toFixed(0)}% drop` : '—'],
					['Just holding', price > 0 ? signed(hold) : '—'],
				]} />
				<div className={s.ctaRow}>
					<Link href="/leverage" className={s.btn} onClick={() => captureEvent('product_cta_clicked', { product: 'multiply', source: 'landing_calc_multiply', destination: '/leverage' })}>
						Leverage to {mult.toFixed(1)}x →
					</Link>
				</div>
				<p className={s.fine}>
					Simplified. Leaves out interest, the upfront fee and swap costs. Losses grow by the same multiple as gains.
				</p>
			</div>
		</div>
	);
}
