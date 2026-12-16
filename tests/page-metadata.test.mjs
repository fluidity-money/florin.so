import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';
import ts from 'typescript';

const read = (path) => readFileSync(new URL(`../${path}`, import.meta.url), 'utf8');
const compile = (source) => ts.transpileModule(source, {
	compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2022 },
}).outputText;
const shared = { exports: {} };
vm.runInNewContext(compile(read('lib/page-metadata.ts')), shared);

// Evaluate the actual metadata initializer without importing wallet/UI code.
function metadata(path) {
	const source = ts.createSourceFile(path, read(path), ts.ScriptTarget.Latest, true, ts.ScriptKind.TSX);
	const declaration = source.statements.filter(ts.isVariableStatement)
		.flatMap((statement) => [...statement.declarationList.declarations])
		.find((item) => item.name.getText(source) === 'metadata');
	assert.ok(declaration?.initializer, `metadata export in ${path}`);
	const context = { ...shared.exports, URL };
	return vm.runInNewContext(`(${declaration.initializer.getText(source)})`, context);
}

for (const [path, canonical] of [
	['app/page.tsx', '/'],
	['app/open/page.tsx', '/'],
	['app/leverage/page.tsx', '/leverage'],
	['app/stability/page.tsx', '/stability'],
]) {
	test(`${path} has intentional canonical and matching search/social copy`, () => {
		const data = metadata(path);
		assert.equal(data.alternates.canonical, canonical);
		assert.equal(data.openGraph.url, canonical);
		assert.equal(data.openGraph.title, data.title);
		assert.equal(data.twitter.title, data.title);
		assert.equal(data.openGraph.description, data.description);
		assert.equal(data.twitter.description, data.description);
		assert.doesNotMatch(data.description, /testnet/i);
		assert.match(data.description, /Robinhood Chain/);
		assert.equal(data.openGraph.images[0].url, '/og-image-v3.jpg');
		assert.equal(data.twitter.card, 'summary_large_image');
		assert.equal(data.twitter.site, '@florinprotocol');
		assert.notEqual(data.robots?.index, false);
	});
}

test('product pages have distinct titles and descriptions', () => {
	const pages = ['app/page.tsx', 'app/leverage/page.tsx', 'app/stability/page.tsx'].map(metadata);
	assert.equal(new Set(pages.map((page) => page.title)).size, pages.length);
	assert.equal(new Set(pages.map((page) => page.description)).size, pages.length);
});

test('root metadata does not leak homepage canonical or product copy to other routes', () => {
	const data = metadata('app/layout.tsx');
	assert.equal(data.metadataBase.href, 'https://florin.so/');
	assert.equal(data.alternates, undefined);
	assert.equal(data.openGraph, undefined);
	assert.equal(data.twitter, undefined);
	assert.equal(data.description, undefined);
});

for (const path of ['app/position/page.tsx', 'app/vault/page.tsx', 'app/vault/[slug]/page.tsx', 'app/swap/page.tsx']) {
	test(`${path} is explicitly noindexed without a homepage canonical`, () => {
		const data = metadata(path);
		assert.equal(data.robots.index, false);
		assert.equal(data.robots.follow, path !== 'app/swap/page.tsx');
		assert.equal(data.alternates, undefined);
	});
}

test('sitemap lists only canonical indexable product pages', () => {
	const context = { exports: {} };
	vm.runInNewContext(compile(read('app/sitemap.ts')), context);
	const urls = Array.from(context.exports.default(), (entry) => entry.url).sort();
	assert.deepEqual(urls, ['https://florin.so/', 'https://florin.so/leverage', 'https://florin.so/stability']);
});
