'use client';

import { useEffect, useState, type RefObject } from 'react';

// Only visibility depends on geometry; never write layout styles after hydration.
export function usePastBorrowForm(ref: RefObject<HTMLDivElement | null>) {
	const [past, setPast] = useState(false);
	useEffect(() => {
		const form = ref.current;
		if (!form) return;
		let frame = 0;
		const update = () => {
			frame = 0;
			setPast(form.getBoundingClientRect().bottom <= 0);
		};
		const schedule = () => {
			if (!frame) frame = requestAnimationFrame(update);
		};
		// Initial/restored scroll, back-forward cache, viewport and form expansion.
		update();
		window.addEventListener('scroll', schedule, { passive: true });
		window.addEventListener('resize', schedule);
		window.addEventListener('pageshow', schedule);
		const observer = new ResizeObserver(schedule);
		observer.observe(form);
		observer.observe(document.body);
		return () => {
			cancelAnimationFrame(frame);
			observer.disconnect();
			window.removeEventListener('scroll', schedule);
			window.removeEventListener('resize', schedule);
			window.removeEventListener('pageshow', schedule);
		};
	}, [ref]);
	return past;
}
