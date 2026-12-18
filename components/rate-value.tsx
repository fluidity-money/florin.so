'use client';
import { useRef, useState } from 'react';
import { MAX_RATE, MIN_RATE } from '../lib/protocol-constants';

// Typed rates keep 0.01% precision; the slider moves in 0.1% steps.
export const RATE_STEP = 0.0001;
export const RATE_SLIDER_STEP = 0.001;

export function clampRate(rate: number): number {
  return Math.min(MAX_RATE, Math.max(MIN_RATE, Math.round(rate * 10_000) / 10_000));
}

function parsePercent(text: string): number | null {
  const n = Number(text.replace('%', '').replace(',', '.').trim());
  return text.trim() !== '' && Number.isFinite(n) ? n / 100 : null;
}

// The big "6.00%" next to the rate slider. Click it to type a rate: in-range
// values apply as you type, and anything else is clamped when you leave.
export function RateValue({ rate, onChange, disabled = false }: {
  rate: number;
  onChange: (rate: number) => void;
  disabled?: boolean;
}) {
  const [draft, setDraft] = useState<string | null>(null);
  const cancelled = useRef(false);
  const before = useRef(rate);
  const shown = draft ?? (rate * 100).toFixed(2);

  function finish() {
    // Escape puts back the rate from before editing, even if typing already moved it.
    const typed = cancelled.current ? before.current : draft === null ? null : parsePercent(draft);
    if (typed !== null) onChange(clampRate(typed));
    cancelled.current = false;
    setDraft(null);
  }

  return (
    <label className="swap__amount swap__amount--rate rate-value" title="Click to type a rate">
      {/* The label keeps its fixed width so the slider does not move; the
          pill inside hugs the number and the % and carries hover and focus. */}
      <span className="rate-value__pill">
      <span className="rate-value__box">
        {/* Sizes the input to its text, so the % sits right after the number. */}
        <span className="rate-value__sizer" aria-hidden="true">{shown || '0'}</span>
        <input
          className="rate-value__in"
          inputMode="decimal"
          enterKeyHint="done"
          autoComplete="off"
          spellCheck={false}
          disabled={disabled}
          aria-label="Interest rate in percent"
          value={shown}
          onFocus={(event) => {
            before.current = rate;
            setDraft((rate * 100).toFixed(2));
            event.currentTarget.select();
          }}
          onChange={(event) => {
            setDraft(event.target.value);
            const typed = parsePercent(event.target.value);
            if (typed !== null && typed >= MIN_RATE && typed <= MAX_RATE) onChange(clampRate(typed));
          }}
          onBlur={finish}
          onKeyDown={(event) => {
            if (event.nativeEvent.isComposing) return;
            if (event.key === 'Escape') cancelled.current = true;
            if (event.key === 'Enter' || event.key === 'Escape') {
              event.preventDefault();
              event.currentTarget.blur();
            }
          }}
        />
      </span>
      <span aria-hidden="true">%</span>
      </span>
    </label>
  );
}
