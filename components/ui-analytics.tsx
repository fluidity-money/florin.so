'use client';

import { usePathname } from 'next/navigation';
import { useEffect, useRef } from 'react';
import { captureEvent, setAnalyticsWallet } from '../lib/analytics';
import { useWallet } from './wallet/wallet';

export function UiAnalytics() {
  const pathname = usePathname();
  const previous = useRef(pathname);
  const { connected, address } = useWallet();
  useEffect(() => {
    setAnalyticsWallet(connected ? address : null);
    // No cleanup reset: Strict Mode replays effects without disconnecting wallets.
  }, [connected, address]);
  useEffect(() => {
    // Initial consent records the first page; only record subsequent routes here.
    if (previous.current === pathname) return;
    previous.current = pathname;
    captureEvent('page_viewed', { path: pathname });
  }, [pathname]);
  return null;
}
