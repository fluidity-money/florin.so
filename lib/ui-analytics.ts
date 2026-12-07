'use client';

// Structural identifiers avoid collecting text, values, URLs, or wallet labels.
export function uiTarget(element: Element): string {
	const parts: string[] = [];
	let current: Element | null = element;
	while (current && current !== document.body) {
		const tag = current.tagName.toLowerCase();
		const siblings = Array.from(current.parentElement?.children ?? []);
		const index = siblings.filter((sibling) => sibling.tagName === current!.tagName).indexOf(current) + 1;
		parts.unshift(`${tag}:nth-of-type(${index})`);
		current = current.parentElement;
	}
	return parts.join(' > ');
}

export function listenForUiEvents(capture: (event: string, properties: Record<string, string>) => void) {
	function onInteraction(event: Event) {
		if (!(event.target instanceof Element)) return;
		if (event.target.closest('[data-analytics-ignore], .cookie-consent')) return;
		const control = event.target.closest('button, a, input, select, textarea, form, summary, details, [role="button"], [role="tab"], [role="switch"], [role="slider"]');
		if (!control) return;
		capture(`ui_${event.type}`, {
			target: uiTarget(control),
			path: window.location.pathname,
		});
	}
	for (const event of ['click', 'change', 'submit', 'toggle']) {
		document.addEventListener(event, onInteraction, true);
	}
	return () => {
		for (const event of ['click', 'change', 'submit', 'toggle']) {
			document.removeEventListener(event, onInteraction, true);
		}
	};
}
