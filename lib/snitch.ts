'use client';

// Uses the TagUser/HitUser schema in snitch.superposition.so without a local
// filesystem package dependency (production builds only check out Florin).
const TAG_KEY = 'florin.snitch.tag';
const ADDRESS_KEY = 'florin.snitch.address';
let started = false;
let walletAddress: string | null = null;
let tagRequest: Promise<string> | undefined;
let identityQueue: Promise<unknown> = Promise.resolve();
let identity: { tag: string | null; address: string | null } | undefined;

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

async function identify(address: string | null) {
	if (!identity) {
		identity = { tag: null, address: null };
		try {
			identity.address = localStorage.getItem(ADDRESS_KEY) || null;
			identity.tag = localStorage.getItem(TAG_KEY) || null;
		} catch { /* Storage may be disabled; keep identity in memory instead. */ }
	}
	// Link an anonymous visit on connection, but never reuse a wallet's tag
	// for another account or for subsequent disconnected browsing.
	const tag = identity.address && identity.address !== address ? null : identity.tag;
	const data = await mutation('mutation ($tag: TagUser!) { tagUser(tag: $tag) }', {
		tag: { tag, property: 'florin', address, facts: [] },
	});
	if (typeof data.tagUser !== 'string' || !data.tagUser) throw new Error('Invalid Snitch tag');
	identity = { tag: data.tagUser, address };
	try {
		// Clear the old tag before changing its owner so partial writes cannot
		// associate it with the wrong account on the next load.
		localStorage.setItem(TAG_KEY, '');
		localStorage.setItem(ADDRESS_KEY, address || '');
		localStorage.setItem(TAG_KEY, data.tagUser);
	} catch { /* Tracking must not require persistent storage. */ }
	return data.tagUser as string;
}

function currentTag() {
	if (!tagRequest) {
		const address = walletAddress;
		const request = identityQueue.then(() => identify(address));
		tagRequest = request;
		identityQueue = request.catch(() => {
			if (tagRequest === request) tagRequest = undefined;
		});
	}
	return tagRequest;
}

export function setSnitchWallet(address: string | null) {
	const next = address?.toLowerCase() || null;
	if (walletAddress === next) return;
	walletAddress = next;
	tagRequest = undefined;
	if (started) void currentTag();
}

export function startSnitch() {
	started = Boolean(process.env.NEXT_PUBLIC_SNITCH_ENDPOINT);
	if (started && walletAddress) void currentTag();
}

export function captureSnitchEvent(_event: string, _properties: object = {}) {
	if (!started) return;
	// Snapshot the route before identification completes. Never include queries,
	// fragments, or external referrers, which may contain account credentials.
	const page = window.location.pathname;
	void currentTag().then((tag) => mutation(
		'mutation ($info: HitUser!) { hitUser(info: $info) }',
		{ info: { tag, property: 'florin', page, referrer: null } },
	)).catch(() => { /* Analytics failures never interrupt UI actions. */ });
}
