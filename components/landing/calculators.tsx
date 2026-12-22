'use client';

import { useCallback, useEffect, useLayoutEffect, useRef, useState } from 'react';
import { captureEvent } from '../../lib/analytics';
import { EarnView } from './earn-view';
import type { CalculatorPanel } from './calculator-panel';
import s from './landing.module.css';

type Tab = 'earn' | 'multiply';
const TABS: { id: Tab; label: string }[] = [
  { id: 'earn', label: 'Earn' },
  { id: 'multiply', label: 'Leverage' },
];

export function Calculators({ spyPrice, earnApr }: { spyPrice: number; earnApr: number | null }) {
  const box = useRef<HTMLDivElement>(null);
  const pending = useRef(false);
  const mounted = useRef(false);
  const focusedLink = useRef<string | null>(null);
  const [Panel, setPanel] = useState<typeof CalculatorPanel | null>(null);
  const [failed, setFailed] = useState(false);
  const [tab, setTab] = useState<Tab>('earn');
  const displayedTab = Panel ? tab : 'earn';

  const activate = useCallback(() => {
    if (pending.current) return;
    pending.current = true;
    setFailed(false);
    // An ordinary import inside activation avoids next/dynamic's eager SSR preload.
    void import('./calculator-panel').then((module) => {
      if (!mounted.current) return;
      const active = document.activeElement;
      focusedLink.current = active instanceof HTMLAnchorElement && box.current?.contains(active) ? active.getAttribute('href') : null;
      setPanel(() => module.CalculatorPanel);
    }).catch(() => {
      pending.current = false;
      if (mounted.current) setFailed(true);
    });
  }, []);

  useEffect(() => {
    mounted.current = true;
    const el = box.current;
    if (!el) return;
    if (typeof IntersectionObserver === 'undefined') {
      activate();
      return () => { mounted.current = false; };
    }
    const observer = new IntersectionObserver((entries) => {
      if (!entries.some((entry) => entry.isIntersecting)) return;
      observer.disconnect();
      activate();
    }, { rootMargin: '300px' });
    observer.observe(el);
    return () => { mounted.current = false; observer.disconnect(); };
  }, [activate]);

  useLayoutEffect(() => {
    // Links work before enhancement. Preserve keyboard focus if their DOM was replaced.
    if (Panel && focusedLink.current && document.activeElement === document.body) {
      const link = Array.from(box.current?.querySelectorAll('a') ?? []).find((a) => a.getAttribute('href') === focusedLink.current);
      link?.focus({ preventScroll: true });
    }
    focusedLink.current = null;
  }, [Panel]);

  return (
    <div ref={box} className={s.calculators} onPointerEnter={activate} onFocusCapture={activate}>
      <div className={s.tabs} role="tablist" aria-label="Calculators">
        {TABS.map(({ id, label }) => (
          <button key={id} type="button" role="tab" id={`calc-tab-${id}`}
            aria-selected={displayedTab === id} aria-controls="calc-panel" className={s.tab}
            onClick={() => {
              activate();
              setTab(id);
              captureEvent('landing_calculator_tab', { tab: id });
            }}>{label}</button>
        ))}
      </div>
      <div id="calc-panel" role="tabpanel" aria-labelledby={`calc-tab-${displayedTab}`}>
        {Panel ? <Panel tab={tab} spyPrice={spyPrice} earnApr={earnApr} /> : <EarnView apr={earnApr} />}
      </div>
      {failed && <p role="status">Calculator controls could not load. <button type="button" onClick={activate}>Retry calculator</button></p>}
    </div>
  );
}
