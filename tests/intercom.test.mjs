import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { runInNewContext } from 'node:vm';

const read = (path) => readFileSync(new URL(`../${path}`, import.meta.url), 'utf8');
const source = read('public/intercom.js');

test('site loads the same Intercom integration as the docs after hydration', () => {
	assert.equal(source, read('docs/_static/intercom.js'));
	assert.match(read('app/layout.tsx'), /import Script from 'next\/script'/);
	assert.match(read('app/layout.tsx'), /<Script src="\/intercom.js" strategy="afterInteractive" \/>/);
});

test('loader configures the docs workspace and queues calls without duplicate scripts', () => {
	const scripts = [];
	const window = {};
	const document = {
		createElement: (tag) => {
			assert.equal(tag, 'script');
			return {};
		},
		head: { appendChild: (script) => scripts.push(script) },
	};
	runInNewContext(source, { window, document });
	assert.equal(window.intercomSettings.app_id, 'jb9xe7a2');
	assert.deepEqual(Object.keys(window.intercomSettings), ['app_id']);
	assert.equal(scripts.length, 1);
	assert.equal(scripts[0].src, 'https://widget.intercom.io/widget/jb9xe7a2');
	assert.equal(scripts[0].async, true);
	window.Intercom('show');
	assert.equal(window.Intercom.q[0][0], 'show');
	runInNewContext(source, { window, document });
	assert.equal(scripts.length, 1);
	assert.equal(window.Intercom.q[1][0], 'update');
	assert.equal(window.Intercom.q[1][1], window.intercomSettings);
});

test('an already loaded Messenger is updated instead of replaced', () => {
	const calls = [];
	const Intercom = (...args) => calls.push(args);
	const window = { Intercom };
	runInNewContext(source, { window });
	assert.equal(window.Intercom, Intercom);
	assert.equal(calls.length, 1);
	assert.equal(calls[0][0], 'update');
	assert.equal(calls[0][1], window.intercomSettings);
});
