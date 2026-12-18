import Link from 'next/link';
import type { ComponentType, MouseEvent, ReactNode } from 'react';
import { money, xnum } from '../../lib/format';
import { ChartView, type ChartProps } from './chart-view';
import s from './landing.module.css';

const usd = (n: number, decimals = 0) => `$${money(n, decimals)}`;
const signed = (n: number, decimals = 0) => `${n < 0 ? '−' : '+'}${usd(Math.abs(n), decimals)}`;

export function Amount({ label, hint, value, onChange, unit, min, max, step, id }: {
  label: string; hint?: ReactNode; value: string; onChange?: (v: string) => void; unit: string; min: number; max: number; step: number; id: string;
}) {
  const n = xnum(value);
  return (
    <div className={s.field}>
      <div className={s.fieldHead}>
        <label className={s.fieldLabel} htmlFor={id}>{label}</label>
        {hint && <span className={s.fieldHint}>{hint}</span>}
      </div>
      <div className={s.amount}>
        <input id={id} disabled={!onChange} inputMode="decimal" autoComplete="off" value={value} onChange={(e) => onChange?.(e.target.value)} />
        <span className={s.unit}>{unit}</span>
      </div>
      <input
        className={s.range}
        disabled={!onChange} type="range"
        min={min}
        max={max}
        step={step}
        value={Math.min(max, Math.max(min, n))}
        onChange={(e) => onChange?.(e.target.value)}
        aria-label={`${label} slider`}
      />
    </div>
  );
}

const PERIODS = [
  { label: '1 month', months: 1 },
  { label: '6 months', months: 6 },
  { label: '1 year', months: 12 },
  { label: '3 years', months: 36 },
];

export function EarnView({ apr, amount = '10000', months = 12, compound = true, setAmount, setMonths, setCompound, Chart = ChartView, onBorrow, onEarn }: {
  apr: number | null; amount?: string; months?: number; compound?: boolean;
  setAmount?: (value: string) => void; setMonths?: (value: number) => void; setCompound?: (value: boolean) => void;
  Chart?: ComponentType<ChartProps>; onBorrow?: (event: MouseEvent<HTMLAnchorElement>) => void; onEarn?: () => void;
}) {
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
              <button key={one.months} type="button" className={s.chip} aria-pressed={months === one.months} disabled={!setMonths} onClick={() => setMonths?.(one.months)}>
                {one.label}
              </button>
            ))}
          </div>
        </div>
        <label className={s.toggle}>
          <input type="checkbox" disabled={!setCompound} checked={compound} onChange={(e) => setCompound?.(e.target.checked)} />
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
          <Chart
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
          <a href="#borrow" className={s.btn} onClick={onBorrow}>
            Borrow FUSD to start earning ↑
          </a>
          <Link href="/stability" className={s.textLink} onClick={onEarn}>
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

