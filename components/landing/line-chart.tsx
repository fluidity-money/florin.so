'use client';

import { useEffect, useRef, useState, type PointerEvent } from 'react';
import { ChartView, type ChartProps } from './chart-view';

// Only imported by the deferred calculator panel; the SSR SVG needs no observers.
export function LineChart(props: ChartProps) {
  const box = useRef<HTMLDivElement>(null);
  const [width, setWidth] = useState(560);
  const [hover, setHover] = useState<number | null>(null);
  useEffect(() => {
    const el = box.current;
    if (!el || typeof ResizeObserver === 'undefined') return;
    const observer = new ResizeObserver(([entry]) => setWidth(Math.max(240, entry.contentRect.width)));
    observer.observe(el);
    return () => observer.disconnect();
  }, []);
  function onMove(event: PointerEvent<SVGSVGElement>) {
    const rect = event.currentTarget.getBoundingClientRect();
    const x = ((event.clientX - rect.left) / rect.width) * width;
    const t = Math.min(1, Math.max(0, (x - 56) / (width - 64)));
    setHover(Math.round(t * (props.xs.length - 1)));
  }
  return <ChartView {...props} box={box} width={width} hover={hover} onMove={onMove} onLeave={() => setHover(null)} />;
}
