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

test('common errors documents frontend issues with an action for every issue', () => {
	assert.match(read('docs/index.rst'), /^   common-errors$/m);
	const document = read('docs/common-errors.rst');
	const headings = [...document.matchAll(/^(.+)\n([=~-]+)\n/gm)];
	assert.ok(headings.some(heading => heading[2].startsWith('~')), 'expected troubleshooting entries');
	for (const [index, heading] of headings.entries()) {
		assert.ok(heading[2].length >= heading[1].length, heading[1]);
		if (!heading[2].startsWith('~')) continue;
		const body = document.slice(heading.index + heading[0].length, headings[index + 1]?.index ?? document.length);
		assert.match(body, /\*\*What to do:\*\*\s+\S/, `${heading[1]}: missing actionable guidance`);
		assert.ok(body.split('**What to do:**')[0].trim(), `${heading[1]}: missing explanation`);
	}
	assert.doesNotMatch(document, /GovernanceUpgradeFlowThrough|CallerNotBorrowerOperations|SPPenaltyTooLow|Indexer cannot insert events/);
	assert.match(document, /Never share your seed phrase/);
});
