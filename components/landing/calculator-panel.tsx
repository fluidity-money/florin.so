'use client';

import Link from 'next/link';
import { useState, type ReactNode } from 'react';
import { money, xnum } from '../../lib/format';
import { MIN_COLLATERAL_RATIO } from '../../lib/protocol-constants';
import { captureEvent } from '../../lib/analytics';
import { LineChart } from './line-chart';
import { Amount, EarnView } from './earn-view';
import { goToBorrowForm } from './scroll';
import s from './landing.module.css';

const usd = (n: number, decimals = 0) => `$${money(n, decimals)}`;
const signed = (n: number, decimals = 0) => `${n < 0 ? '−' : '+'}${usd(Math.abs(n), decimals)}`;
const signedPct = (n: number, decimals = 0) => `${n < 0 ? '−' : '+'}${Math.abs(n).toFixed(decimals)}%`;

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

export function CalculatorPanel({ tab, spyPrice, earnApr }: { tab: 'earn' | 'multiply'; spyPrice: number; earnApr: number | null }) {
  return tab === 'earn' ? <EarnCalc apr={earnApr} /> : <MultiplyCalc price={spyPrice} />;
}

function EarnCalc({ apr }: { apr: number | null }) {
  const [amount, setAmount] = useState('10000');
  const [months, setMonths] = useState(12);
  const [compound, setCompound] = useState(true);
  return <EarnView apr={apr} amount={amount} months={months} compound={compound}
    setAmount={setAmount} setMonths={setMonths} setCompound={setCompound} Chart={LineChart}
    onBorrow={(event) => {
      event.preventDefault();
      captureEvent('product_cta_clicked', { product: 'borrow', source: 'landing_calc_earn', destination: '#borrow' });
      const p = xnum(amount);
      goToBorrowForm(p > 0 ? { fusd: String(Math.round(p)) } : undefined);
    }}
    onEarn={() => captureEvent('product_cta_clicked', { product: 'earn', source: 'landing_calc_earn', destination: '/stability' })}
  />;
}
