'use client';

import { useEffect, useRef, useState, type PointerEvent } from 'react';
import s from './landing.module.css';

// Round axis ends and about four evenly spaced ticks at 1, 2, 2.5 or 5 times a power of ten.
function niceScale(min: number, max: number) {
	if (!(max > min)) max = min + 1;
	const raw = (max - min) / 4;
	const power = 10 ** Math.floor(Math.log10(raw));
	const step = [1, 2, 2.5, 5, 10].map((m) => m * power).find((m) => m >= raw) ?? 10 * power;
	const lo = Math.floor(min / step) * step;
	const hi = Math.ceil(max / step) * step;
	const ticks: number[] = [];
	for (let v = lo; v <= hi + step / 2; v += step) ticks.push(Number(v.toFixed(10)));
	return { lo, hi, ticks };
}

export interface Series {
	name: string;
	color: string;
	dashed?: boolean;
	area?: boolean;
	// y per x; null leaves a gap (a liquidated position has no value to plot).
	values: (number | null)[];
}

// A small one-axis line chart for the calculators: thin lines, a recessive
// grid, a crosshair with a tooltip on hover, and an optional shaded band.
export function LineChart({
	xs,
	series,
	formatX,
	formatY,
	marker,
	band,
	height = 220,
	label,
	zero = true,
}: {
	xs: number[];
	series: Series[];
	formatX: (x: number) => string;
	formatY: (y: number) => string;
	marker?: number;
	band?: { from: number; to: number; label: string };
	height?: number;
	label: string;
	// Whether the y axis must include zero. Off for a balance that never gets near it.
	zero?: boolean;
}) {
	const box = useRef<HTMLDivElement>(null);
	const [width, setWidth] = useState(560);
	const [hover, setHover] = useState<number | null>(null);

	useEffect(() => {
		const el = box.current;
		if (!el) return;
		const observer = new ResizeObserver(([entry]) => setWidth(Math.max(240, entry.contentRect.width)));
		observer.observe(el);
		return () => observer.disconnect();
	}, []);

	const pad = { top: 12, right: 8, bottom: 26, left: 56 };
	const w = width - pad.left - pad.right;
	const h = height - pad.top - pad.bottom;
	const all = series.flatMap((one) => one.values.filter((v): v is number => v !== null));
	const { lo, hi, ticks } = niceScale(zero ? Math.min(0, ...all) : Math.min(...all), Math.max(...all));
	const x0 = xs[0];
	const x1 = xs[xs.length - 1];
	const px = (x: number) => pad.left + ((x - x0) / (x1 - x0 || 1)) * w;
	const py = (y: number) => pad.top + (1 - (y - lo) / (hi - lo)) * h;
	const xTicks = [0, 0.5, 1].map((t) => xs[Math.round((xs.length - 1) * t)]);

	function path(values: (number | null)[]) {
		let d = '';
		let pen = false;
		values.forEach((v, i) => {
			if (v === null) { pen = false; return; }
			d += `${pen ? 'L' : 'M'}${px(xs[i]).toFixed(1)},${py(v).toFixed(1)}`;
			pen = true;
		});
		return d;
	}

	function areaPath(values: (number | null)[]) {
		const line = path(values);
		if (!line) return '';
		const base = py(Math.max(lo, 0));
		const first = values.findIndex((v) => v !== null);
		let last = values.length - 1;
		while (last > 0 && values[last] === null) last -= 1;
		return `${line}L${px(xs[last]).toFixed(1)},${base}L${px(xs[first]).toFixed(1)},${base}Z`;
	}

	function onMove(event: PointerEvent<SVGSVGElement>) {
		const rect = event.currentTarget.getBoundingClientRect();
		const x = ((event.clientX - rect.left) / rect.width) * width;
		const t = Math.min(1, Math.max(0, (x - pad.left) / w));
		setHover(Math.round(t * (xs.length - 1)));
	}

	const active = hover ?? null;

	return (
		<div className={s.chart} ref={box}>
			<svg
				viewBox={`0 0 ${width} ${height}`}
				height={height}
				role="img"
				aria-label={label}
				onPointerMove={onMove}
				onPointerLeave={() => setHover(null)}
			>
				{band && (
					<g>
						<rect
							x={px(band.from)}
							y={pad.top}
							width={Math.max(0, px(band.to) - px(band.from))}
							height={h}
							fill="var(--risk-bad)"
							opacity={0.1}
						/>
						{px(band.to) - px(band.from) > 70 && (
							<text x={px(band.from) + 8} y={pad.top + 16} fontSize={11} fill="var(--risk-bad)">{band.label}</text>
						)}
					</g>
				)}
				{ticks.map((t) => (
					<g key={t}>
						<line x1={pad.left} x2={width - pad.right} y1={py(t)} y2={py(t)} stroke="var(--line-soft)" strokeWidth={1} />
						<text x={pad.left - 8} y={py(t) + 4} fontSize={11} fontWeight={500} textAnchor="end" fill="var(--form-text-soft)">{formatY(t)}</text>
					</g>
				))}
				{lo < 0 && hi > 0 && (
					<line x1={pad.left} x2={width - pad.right} y1={py(0)} y2={py(0)} stroke="var(--gray-2)" strokeWidth={1} />
				)}
				{xTicks.map((x, i) => (
					<text key={i} x={px(x)} y={height - 6} fontSize={11} fontWeight={500} fill="var(--form-text-soft)" textAnchor={i === 0 ? 'start' : i === 2 ? 'end' : 'middle'}>
						{formatX(x)}
					</text>
				))}
				{series.map((one) => one.area && (
					<path key={`${one.name}-area`} d={areaPath(one.values)} fill={one.color} opacity={0.12} />
				))}
				{series.map((one) => (
					<path
						key={one.name}
						d={path(one.values)}
						fill="none"
						stroke={one.color}
						strokeWidth={2}
						strokeDasharray={one.dashed ? '5 5' : undefined}
						strokeLinejoin="round"
						strokeLinecap="round"
					/>
				))}
				{marker !== undefined && active === null && (
					<line x1={px(marker)} x2={px(marker)} y1={pad.top} y2={pad.top + h} stroke="var(--ink)" strokeWidth={1} strokeDasharray="2 3" />
				)}
				{active !== null && (
					<g>
						<line x1={px(xs[active])} x2={px(xs[active])} y1={pad.top} y2={pad.top + h} stroke="var(--ink)" strokeWidth={1} />
						{series.map((one) => {
							const v = one.values[active];
							return v === null ? null : (
								<circle key={one.name} cx={px(xs[active])} cy={py(v)} r={4.5} fill={one.color} stroke="var(--paper)" strokeWidth={2} />
							);
						})}
					</g>
				)}
				{/* A wide, invisible target so hovering anywhere over the plot works. */}
				<rect x={pad.left} y={pad.top} width={w} height={h} fill="transparent" />
			</svg>
			{active !== null && (
				<div
					className={s.chartTip}
					style={{ left: `${Math.min(Math.max((px(xs[active]) / width) * 100, 14), 86)}%` }}
				>
					<strong>{formatX(xs[active])}</strong>
					{series.map((one) => (
						<div key={one.name}>
							{one.name} {one.values[active] === null ? 'liquidated' : formatY(one.values[active] as number)}
						</div>
					))}
				</div>
			)}
			<div className={s.legend} aria-hidden="true">
				{series.map((one) => (
					<span key={one.name} style={{ color: one.color }}>
						<i className={s.swatch} style={{ borderTopStyle: one.dashed ? 'dashed' : 'solid' }} />
						<span style={{ color: 'var(--gray-1)' }}>{one.name}</span>
					</span>
				))}
			</div>
		</div>
	);
}
