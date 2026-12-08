'use client';

// The borrow form sits at the top of the landing page, so every "Borrow" call
// to action scrolls back to it and puts the cursor in the collateral field.
export function goToBorrowForm() {
	const form = document.getElementById('borrow');
	if (!form) return;
	const reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
	form.scrollIntoView({ behavior: reduce ? 'auto' : 'smooth', block: 'start' });
	window.setTimeout(() => {
		form.querySelector<HTMLInputElement>('.swap__amount')?.focus({ preventScroll: true });
	}, reduce ? 0 : 600);
}
