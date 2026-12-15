import assert from 'node:assert/strict';
import { existsSync, readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, resolve } from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';
import ts from 'typescript';

const require = createRequire(import.meta.url);
const React = require('react');
const { renderToStaticMarkup } = require('react-dom/server');
const root = fileURLToPath(new URL('../', import.meta.url));
const empty = { borrowDetails: [], earnRewards: [] };
const snapshot = {
	spyPrice: '625000000000000000000',
	borrowDetails: [{ collateral: { name: 'SPY' }, avgRatePa: '4.25%', deposited: '125K', debtIssued: '42K' }],
	earnRewards: [{ collateral: { name: 'SPY' }, apr24hAvg: '8.5%', apr7dAvg: '7.25%', poolSize: '30K', coverage: '71%' }],
	marketSync: { indexedBlock: '12345' },
};

// Transpile in memory: exercise production modules without generating files or
// importing wallet/browser SDKs. React and React Query remain the real packages.
function moduleLoader(mocks = {}, globals = {}) {
	const modules = new Map();
	return function load(path) {
		const filename = resolve(root, path);
		if (modules.has(filename)) return modules.get(filename);
		const exports = {};
		modules.set(filename, exports);
		const { outputText } = ts.transpileModule(readFileSync(filename, 'utf8'), {
			fileName: filename,
			compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2022, jsx: ts.JsxEmit.ReactJSX, esModuleInterop: true },
		});
		const localRequire = name => {
			if (Object.hasOwn(mocks, name)) return mocks[name];
			if (!name.startsWith('.')) return require(name);
			const base = resolve(dirname(filename), name);
			const dependency = [base, `${base}.ts`, `${base}.tsx`].find(candidate => existsSync(candidate));
			assert.ok(dependency, `unresolved test dependency: ${name}`);
			return load(dependency);
		};
		new Function('require', 'exports', ...Object.keys(globals), outputText)(localRequire, exports, ...Object.values(globals));
		return exports;
	};
}

function providerModules() {
	let requests = 0;
	const passthrough = ({ children }) => children;
	const load = moduleLoader({
		'posthog-js': {},
		'posthog-js/react': { PostHogProvider: passthrough },
		'./wallet/wallet-provider': { WalletProvider: passthrough },
		'./ui-analytics': { UiAnalytics: () => null },
	}, {
		fetch: () => { requests++; throw new Error('SSR must not refresh markets'); },
	});
	return {
		...load('components/Providers.tsx'),
		...load('lib/use-florin-markets.ts'),
		requests: () => requests,
	};
}

test('actual Providers seeds the shared query before empty-default consumers render on the server', () => {
	const { Providers, useFlorinMarkets, requests } = providerModules();
	const seen = [];
	function Consumer() {
		const markets = useFlorinMarkets(empty);
		seen.push(markets);
		return React.createElement('output', null, markets.borrowDetails[0]?.deposited ?? 'missing');
	}
	const html = renderToStaticMarkup(React.createElement(Providers, { initialMarkets: snapshot },
		React.createElement(Consumer), React.createElement(Consumer)));
	assert.equal(html, '<output>125K</output><output>125K</output>');
	assert.deepEqual(seen, [snapshot, snapshot]);
	assert.equal(seen[0], seen[1], 'both consumers read the same query snapshot');
	assert.equal(requests(), 0, 'SSR must not invoke the browser query function');
});

test('separate Providers server renders do not leak snapshots between requests', () => {
	const { Providers, useFlorinMarkets, requests } = providerModules();
	function Consumer() {
		return React.createElement('output', null, useFlorinMarkets(empty).borrowDetails[0]?.deposited ?? 'unavailable');
	}
	const render = initialMarkets => renderToStaticMarkup(React.createElement(Providers, { initialMarkets }, React.createElement(Consumer)));
	assert.equal(render(snapshot), '<output>125K</output>');
	assert.equal(render(empty), '<output>unavailable</output>');
	const next = { ...snapshot, borrowDetails: [{ ...snapshot.borrowDetails[0], deposited: '250K' }] };
	assert.equal(render(next), '<output>250K</output>');
	assert.equal(requests(), 0);
});

function landingStats() {
	const filename = resolve(root, 'components/landing/landing.tsx');
	const source = ts.createSourceFile(filename, readFileSync(filename, 'utf8'), ts.ScriptTarget.Latest, true, ts.ScriptKind.TSX);
	const declaration = source.statements.find(node => ts.isFunctionDeclaration(node) && node.name?.text === 'Stats');
	assert.ok(declaration, 'test must render the actual landing Stats implementation');
	const { outputText } = ts.transpileModule(`${declaration.getText(source)}\nexport { Stats };`, {
		compilerOptions: { module: ts.ModuleKind.CommonJS, jsx: ts.JsxEmit.ReactJSX },
	});
	const exports = {};
	const styles = new Proxy({}, { get: (_, name) => name });
	new Function('require', 'exports', 's', 'useRef', 'useState', 'useEffect', outputText)(
		require, exports, styles, React.useRef, React.useState, React.useEffect,
	);
	return exports.Stats;
}

test('actual landing Stats emits final visible values in SSR, not count-up zeroes', () => {
	const format = value => `$${value.toLocaleString('en-US')}`;
	const html = renderToStaticMarkup(React.createElement(landingStats(), { items: [
		{ label: 'Deposited', value: 125000, format },
		{ label: 'Debt issued', value: 42000, format },
		{ label: 'Empty pool', value: 0, format },
		{ label: 'Unavailable', value: null, format },
	] }));
	// Ignore screen-reader-only copies: these already held final values before
	// the fix, while the actual visible count-up text remained zero until JS ran.
	const visible = html.replace(/<span class="srOnly">[\s\S]*?<\/span>/g, '');
	assert.match(visible, /\$125,000/);
	assert.match(visible, /\$42,000/);
	assert.equal((visible.match(/\$0(?=<)/g) ?? []).length, 1, 'only a genuine zero should display zero');
	assert.match(visible, /—/);
	assert.doesNotMatch(visible, /NaN|undefined/);
});

function serverGraph(fetch, timeout = milliseconds => AbortSignal.timeout(milliseconds)) {
	const errors = [];
	const deadlines = [];
	let cacheWrappers = 0;
	const load = moduleLoader({
		'server-only': {},
		// React cache needs an RSC dispatcher for request memoization. Here only
		// verify the exported loader is wrapped; do not pretend to emulate RSC.
		react: { ...React, cache: fn => { cacheWrappers++; return fn; } },
	}, {
		fetch,
		AbortSignal: { timeout: milliseconds => { deadlines.push(milliseconds); return timeout(milliseconds); } },
		console: { error: (...args) => errors.push(args) },
	});
	return { ...load('lib/florin-graph.ts'), errors, deadlines, cacheWrappers: () => cacheWrappers };
}

test('server graph returns validated data and checkpoint with cache policy and a five-second deadline', async () => {
	const requests = [];
	const { marketSync, ...data } = snapshot;
	const graph = serverGraph(async (url, options) => {
		requests.push({ url, options });
		return Response.json({ data, extensions: { florinIndexedBlock: marketSync.indexedBlock } });
	});
	assert.deepEqual(await graph.fetchFlorinMarkets(), snapshot);
	assert.equal(requests.length, 1);
	const { url, options } = requests[0];
	assert.equal(url, 'https://graph.superposition.so/robinhood-testnet/florin');
	assert.equal(options.method, 'POST');
	assert.equal(options.headers['cache-control'], 'no-cache');
	assert.deepEqual(options.next, { revalidate: 60 });
	assert.ok(options.signal instanceof AbortSignal);
	assert.match(JSON.parse(options.body).query, /borrowDetails/);
	assert.deepEqual(graph.deadlines, [5000]);
	assert.equal(graph.cacheWrappers(), 1);
	assert.deepEqual(graph.errors, []);
});

test('display-field fallback retries share the same server deadline', async () => {
	const requests = [];
	const { marketSync, ...data } = snapshot;
	delete data.spyPrice;
	const graph = serverGraph(async (_url, options) => {
		requests.push(options);
		if (requests.length === 1) return Response.json({
			errors: [{ message: 'Cannot query field "spyPrice" on type "Query"' }],
		}, { status: 422 });
		return Response.json({ data, extensions: { florinIndexedBlock: marketSync.indexedBlock } });
	});
	assert.deepEqual(await graph.fetchFlorinMarkets(), { ...data, marketSync });
	assert.equal(requests.length, 2);
	assert.ok(requests[0].signal instanceof AbortSignal);
	assert.equal(requests[0].signal, requests[1].signal, 'retry must not restart the deadline');
	assert.deepEqual(graph.deadlines, [5000]);
	assert.doesNotMatch(JSON.parse(requests[1].body).query, /\bspyPrice\b/);
	assert.deepEqual(graph.errors, []);
});

for (const [name, response] of [
	['HTTP failure', () => new Response('unavailable', { status: 503 })],
	['GraphQL errors', () => Response.json({ data: snapshot, errors: [{ message: 'indexer unavailable' }] })],
	['invalid market data', () => Response.json({ data: { borrowDetails: [{}], earnRewards: [] } })],
	['malformed JSON', () => new Response('not json')],
	['network failure', () => { throw new Error('connection refused'); }],
]) {
	test(`server graph safely returns an empty snapshot on ${name}`, async () => {
		const graph = serverGraph(async () => response());
		assert.deepEqual(await graph.fetchFlorinMarkets(), empty);
		assert.equal(graph.errors.length, 1);
		assert.match(graph.errors[0][0], /Unable to load cached Florin market data/);
	});
}

test('server graph aborts a stalled request and returns the unavailable snapshot', async () => {
	const controller = new AbortController();
	const reason = new DOMException('Graph deadline exceeded', 'TimeoutError');
	let requestSignal;
	const graph = serverGraph((_url, { signal }) => {
		requestSignal = signal;
		return new Promise((_resolve, reject) => {
			assert.ok(signal, 'request must carry the deadline signal');
			signal.addEventListener('abort', () => reject(signal.reason), { once: true });
			queueMicrotask(() => controller.abort(reason));
		});
	}, () => controller.signal);
	assert.deepEqual(await graph.fetchFlorinMarkets(), empty);
	assert.equal(requestSignal, controller.signal);
	assert.equal(requestSignal.aborted, true);
	assert.deepEqual(graph.deadlines, [5000]);
	assert.equal(graph.errors.length, 1);
	assert.equal(graph.errors[0][1], reason);
});
