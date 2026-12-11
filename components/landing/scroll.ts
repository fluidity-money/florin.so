'use client';

// Lets a call to action hand the borrow form a loan amount, e.g. the FUSD the
// Earn calculator was showing. The form listens for it.
export const BORROW_PREFILL_EVENT = 'florin-borrow-prefill';
export type BorrowPrefill = { fusd: string };

// The borrow form sits at the top of the landing page, so every "Borrow" call
// to action scrolls back to it and puts the cursor in the collateral field.
export function goToBorrowForm(prefill?: BorrowPrefill) {
	const form = document.getElementById('borrow');
	if (!form) return;
	if (prefill) window.dispatchEvent(new CustomEvent<BorrowPrefill>(BORROW_PREFILL_EVENT, { detail: prefill }));
	const reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
	form.scrollIntoView({ behavior: reduce ? 'auto' : 'smooth', block: 'start' });
	window.setTimeout(() => {
		form.querySelector<HTMLInputElement>('.swap__amount')?.focus({ preventScroll: true });
	}, reduce ? 0 : 600);
}
