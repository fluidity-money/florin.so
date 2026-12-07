'use client';

// Uses the TagUser/HitUser schema in snitch.superposition.so without a local
// filesystem package dependency (production builds only check out Florin).
const TAG_KEY = 'florin.snitch.tag';
let started = false;
let tagRequest: Promise<string> | undefined;

async function mutation(query: string, variables: object) {
	const response = await fetch(process.env.NEXT_PUBLIC_SNITCH_ENDPOINT!, {
		method: 'POST',
		headers: { 'Content-Type': 'application/json' },
		body: JSON.stringify({ query, variables }),
		keepalive: true,
		signal: AbortSignal.timeout(10_000),
	});
	if (!response.ok) throw new Error('Snitch request failed');
	const result = await response.json();
	if (result.errors?.length || !result.data) throw new Error('Snitch mutation failed');
	return result.data;
}

async function identify() {
	let tag: string | null = null;
	try {
		tag = localStorage.getItem(TAG_KEY);
	} catch { /* Storage may be disabled; keep the tag in memory instead. */ }
	const data = await mutation('mutation ($tag: TagUser!) { tagUser(tag: $tag) }', {
		tag: { tag, property: 'florin', address: null, facts: [] },
	});
	if (typeof data.tagUser !== 'string' || !data.tagUser) throw new Error('Invalid Snitch tag');
	try {
		localStorage.setItem(TAG_KEY, data.tagUser);
	} catch { /* Tracking must not require persistent storage. */ }
	return data.tagUser as string;
}

export function startSnitch() {
	started = Boolean(process.env.NEXT_PUBLIC_SNITCH_ENDPOINT);
}

export function captureSnitchEvent(event: string, properties: object = {}) {
	if (!started) return;
	// Snapshot the route before identification completes. Never include queries,
	// fragments, or external referrers, which may contain account credentials.
	const page = JSON.stringify({ event, path: window.location.pathname, properties });
	if (!tagRequest) {
		tagRequest = identify().catch((error) => {
			tagRequest = undefined;
			throw error;
		});
	}
	void tagRequest.then((tag) => mutation(
		'mutation ($info: HitUser!) { hitUser(info: $info) }',
		{ info: { tag, property: 'florin', page, referrer: null } },
	)).catch(() => { /* Analytics failures never interrupt UI actions. */ });
}
