import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';
import ts from 'typescript';

function load(path, globals = {}, imports = {}) {
	const source = readFileSync(new URL(`../${path}`, import.meta.url), 'utf8');
	const code = ts.transpileModule(source, {
		compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2022 },
	}).outputText;
	const context = { exports: {}, require: (id) => imports[id], ...globals };
	vm.runInNewContext(code, context);
	return context.exports;
}

const settle = () => new Promise((resolve) => setImmediate(resolve));

function snitchFixture({ endpoint = 'https://snitch.invalid', storageBlocked = false, fail = false, respond } = {}) {
	const requests = [];
	const storage = new Map();
	const location = { pathname: '/open', search: '?secret=private', hash: '#secret' };
	const client = load('lib/snitch.ts', {
		process: { env: { NEXT_PUBLIC_SNITCH_ENDPOINT: endpoint } },
		window: { location }, AbortSignal,
		localStorage: {
			getItem: (key) => { if (storageBlocked) throw Error(); return storage.get(key); },
			setItem: (key, value) => { if (storageBlocked) throw Error(); storage.set(key, value); },
		},
		fetch: async (url, options) => {
			const body = JSON.parse(options.body);
			requests.push({ url, ...body, keepalive: options.keepalive });
			if (respond) return respond(body);
			return { ok: !fail, json: async () => ({ data: { tagUser: 'anonymous-tag', hitUser: true } }) };
		},
	});
	return { client, requests, storage, location };
}

test('Snitch remains off before consent or without an endpoint', async () => {
	for (const endpoint of ['', 'https://snitch.invalid']) {
		const { client, requests } = snitchFixture({ endpoint });
		client.captureSnitchEvent('before_consent');
		await settle();
		assert.equal(requests.length, 0);
		if (!endpoint) {
			client.startSnitch();
			client.captureSnitchEvent('disabled');
			await settle();
			assert.equal(requests.length, 0);
		}
	}
});

test('Snitch registers once and sends every repeated interaction with its original path', async () => {
	const { client, requests, storage, location } = snitchFixture();
	storage.set('florin.snitch.tag', 'existing-tag');
	client.startSnitch();
	client.captureSnitchEvent('ui_click', { target: 'button' });
	client.captureSnitchEvent('ui_click', { target: 'button' });
	location.pathname = '/position';
	await settle();
	assert.equal(requests.length, 3);
	assert.deepEqual(requests[0].variables.tag, { tag: 'existing-tag', property: 'florin', address: null, facts: [] });
	assert.equal(storage.get('florin.snitch.tag'), 'anonymous-tag');
	for (const request of requests.slice(1)) {
		assert.equal(request.keepalive, true);
		assert.equal(request.variables.info.property, 'florin');
		assert.equal(request.variables.info.referrer, null);
		assert.equal(request.variables.info.page, '/open');
		assert.deepEqual(Object.keys(request.variables.info).sort(), ['page', 'property', 'referrer', 'tag']);
	}
});

const walletA = `0x${'a'.repeat(40)}`;
const walletB = `0x${'b'.repeat(40)}`;
const tagResponse = (tag) => ({ ok: true, json: async () => ({ data: { tagUser: tag, hitUser: true } }) });

test('wallet connected before consent is only identified after consent, once', async () => {
	const { client, requests } = snitchFixture();
	client.setSnitchWallet(walletA.toUpperCase());
	await settle();
	assert.equal(requests.length, 0);
	client.startSnitch();
	await settle();
	assert.equal(requests[0].variables.tag.address, walletA);
	client.setSnitchWallet(walletA);
	client.startSnitch();
	await settle();
	assert.equal(requests.length, 1);
	const disabled = snitchFixture({ endpoint: '' });
	disabled.client.startSnitch();
	disabled.client.setSnitchWallet(walletA);
	await settle();
	assert.equal(disabled.requests.length, 0);
});

test('connect links anonymous tag; account switch and disconnect do not reuse wallet tags', async () => {
	for (const storageBlocked of [false, true]) {
		let sequence = 0;
		const { client, requests } = snitchFixture({ storageBlocked, respond: () => tagResponse(`tag-${++sequence}`) });
		client.startSnitch();
		client.captureSnitchEvent('page_viewed');
		await settle();
		client.setSnitchWallet(walletA);
		await settle();
		client.setSnitchWallet(walletB);
		await settle();
		client.setSnitchWallet(null);
		await settle();
		const tags = requests.filter((request) => request.variables.tag).map((request) => request.variables.tag);
		assert.deepEqual(tags.map(({ address, tag }) => ({ address, tag })), [
			{ address: null, tag: null },
			{ address: walletA, tag: 'tag-1' },
			{ address: walletB, tag: null },
			{ address: null, tag: null },
		]);
	}
});

test('stored wallet identity is not reused by disconnected browsing after reload', async () => {
	const { client, requests, storage } = snitchFixture();
	storage.set('florin.snitch.tag', 'old-wallet-tag');
	storage.set('florin.snitch.address', walletA);
	client.startSnitch();
	client.captureSnitchEvent('page_viewed');
	await settle();
	assert.equal(requests[0].variables.tag.tag, null);
	assert.equal(requests[0].variables.tag.address, null);
});

test('delayed wallet identification preserves hit identity through a rapid switch', async () => {
	let release;
	const { client, requests, storage } = snitchFixture({ respond: (body) => {
		if (body.variables.tag?.address === walletA) return new Promise((resolve) => { release = resolve; });
		return tagResponse('wallet-b-tag');
	} });
	client.setSnitchWallet(walletA);
	client.startSnitch();
	client.captureSnitchEvent('click');
	await settle();
	client.setSnitchWallet(walletB);
	client.captureSnitchEvent('click');
	assert.equal(requests.length, 1);
	release(tagResponse('wallet-a-tag'));
	await settle();
	const hits = requests.filter((request) => request.variables.info);
	assert.deepEqual(hits.map((request) => request.variables.info.tag), ['wallet-a-tag', 'wallet-b-tag']);
	assert.equal(storage.get('florin.snitch.tag'), 'wallet-b-tag');
	assert.equal(storage.get('florin.snitch.address'), walletB);
});

test('failed wallet identification retries and cannot clear a newer identity request', async () => {
	let reject;
	const { client, requests } = snitchFixture({ respond: (body) => {
		if (body.variables.tag?.address === walletA) return new Promise((_, fail) => { reject = fail; });
		return tagResponse('wallet-b-tag');
	} });
	client.setSnitchWallet(walletA);
	client.startSnitch();
	await settle();
	client.setSnitchWallet(walletB);
	reject(new Error('offline'));
	await settle();
	client.captureSnitchEvent('click');
	await settle();
	assert.equal(requests.filter((request) => request.variables.tag).length, 2);
	assert.equal(requests.at(-1).variables.info.tag, 'wallet-b-tag');
});

test('both wallet providers synchronize connected account and disconnect state', () => {
	const source = readFileSync(new URL('../components/wallet/wallet-provider.tsx', import.meta.url), 'utf8');
	const injected = source.slice(source.indexOf('function InjectedWalletProvider'), source.indexOf('class BackendBoundary'));
	const lazy = source.slice(source.indexOf('function LazyWalletProvider'));
	assert.match(injected, /connected: address !== null/);
	assert.match(injected, /useEffect\(\(\) => \{ setSnitchWallet\(address\); \}, \[address\]\)/);
	assert.match(injected, /setAddress\(null\)/);
	assert.match(lazy, /useEffect\(\(\) => \{ setSnitchWallet\(wallet.connected \? wallet.address : null\); \}, \[wallet.connected, wallet.address\]\)/);
	assert.match(lazy, /setWallet\(value\)/);
	const backend = readFileSync(new URL('../components/wallet/wallet-backend.tsx', import.meta.url), 'utf8');
	assert.match(backend, /connected: account.isConnected/);
	assert.match(backend, /const address = account.address \?\? null/);
	assert.match(backend, /\[account.address, account.isConnected,/);
});

test('blocked storage works in memory and failed identification is retried on the next event', async () => {
	const blocked = snitchFixture({ storageBlocked: true });
	blocked.client.startSnitch();
	blocked.client.captureSnitchEvent('first');
	await settle();
	blocked.client.captureSnitchEvent('second');
	await settle();
	assert.equal(blocked.requests.length, 3);
	const failed = snitchFixture({ fail: true });
	failed.client.startSnitch();
	failed.client.captureSnitchEvent('first');
	await settle();
	failed.client.captureSnitchEvent('second');
	await settle();
	assert.equal(failed.requests.length, 2);
});

test('consent starts analytics once; Snitch works independently of PostHog', () => {
	const events = [];
	let starts = 0;
	let listeners = 0;
	const analytics = load('lib/analytics.ts', {
		process: { env: {} }, window: { location: { pathname: '/' } },
	}, {
		'posthog-js': { default: { capture: () => assert.fail('PostHog disabled') } },
		'./snitch': { startSnitch: () => starts++, captureSnitchEvent: (event) => events.push(event) },
		'./ui-analytics': { listenForUiEvents: () => listeners++ },
	});
	analytics.captureEvent('before_consent');
	assert.deepEqual(events, []);
	analytics.startAnalytics();
	analytics.startAnalytics();
	analytics.captureEvent('position_open_succeeded');
	assert.equal(starts, 1);
	assert.equal(listeners, 1);
	assert.deepEqual(events, ['page_viewed', 'position_open_succeeded']);
});

test('delegated listeners cover dynamic controls without collecting values or labels', () => {
	const handlers = new Map();
	const body = { children: [] };
	class Element {
		tagName = 'INPUT';
		parentElement = body;
		value = 'private';
		textContent = '0xWallet';
		ignored = false;
		closest(selector) { return selector.includes('data-analytics-ignore') ? (this.ignored ? this : null) : this; }
	}
	const control = new Element();
	body.children.push(control);
	const events = [];
	const { listenForUiEvents } = load('lib/ui-analytics.ts', {
		Element, window: { location: { pathname: '/open' } },
		document: { body, addEventListener: (type, fn) => handlers.set(type, fn), removeEventListener: (type) => handlers.delete(type) },
	});
	const cleanup = listenForUiEvents((event, properties) => events.push({ event, ...properties }));
	for (const [type, handler] of handlers) handler({ type, target: control });
	assert.deepEqual(events.map((event) => event.event), ['ui_click', 'ui_change', 'ui_submit', 'ui_toggle']);
	assert.equal(events[0].target, 'input:nth-of-type(1)');
	assert.doesNotMatch(JSON.stringify(events), /private|0xWallet/);
	control.ignored = true;
	handlers.get('click')({ type: 'click', target: control });
	assert.equal(events.length, 4);
	cleanup();
	assert.equal(handlers.size, 0);
});
