'use client';

import Link from 'next/link';
import { useState, type ReactNode } from 'react';
import { money, xnum } from '../../lib/format';
import { liquidationRisk } from '../../lib/protocol-math';
import { MIN_COLLATERAL_RATIO } from '../../lib/protocol-constants';
import { captureEvent } from '../../lib/analytics';
import { LineChart } from './line-chart';
import { goToBorrowForm } from './scroll';
import s from './landing.module.css';

const MAX_LTV = 1 / MIN_COLLATERAL_RATIO;
const MIN_LOAN = 1000;
const usd = (n: number, decimals = 0) => `$${money(n, decimals)}`;
const signed = (n: number, decimals = 0) => `${n < 0 ? '−' : '+'}${usd(Math.abs(n), decimals)}`;
const signedPct = (n: number, decimals = 0) => `${n < 0 ? '−' : '+'}${Math.abs(n).toFixed(decimals)}%`;
const RISK_CLASS = { low: s.ok, medium: s.warn, high: s.bad } as const;
const RISK_LABEL = { low: 'Low', medium: 'Medium', high: 'High' } as const;

type Tab = 'borrow' | 'earn' | 'multiply';
const TABS: { id: Tab; label: string }[] = [
	{ id: 'borrow', label: 'Borrow' },
	{ id: 'earn', label: 'Earn' },
	{ id: 'multiply', label: 'Multiply' },
];

export function Calculators({ spyPrice, borrowRate, earnApr }: { spyPrice: number; borrowRate: number | null; earnApr: number | null }) {
	const [tab, setTab] = useState<Tab>('borrow');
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
				{tab === 'borrow' && <BorrowCalc price={spyPrice} rate={borrowRate} />}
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

function BorrowCalc({ price, rate }: { price: number; rate: number | null }) {
	const [spy, setSpy] = useState('10');
	const [ltvPct, setLtvPct] = useState(50);
	const n = xnum(spy);
	const ltv = ltvPct / 100;
	const collateral = n * price;
	const loan = collateral * ltv;
	const yearly = rate !== null ? loan * rate : null;
	const liqPrice = price * ltv * MIN_COLLATERAL_RATIO;
	const drop = 1 - ltv * MIN_COLLATERAL_RATIO;
	const risk = liquidationRisk(ltv, MAX_LTV);
	const tooSmall = loan < MIN_LOAN;
	const riskColor = risk === 'low' ? 'var(--risk-ok)' : risk === 'medium' ? 'var(--risk-warn)' : 'var(--risk-bad)';

	return (
		<div className={s.calc}>
			<div className={s.inputs}>
				<Amount id="calc-borrow-spy" label="I have" value={spy} onChange={setSpy} unit="SPY" min={1} max={500} step={1}
					hint={price > 0 ? `${usd(price, 2)} per SPY` : undefined} />
				<Slider id="calc-borrow-ltv" label="Borrow this much of its value" display={`${ltvPct}%`} value={ltvPct} onChange={setLtvPct} min={10} max={85} step={1}
					chips={[{ label: 'Careful 30%', value: 30 }, { label: 'Balanced 50%', value: 50 }, { label: 'Bold 70%', value: 70 }]} />
				<div>
					<div className={s.meter} aria-hidden="true">
						<div className={s.meterFill} style={{ width: `${ltv * 100}%`, background: riskColor }} />
						<div className={s.meterLimit} style={{ left: `${MAX_LTV * 100}%` }} />
					</div>
					<div className={s.meterLegend}><span>0%</span><span>Liquidation at 90.9%</span></div>
				</div>
			</div>
			<div className={s.result} aria-live="polite">
				<div className={s.headline}>
					<span className={s.headlineLabel}>You can borrow</span>
					<span className={s.headlineValue}>{price > 0 ? usd(loan) : '—'}</span>
					<span className={s.headlineNote}>in FUSD, against {money(n, n % 1 ? 2 : 0)} SPY worth {usd(collateral)}. You keep the SPY.</span>
				</div>
				<Rows items={[
					['Interest per month', yearly !== null ? usd(yearly / 12, 2) : '—'],
					['Interest per year', yearly !== null ? `${usd(yearly, 2)} at ${(rate! * 100).toFixed(2)}%` : '—'],
					['Liquidated if SPY falls below', `${usd(liqPrice, 2)}, a ${(drop * 100).toFixed(0)}% drop`],
					['Liquidation risk', <span key="r" className={RISK_CLASS[risk]}>{RISK_LABEL[risk]}</span>],
				]} />
				<p className={s.headlineNote}>
					SPY up 10%? Your SPY gains {usd(collateral * 0.1)} while your loan stays at {usd(loan)}.
				</p>
				<div className={s.ctaRow}>
					<a href="#borrow" className={s.btn} onClick={(e) => { e.preventDefault(); captureEvent('product_cta_clicked', { product: 'borrow', source: 'landing_calc_borrow', destination: '#borrow' }); goToBorrowForm(); }}>
						{tooSmall ? `Borrow from ${usd(MIN_LOAN)}` : `Borrow ${usd(loan)} FUSD`} ↑
					</a>
					<a className={s.textLink} href="https://faucet.florin.so" onClick={() => captureEvent('faucet_link_clicked', { source: 'landing_calc_borrow', destination_host: 'faucet.florin.so' })}>
						Get free testnet SPY ↗
					</a>
				</div>
				<p className={s.fine}>
					The interest rate shown is the current average. You pick your own rate when you borrow. The minimum loan is 1,000 FUSD.
				</p>
			</div>
		</div>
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
					<Link href="/stability" className={s.btn} onClick={() => captureEvent('product_cta_clicked', { product: 'earn', source: 'landing_calc_earn', destination: '/stability' })}>
						Start earning →
					</Link>
					<a href="#borrow" className={s.textLink} onClick={(e) => { e.preventDefault(); captureEvent('product_cta_clicked', { product: 'borrow', source: 'landing_calc_earn', destination: '#borrow' }); goToBorrowForm(); }}>
						No FUSD yet? Borrow it ↑
					</a>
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
				<Slider id="calc-multiply-x" label="Multiply" display={`${mult.toFixed(1)}x`} value={mult} onChange={setMult} min={1.1} max={6} step={0.1}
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
							{ name: `Multiply ${mult.toFixed(1)}x`, color: 'var(--sp-biscay)', values: xs.map((x) => (x <= liqMove ? null : mult * x)) },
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
					<Link href="/multiply" className={s.btn} onClick={() => captureEvent('product_cta_clicked', { product: 'multiply', source: 'landing_calc_multiply', destination: '/multiply' })}>
						Multiply to {mult.toFixed(1)}x →
					</Link>
				</div>
				<p className={s.fine}>
					Simplified. Leaves out interest, the upfront fee and swap costs. Losses grow by the same multiple as gains.
				</p>
			</div>
		</div>
	);
}
