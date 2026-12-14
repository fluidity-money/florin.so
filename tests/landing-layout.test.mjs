import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import ts from 'typescript';

const read = path => readFileSync(new URL(path, import.meta.url), 'utf8');
const landing = read('../components/landing/landing.tsx');
const css = read('../components/landing/landing.module.css');
const globals = read('../app/globals.css');

test('borrow and multiply oracle metadata share the all-width row layout', () => {
	for (const form of ['open-position-form', 'multiply-form']) {
		assert.match(read(`../components/${form}.tsx`), /className="swap__meta swap__meta--oracle">\s*<span>\s*Oracle price/);
	}
	assert.match(globals, /\.swap \.swap__meta--oracle \{\s*display: grid;\s*grid-template-columns: minmax\(0, 1fr\) max-content;\s*column-gap: 12px;\s*align-items: baseline;/);
	assert.match(globals, /\.swap \.swap__meta--oracle > span:last-child \{\s*white-space: nowrap;\s*text-align: right;/);
	assert.ok(globals.indexOf('.swap .swap__meta--oracle {') > globals.indexOf('@media (max-width: 540px)', globals.indexOf('.swap--borrow .swap__meta {')));
});

test('landing layout and document-anchored painting do not change at hydration', () => {
	assert.doesNotMatch(landing + css, /useLayoutEffect|hero-offset|style\.setProperty/);
	assert.match(css, /min-height: calc\(100svh - var\(--landing-header-height\) - var\(--landing-top-space\)\)/);
	assert.match(css, /\.heroBg \{[^}]*position: absolute;[^}]*top: 0;[^}]*left: 0;[^}]*height: 100svh;/);
	assert.ok(landing.indexOf('className={s.heroBg}') < landing.indexOf('<section className={s.hero}'));
	assert.match(globals, /body:has\(\[data-landing-hero\]\) \{\s*position: relative;\s*isolation: isolate;/);
});

test('SSR CSS hides only the small-screen landing header connect CTA without reflow', () => {
	const rule = globals.match(/@media \(max-width: 760px\) \{\s*body:has\(\[data-landing-hero\]\)[\s\S]*?pointer-events: none;\s*\}\s*\}/)?.[0];
	assert.ok(rule);
	assert.match(rule, /:not\(:has\(\[data-past-borrow-form='true'\]\)\) \.site-header \[data-connect-wallet='true'\]/);
	assert.match(rule, /visibility: hidden/);
	assert.doesNotMatch(rule, /display: none/);
	assert.match(read('../components/Header.tsx'), /data-connect-wallet=\{true\}/);
	assert.match(landing, /data-past-borrow-form=\{pastBorrowForm\}/);
	assert.match(landing, /<div className=\{s.borrowForm\} ref=\{formRef\}>\s*<OpenPositionForm/);
	assert.match(read('../components/open-position-form.tsx'), /Connect wallet to continue/);
});

test('scroll visibility handles restored scroll, both directions, resize, expansion and cleanup', () => {
	const source = read('../components/landing/use-past-borrow-form.ts');
	const { outputText } = ts.transpileModule(source, { compilerOptions: { module: ts.ModuleKind.CommonJS } });
	let effect, cleanup, value, bottom = 300, pending, resized, disconnected = false;
	const listeners = new Map();
	const observed = [];
	const form = { getBoundingClientRect: () => ({ bottom }) };
	const body = {};
	const exports = {};
	const window = {
		addEventListener: (name, callback) => listeners.set(name, callback),
		removeEventListener: (name, callback) => { assert.equal(listeners.get(name), callback); listeners.delete(name); },
	};
	new Function('require', 'exports', 'window', 'document', 'ResizeObserver', 'requestAnimationFrame', 'cancelAnimationFrame', outputText)(
		() => ({ useState: initial => { value = initial; return [value, next => { value = next; }]; }, useEffect: callback => { effect = callback; } }),
		exports, window, { body },
		class { constructor(callback) { resized = callback; } observe(node) { observed.push(node); } disconnect() { disconnected = true; } },
		callback => { pending = callback; return 1; }, () => { pending = undefined; },
	);
	assert.equal(exports.usePastBorrowForm({ current: form }), false, 'SSR starts hidden');
	bottom = -10;
	cleanup = effect();
	assert.equal(value, true, 'restored scroll is checked immediately');
	assert.deepEqual(observed, [form, body]);
	for (const [event, position, expected] of [['scroll', 50, false], ['scroll', 0, true], ['resize', 20, false], ['pageshow', -50, true]]) {
		bottom = position;
		listeners.get(event)();
		pending();
		assert.equal(value, expected, event);
	}
	bottom = 100;
	resized();
	pending();
	assert.equal(value, false, 'expanded form is no longer past viewport');
	listeners.get('scroll')();
	cleanup();
	assert.equal(pending, undefined);
	assert.equal(disconnected, true);
	assert.equal(listeners.size, 0, 'route unmount removes all listeners');
});
