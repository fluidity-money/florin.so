'use client';

import { useEffect, useState } from 'react';
import { useBranchState } from '../lib/use-branch-state';
import { isBelowCriticalRatio, safetyModeNotice } from '../lib/safety-mode';

export function SafetyModeBanner() {
  const [now, setNow] = useState(() => Date.now());
  const query = useBranchState();
  const state = query.data;
  const safety = state && { readAt: state.readAt, active: isBelowCriticalRatio(state.collateral, state.debt, state.price, state.ccr) };
  useEffect(() => {
    const timer = setInterval(() => setNow(Date.now()), 1_000);
    return () => clearInterval(timer);
  }, []);
  const notice = safetyModeNotice(safety, query.isError, Math.max(now, Date.now()));
  return (
    <div role="status" aria-live="polite" aria-atomic="true">
      {notice && <div className="safety-mode-banner">{notice}</div>}
    </div>
  );
}
