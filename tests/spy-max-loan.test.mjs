import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import ts from 'typescript';
import { formatUnits, parseUnits } from 'viem';

const source = readFileSync(new URL('../components/open-position-form.tsx', import.meta.url), 'utf8');
const body = source.match(/useEffect\(\(\) => \{\n\t\tconst request = maxLoanRequest.current;([\s\S]*?)\n\t\}, \[account, wallet.connected/)[1];
const js = ts.transpile('const request = maxLoanRequest.current;' + body, { target: ts.ScriptTarget.ES2022 });
const run = new Function('maxLoanRequest', 'account', 'wallet', 'loanToken', 'collateralWei', 'rateWei', 'pending', 'quoteReady', 'usdgSelected', 'swap', 'maxBorrowWei', 'formatUnits', 'DEBT_SUGGESTIONS', 'usdgPrincipal', 'parseUnits', 'MIN_DEBT', 'setDebtStr', js);

for (const token of ['FUSD', 'USDG']) {
	test(`SPY Max fills the middle ${token} loan once, after the current quote arrives`, () => {
		const request = { current: { account: 'wallet', loanToken: token, collateralWei: 10n, rateWei: 1n } };
		const values = [];
		const decimals = token === 'USDG' ? 6 : 18;
		const apply = (ready, collateral = 10n, capacity = '4000') => run(request, 'wallet', { connected: true }, token, collateral, 1n, false, ready, token === 'USDG', { decimals }, parseUnits(capacity, decimals), formatUnits, [0.5, 0.75, 0.88], amount => amount * 10n ** BigInt(18 - decimals), parseUnits, parseUnits('1000', 18), value => values.push(value));
		apply(false);
		assert.deepEqual(values, []);
		assert.ok(request.current);
		apply(true);
		assert.deepEqual(values, ['3000']);
		assert.equal(request.current, null);
		apply(true);
		assert.deepEqual(values, ['3000']);
		request.current = { account: 'wallet', loanToken: token, collateralWei: 10n, rateWei: 1n };
		apply(true, 11n);
		assert.equal(request.current, null);
		assert.deepEqual(values, ['3000']);
		request.current = { account: 'wallet', loanToken: token, collateralWei: 10n, rateWei: 1n };
		apply(true, 10n, '1000');
		assert.deepEqual(values, ['3000']);
	});
}

test('manual edits cancel pending Max loan selection before marking engagement', () => {
	assert.match(source, /function markFormStarted[^]*?maxLoanRequest.current = null;\n\t\tsetEngaged\(true\)/);
	assert.match(source, /maxLoanRequest.current = \{ account, loanToken, collateralWei: chainState.data.balance, rateWei \};\n\s*setSpyStr\(formatUnits\(chainState.data.balance, 18\)\);\n\s*setDebtStr\(''\)/);
});
