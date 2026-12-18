'use client';

import { usePathname } from 'next/navigation';
import { useEffect, useRef } from 'react';
import { captureEvent } from '../lib/analytics';

export function UiAnalytics() {
  const pathname = usePathname();
  const previous = useRef(pathname);
  useEffect(() => {
    // Initial consent records the first page; only record subsequent routes here.
    if (previous.current === pathname) return;
    previous.current = pathname;
    captureEvent('page_viewed', { path: pathname });
  }, [pathname]);
  return null;
}
