import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';
import { test } from 'node:test';
import ts from 'typescript';
import { createRequire } from 'node:module';
import { createElement } from 'react';
import { renderToStaticMarkup } from 'react-dom/server';

const root = new URL('../', import.meta.url);
const read = file => readFileSync(new URL(file, root), 'utf8');

test('error support renders the requested copy and a safe documentation link', () => {
	const source = ts.transpileModule(read('components/error-support.tsx'), {
		compilerOptions: { jsx: ts.JsxEmit.ReactJSX, module: ts.ModuleKind.CommonJS },
	}).outputText;
	const module = { exports: {} };
	new Function('require', 'module', 'exports', source)(createRequire(import.meta.url), module, module.exports);
	const html = renderToStaticMarkup(createElement(module.exports.ErrorSupport));
	assert.equal(html.replace(/<[^>]+>/g, ''), 'Having issues? Get more info on the error and reach our support team here');
	assert.match(html, /href="https:\/\/docs\.florin\.so\/common-errors\/"/);
	assert.match(html, /target="_blank" rel="noopener noreferrer"/);
});

test('every application error alert includes the shared support CTA', () => {
	let alerts = 0;
	for (const file of readdirSync(new URL('components/', root), { recursive: true })) {
		if (!file.endsWith('.tsx')) continue;
		const source = read(`components/${file}`);
		const tree = ts.createSourceFile(file, source, ts.ScriptTarget.Latest, true, ts.ScriptKind.TSX);
		function visit(node) {
			if (ts.isJsxElement(node)) {
				const alert = node.openingElement.attributes.properties.some(attribute =>
					ts.isJsxAttribute(attribute) && attribute.name.text === 'role'
					&& attribute.initializer && ts.isStringLiteral(attribute.initializer)
					&& attribute.initializer.text === 'alert');
				if (alert) {
					alerts++;
					assert.match(node.getText(tree), /<ErrorSupport\s*\/>/, `${file}: alert is missing support`);
				}
			}
			ts.forEachChild(node, visit);
		}
		visit(tree);
	}
	assert.ok(alerts >= 8, 'expected wallet, borrow, manage, leverage and pool alerts');
});

test('common errors is a heading-only document included in the docs navigation', () => {
	assert.match(read('docs/index.rst'), /^   common-errors$/m);
	const sections = read('docs/common-errors.rst').trim().split(/\n\s*\n/);
	assert.ok(sections.length > 300);
	for (const section of sections) {
		const [heading, underline, ...extra] = section.split('\n');
		assert.equal(extra.length, 0, heading);
		assert.match(underline, /^(=+|-+|~+)$/);
		assert.ok(underline.length >= heading.length, heading);
	}
});
