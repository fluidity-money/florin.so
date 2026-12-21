const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const ts = require('typescript');
const Module = require('node:module');

function load(name, mocks = {}) {
	const filename = path.resolve(__dirname, name);
	const mod = new Module(filename, module);
	mod.filename = filename;
	mod.paths = Module._nodeModulePaths(__dirname);
	const original = mod.require.bind(mod);
	mod.require = id => {
		if (id in mocks) return mocks[id];
		if (id.startsWith('./')) return load(`${id}.ts`, mocks);
		return original(id);
	};
	mod._compile(ts.transpileModule(fs.readFileSync(filename, 'utf8'), {
		compilerOptions: { target: ts.ScriptTarget.ES2022, module: ts.ModuleKind.CommonJS },
	}).outputText, filename);
	return mod.exports;
}
const { graphSpyDisplayPrice } = load('spy-display-price.ts');
const W = 10n ** 18n;
const { displayMaxLtv } = load('ltv-display.ts');

test('Max LTV validates raw ratios and RPC always takes precedence over graph', () => {
	assert.equal(displayMaxLtv(undefined, (2n * W).toString()), 50);
	assert.equal(displayMaxLtv(4n * W, (2n * W).toString()), 25);
	assert.equal(displayMaxLtv(4n * W, 'invalid'), 25);
	assert.equal(displayMaxLtv(0n, (2n * W).toString()), null);
	for (const raw of [undefined, null, 2, '', '0', '-1', '+1', '1.1', '1e18', 'NaN', ' 1', '0x10', '9'.repeat(400), (W - 1n).toString(), (2n ** 256n).toString()]) {
		assert.equal(displayMaxLtv(undefined, raw), null, String(raw));
	}
	const source = fs.readFileSync(path.join(__dirname, '../components/open-position-form.tsx'), 'utf8');
	assert.match(source, /displayMaxLtv\(branchState.data\?\.mcr, markets.mcr\)/);
	assert.equal((source.match(/\bmaxLtvDisplay\b/g) ?? []).length, 3);
	assert.match(source, /readOpeningState\(publicClient, requireOpeningQuote\(branchState\), manager\)/);
});

test('graph Amount is a raw positive uint256 with 18 decimals, not human or aggregator units', () => {
	assert.equal(graphSpyDisplayPrice('650123456789012345678'), 650.1234567890124);
	assert.equal(graphSpyDisplayPrice('65000000000'), 0.000000065);
	assert.equal(graphSpyDisplayPrice('1'), 1e-18);
	for (const raw of [undefined, null, 650, '', '0', '-1', '+1', '650.12', '1e18', 'NaN', 'Infinity', ' 1', '0x10', '9'.repeat(400), (2n ** 256n).toString()]) {
		assert.equal(graphSpyDisplayPrice(raw), null, String(raw));
	}
});

function hookHarness(t, raw) {
	const { QueryClient, QueryObserver } = require('@tanstack/react-query');
	const cache = new QueryClient();
	const requests = [];
	const markets = { spyPrice: raw, borrowDetails: [], earnRewards: [] };
	const { validatedOraclePrice } = load('borrow-contract.ts');
	const { branchStateOptions } = load('use-branch-state.ts', {
		'./robinhood-client': { robinhoodPublicClient: { chain: { id: 46630 } } },
		'./opening-capacity': { readBranchState: async () => {
			const response = await new Promise((resolve, reject) => requests.push({ resolve, reject }));
			return { price: validatedOraclePrice(response.result), readAt: Date.now() };
		} },
	});
	const observer = new QueryObserver(cache, branchStateOptions);
	const { useSpyPrice } = load('use-spy-price.ts', {
		'./use-florin-markets': { useFlorinMarkets: () => markets },
		'./use-branch-state': { useBranchState: () => observer.getCurrentResult() },
	});
	let cleared = false;
	t.after(() => cache.clear());
	return { render: useSpyPrice, markets, requests,
		start: () => { const stop = observer.subscribe(() => {}); return () => { stop(); cleared = true; }; },
		refresh: () => observer.refetch(), cleared: () => cleared,
		mountSecond: () => new QueryObserver(cache, branchStateOptions).subscribe(() => {}),
	};
}
const flush = () => new Promise(resolve => setImmediate(resolve));

test('graph paints immediately while RPC is pending, then validated RPC wins over later graph updates', async t => {
	const h = hookHarness(t, (650n * W).toString());
	assert.deepEqual(h.render(), { price: 650, live: false, change24h: null });
	const cleanup = h.start();
	const second = h.mountSecond();
	t.after(second);
	assert.equal(h.requests.length, 1);
	assert.equal(h.render().price, 650);
	h.requests[0].resolve({ result: [651n * W, false] });
	await flush();
	assert.deepEqual(h.render(), { price: 651, live: true, change24h: null });
	h.markets.spyPrice = (700n * W).toString();
	assert.equal(h.render().price, 651);
	const pending = h.refresh();
	h.requests[1].reject(new Error('RPC offline'));
	await pending;
	assert.deepEqual(h.render(), { price: 651, live: false, change24h: null });
	cleanup();
	assert.equal(h.cleared(), true);
});

test('RPC-first beats late graph; unmount leaves a shared in-flight refresh available to other consumers', async t => {
	const h = hookHarness(t);
	assert.equal(h.render().price, 0);
	const cleanup = h.start();
	h.requests[0].resolve({ result: [652n * W, false] });
	await flush();
	h.markets.spyPrice = (650n * W).toString();
	assert.equal(h.render().price, 652);
	const pending = h.refresh();
	cleanup();
	h.requests[1].resolve({ result: [999n * W, false] });
	await pending;
	assert.equal(h.render().price, 999);
});

test('failed or invalid RPC keeps graph display non-live, retries can recover, invalid graph has no price', async t => {
	const h = hookHarness(t, (650n * W).toString());
	h.render();
	const cleanup = h.start();
	h.requests[0].resolve({ result: [999n * W, true] });
	await flush();
	assert.deepEqual(h.render(), { price: 650, live: false, change24h: null });
	h.markets.spyPrice = 'invalid';
	assert.equal(h.render().price, 0);
	assert.equal(h.render(649).price, 649);
	assert.equal(h.render(Infinity).price, 0);
	let pending = h.refresh();
	h.requests[1].resolve({ result: [0n, false] });
	await pending;
	assert.equal(h.render().live, false);
	pending = h.refresh();
	h.requests[2].resolve({ result: [653n * W, false] });
	await pending;
	assert.equal(h.render().price, 653);
	assert.equal(h.render().live, true);
	cleanup();
});

test('Markets requests spyPrice and preserves request options on old-schema or resolver-error fallback', async t => {
	const { fetchMarketResponse } = load('market-response.ts');
	const calls = [];
	let responses = [];
	t.mock.method(globalThis, 'fetch', async (url, options) => {
		calls.push({ url, options });
		const payload = responses.shift();
		return Response.json(payload, { status: payload.errors?.[0]?.message.startsWith('Cannot query field') ? 422 : 200 });
	});
	const options = { method: 'POST', headers: { 'cache-control': 'no-cache' }, next: { revalidate: 60 } };
	for (const error of [
		{ message: 'Cannot query field "spyPrice" on type "Query".' },
		{ message: 'lookup price error', path: ['spyPrice'] },
		{ message: 'Cannot query field "mcr" on type "Query".' },
		{ message: 'lookup MCR error', path: ['mcr'] },
	]) {
		calls.length = 0;
		responses = [{ data: null, errors: [error] }, { data: { borrowDetails: [], earnRewards: [] } }];
		assert.deepEqual((await (await fetchMarketResponse(options)).json()).data, { borrowDetails: [], earnRewards: [] });
		assert.equal(calls.length, 2);
		assert.match(JSON.parse(calls[0].options.body).query, /query Markets\s*\{\s*spyPrice/);
		const failed = error.path?.[0] ?? (error.message.includes('"mcr"') ? 'mcr' : 'spyPrice');
		assert.ok(!JSON.parse(calls[1].options.body).query.includes(`\t\t${failed}\n`));
		assert.equal(calls[1].options.next, options.next);
		assert.equal(calls[1].options.headers, options.headers);
	}
	for (const payload of [
		{ data: { spyPrice: (650n * W).toString(), borrowDetails: [], earnRewards: [] } },
		{ data: null, errors: [{ message: 'unrelated error', path: ['borrowDetails'] }] },
		{ data: null, errors: [{ message: 'lookup MCR', path: ['mcr'] }, { message: 'unrelated error', path: ['borrowDetails'] }] },
	]) {
		calls.length = 0;
		responses = [payload];
		assert.deepEqual(await (await fetchMarketResponse(options)).json(), payload);
		assert.equal(calls.length, 1);
	}
});

test('Markets recovers successive display failures without discarding healthy fields', async t => {
	const { fetchMarketResponse } = load('market-response.ts');
	const queries = [];
	const responses = [
		{ errors: [{ message: 'Cannot query field "mcr" on type "Query".' }] },
		{ errors: [{ message: 'oracle offline', path: ['spyPrice'] }] },
		{ data: { borrowDetails: [], earnRewards: [] } },
	];
	t.mock.method(globalThis, 'fetch', async (_url, options) => {
		queries.push(JSON.parse(options.body).query);
		return Response.json(responses.shift());
	});
	assert.deepEqual(await (await fetchMarketResponse({ method: 'POST' })).json(), { data: { borrowDetails: [], earnRewards: [] } });
	assert.equal(queries.length, 3);
	assert.match(queries[1], /spyPrice/);
	assert.doesNotMatch(queries[1], /\bmcr\b/);
	assert.doesNotMatch(queries[2], /spyPrice|\bmcr\b/);
});

test('HTTP and network failures remain failures rather than triggering unrelated fallbacks', async t => {
	const { fetchMarketResponse } = load('market-response.ts');
	let calls = 0;
	t.mock.method(globalThis, 'fetch', async () => {
		calls++;
		return new Response('upstream offline', { status: 503 });
	});
	const response = await fetchMarketResponse({ method: 'POST' });
	assert.equal(response.status, 503);
	assert.equal(await response.text(), 'upstream offline');
	assert.equal(calls, 1);
	t.mock.method(globalThis, 'fetch', async () => { throw new Error('network offline'); });
	await assert.rejects(fetchMarketResponse({ method: 'POST' }), /network offline/);
});

test('optimistic form price is isolated to the label, not borrowing or multiply risk inputs', () => {
	for (const name of ['open-position-form', 'multiply-form']) {
		const source = fs.readFileSync(path.join(__dirname, `../components/${name}.tsx`), 'utf8');
		assert.match(source, /graphSpyDisplayPrice\(markets.spyPrice\)/);
		assert.match(source, /Oracle price <b>\{displayPrice \? `\$\$\{money\(displayPrice\)\}`/);
		assert.equal((source.match(/\bdisplayPrice\b/g) ?? []).length, 3);
		assert.match(source, /validatedOraclePrice|readOpeningState/);
	}
});
