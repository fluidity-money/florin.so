import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import test from 'node:test';

const require = createRequire(import.meta.url);
const browserslist = require('next/dist/compiled/browserslist');
const { getSupportedBrowsers } = require('next/dist/build/get-supported-browsers');
const root = fileURLToPath(new URL('../', import.meta.url));

test('production compilation uses the pinned Baseline widely available browser policy', () => {
	const policy = ['baseline widely available on 2026-12-28'];
	assert.deepEqual(browserslist.loadConfig({ path: root }), policy);
	// Next silently falls back to its defaults when a browser query is invalid.
	// Resolve with the actual compiler dependency to catch that failure mode.
	assert.deepEqual(getSupportedBrowsers(root, false), browserslist(policy));
});
