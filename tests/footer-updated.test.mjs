import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { execFileSync } from 'node:child_process';
import { runInNewContext } from 'node:vm';
import { test } from 'node:test';
import ts from 'typescript';
import { createElement } from 'react';
import { renderToStaticMarkup } from 'react-dom/server';

const require = createRequire(import.meta.url);
const root = new URL('../', import.meta.url);

function renderStamp(date, tag) {
	const source = readFileSync(new URL('components/Footer.tsx', root), 'utf8');
	const compiled = ts.transpileModule(`${source}\nexport { VersionStamp };`, {
		compilerOptions: { jsx: ts.JsxEmit.ReactJSX, module: ts.ModuleKind.CommonJS },
	}).outputText;
	const module = { exports: {} };
	runInNewContext(compiled, {
		module, exports: module.exports,
		require: name => name === 'react/jsx-runtime' ? require(name) : {},
		process: { env: { NEXT_PUBLIC_COMMIT_DATE: date, NEXT_PUBLIC_RELEASE_TAG: tag } },
	});
	return renderToStaticMarkup(createElement(module.exports.VersionStamp));
}

test('footer displays the commit date instead of the release tag and retains its source link', () => {
	const html = renderStamp('2026-01-02', 'release-example');
	assert.match(html, /Updated at <time dateTime="2026-01-02">2026-01-02<\/time>/i);
	assert.match(html, /href="https:\/\/github.com\/fluidity-money\/florin.so\/tree\/release-example"/);
	assert.equal(html.replace(/<[^>]+>/g, ''), 'Updated at 2026-01-02');
	assert.match(html, /rel="noopener noreferrer"/);
});

test('untagged builds show the date; missing commit metadata does not invent a date', () => {
	assert.match(renderStamp('2026-01-02', ''), /^<span/);
	assert.equal(renderStamp('', 'release-example'), '');
});

test('build metadata uses the checked-out commit date', () => {
	const config = require('../next.config.js');
	const expected = execFileSync('git', ['log', '-1', '--format=%cs', 'HEAD'], { cwd: root }).toString().trim();
	assert.equal(config.env.NEXT_PUBLIC_COMMIT_DATE, expected);
});
