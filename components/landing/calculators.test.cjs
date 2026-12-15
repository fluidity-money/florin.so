const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const Module = require('node:module');
const ts = require('typescript');
const React = require('react');
const { renderToStaticMarkup } = require('react-dom/server');

function loader(mocks = {}, loaded = []) {
	const cache = new Map();
	function load(filename) {
		filename = path.resolve(__dirname, filename);
		if (cache.has(filename)) return cache.get(filename).exports;
		loaded.push(path.basename(filename));
		const mod = new Module(filename, module);
		cache.set(filename, mod);
		mod.filename = filename;
		mod.paths = Module._nodeModulePaths(__dirname);
		const original = mod.require.bind(mod);
		mod.require = id => {
			if (id in mocks) return mocks[id];
			if (id.endsWith('.css')) return new Proxy({}, { get: (_, key) => key });
			if (id === 'next/link') return { __esModule: true, default: ({ children, ...props }) => React.createElement('a', props, children) };
			if (id.endsWith('/analytics')) return { captureEvent() {} };
			if (id.startsWith('.')) {
				const base = path.resolve(path.dirname(filename), id);
				return load(['.tsx', '.ts'].map(ext => base + ext).find(fs.existsSync));
			}
			return original(id);
		};
		mod._compile(ts.transpileModule(fs.readFileSync(filename, 'utf8'), {
			compilerOptions: { jsx: ts.JsxEmit.ReactJSX, target: ts.ScriptTarget.ES2022, module: ts.ModuleKind.CommonJS, esModuleInterop: true },
		}).outputText, filename);
		return mod.exports;
	}
	return load;
}

const props = { spyPrice: 650, earnApr: 0.12 };
test('SSR retains real amounts, yield, SVG, links and layout without loading interactive modules', () => {
	const loaded = [];
	const load = loader({}, loaded);
	const { Calculators } = load('./calculators.tsx');
	const html = renderToStaticMarkup(React.createElement(Calculators, props));
	assert.match(html, /value="10000"/);
	assert.match(html, /You could earn/);
	assert.match(html, /12\.00%/);
	assert.match(html, /ending with \$11,268/);
	assert.match(html, /<svg[^>]*height="200"[^>]*role="img"/);
	assert.match(html, /<path[^>]*d="M/);
	assert.match(html, /href="#borrow"/);
	assert.match(html, /href="\/stability"/);
	assert.match(html, /aria-labelledby="calc-tab-earn"/);
	assert.ok(!loaded.includes('calculator-panel.tsx'));
	assert.ok(!loaded.includes('line-chart.tsx'));
	const { CalculatorPanel } = load('./calculator-panel.tsx');
	const { EarnView } = load('./earn-view.tsx');
	const initial = renderToStaticMarkup(React.createElement(EarnView, { apr: props.earnApr }));
	const enhanced = renderToStaticMarkup(React.createElement(CalculatorPanel, { ...props, tab: 'earn' }));
	assert.equal(initial.replaceAll(' disabled=""', ''), enhanced, 'enhancement preserves the complete initial layout and values');
});

test('unknown APR remains honest and never invents a chart or yield', () => {
	const { Calculators } = loader()('./calculators.tsx');
	const html = renderToStaticMarkup(React.createElement(Calculators, { ...props, earnApr: null }));
	assert.match(html, /You could earn/);
	assert.match(html, /ending with —/);
	assert.doesNotMatch(html, /<svg/);
});

function harness(t, { observer = true, reject = false } = {}) {
	const slots = [];
	const effects = [];
	let cursor = 0;
	let requests = 0;
	let callback;
	let disconnected = 0;
	let options;
	const fakeReact = { ...React,
		useRef(initial) { const i = cursor++; return slots[i] ??= { current: initial }; },
		useState(initial) { const i = cursor++; if (!(i in slots)) slots[i] = initial; return [slots[i], value => { slots[i] = typeof value === 'function' ? value(slots[i]) : value; }]; },
		useCallback(fn) { return fn; },
		useEffect(fn) { effects.push(fn); },
		useLayoutEffect() {},
	};
	const originalObserver = global.IntersectionObserver;
	const originalDocument = global.document;
	const originalAnchor = global.HTMLAnchorElement;
	global.document = { activeElement: null };
	global.HTMLAnchorElement = class {};
	global.IntersectionObserver = observer ? class {
		constructor(cb, opts) { callback = cb; options = opts; }
		observe() {}
		disconnect() { disconnected++; }
	} : undefined;
	t.after(() => {
		global.IntersectionObserver = originalObserver;
		global.document = originalDocument;
		global.HTMLAnchorElement = originalAnchor;
	});
	const panel = () => null;
	const mocks = { react: fakeReact };
	Object.defineProperty(mocks, './calculator-panel', { get() {
		requests++;
		if (reject) { reject = false; throw new Error('offline'); }
		return { CalculatorPanel: panel };
	} });
	const { Calculators } = loader(mocks)('./calculators.tsx');
	function render(nextProps = props) { cursor = 0; return Calculators(nextProps); }
	const tree = render();
	tree.props.ref.current = { contains: () => false };
	const cleanup = effects[0]();
	return { render, tree, cleanup, panel, enter: value => callback([{ isIntersecting: value }]), requests: () => requests, options: () => options, disconnected: () => disconnected };
}
const flush = () => new Promise(resolve => setImmediate(resolve));

test('does not request until near viewport; loads once, disconnects, and uses the latest props', async t => {
	const h = harness(t);
	assert.equal(h.requests(), 0);
	assert.deepEqual(h.options(), { rootMargin: '300px' });
	h.enter(false);
	await flush();
	assert.equal(h.requests(), 0);
	h.enter(true);
	h.tree.props.onPointerEnter();
	await flush();
	assert.equal(h.requests(), 1);
	assert.equal(h.disconnected(), 1);
	const panel = h.render({ spyPrice: 700, earnApr: 0.2 }).props.children[1].props.children;
	assert.equal(panel.type, h.panel);
	assert.equal(panel.props.spyPrice, 700);
	assert.equal(panel.props.earnApr, 0.2);
	h.cleanup();
	assert.equal(h.disconnected(), 2);
});

test('keyboard focus activates; failed chunks retain HTML and can retry', async t => {
	const h = harness(t, { reject: true });
	h.tree.props.onFocusCapture();
	await flush();
	let tree = h.render();
	assert.equal(tree.props.children[1].props.children.type.name, 'EarnView');
	const error = tree.props.children[2];
	assert.equal(error.props.role, 'status');
	error.props.children[1].props.onClick();
	await flush();
	tree = h.render();
	assert.equal(tree.props.children[1].props.children.type, h.panel);
	assert.equal(h.requests(), 2);
	h.cleanup();
});

test('missing IntersectionObserver enhances rather than leaving controls disabled', async t => {
	const h = harness(t, { observer: false });
	await flush();
	assert.equal(h.requests(), 1);
	assert.equal(h.render().props.children[1].props.children.type, h.panel);
	h.cleanup();
});

test('tab selection while loading is honored without relabelling the SSR earn panel', async t => {
	const h = harness(t);
	h.tree.props.children[0].props.children[1].props.onClick();
	assert.equal(h.render().props.children[1].props['aria-labelledby'], 'calc-tab-earn');
	await flush();
	const tree = h.render();
	assert.equal(tree.props.children[1].props['aria-labelledby'], 'calc-tab-multiply');
	assert.equal(tree.props.children[1].props.children.props.tab, 'multiply');
	h.cleanup();
});

test('unmount before chunk arrival does not update the panel', async t => {
	const h = harness(t);
	h.enter(true);
	h.cleanup();
	await flush();
	assert.equal(h.render().props.children[1].props.children.type.name, 'EarnView');
});
