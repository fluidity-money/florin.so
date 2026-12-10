import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { runInNewContext } from 'node:vm';
import { renderToStaticMarkup } from 'react-dom/server';
import ts from 'typescript';

const require = createRequire(import.meta.url);
const source = readFileSync(new URL('../components/open-position-form.tsx', import.meta.url), 'utf8');

function renderLabel(start, end, values) {
	const offset = source.indexOf(start);
	assert.notEqual(offset, -1);
	const finish = source.indexOf(end, offset);
	assert.notEqual(finish, -1);
	const jsx = source.slice(offset, finish + end.length);
	const { outputText } = ts.transpileModule(`const label = (${jsx});`, {
		compilerOptions: { jsx: ts.JsxEmit.ReactJSX, module: ts.ModuleKind.CommonJS },
		fileName: 'label.tsx',
	});
	return renderToStaticMarkup(runInNewContext(`${outputText}\nlabel;`, {
		require,
		exports: {},
		money: (value, decimals = 2) => value.toFixed(decimals),
		...values,
	}));
}

for (const connected of [false, true]) {
	for (const spy of [0, 2]) {
		test(`collateral label: connected=${connected}, amount=${spy}`, () => {
			const html = renderLabel('<span className="swap__usd">', '</span>', {
				wallet: { connected }, spy, collateralUsd: spy * 100, walletBalance: 0,
			});
			assert.equal(html.includes('wallet'), connected);
			assert.equal(html.includes('$200.00'), spy > 0);
			assert.equal(html.includes('·'), connected && spy > 0);
			assert.doesNotMatch(html, /\$0\.00/);
		});
	}
}

for (const borrow of [0, 10]) {
	test(`FUSD loan label: amount=${borrow}`, () => {
		const html = renderLabel('<div className="swap__usd swap__loan-summary">', '</div>', {
			usdgSelected: false, borrow,
		});
		assert.equal(html.includes('$10.00'), borrow > 0);
		assert.doesNotMatch(html, /\$0\.00/);
	});
}
