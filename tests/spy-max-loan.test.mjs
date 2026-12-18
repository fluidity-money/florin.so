import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import ts from 'typescript';
import { loanControlsSource, executeLoanControl } from './loan-controls-source-helper.mjs';
import { formatUnits, parseUnits } from 'viem';

const source = readFileSync(new URL('../components/open-position-form.tsx', import.meta.url), 'utf8');
const controls = loanControlsSource(source);
const body = controls.maxLoanEffect();
const js = ts.transpile(body, { target: ts.ScriptTarget.ES2022 });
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
		assert.equal(request.current, null);
		assert.deepEqual(values, ['3000']);
	});

	test(`SPY Max cancels obsolete ${token} requests without filling debt`, () => {
		const decimals = token === 'USDG' ? 6 : 18;
		for (const changed of [
			{ account: 'other-wallet' }, { wallet: { connected: false } },
			{ loanToken: token === 'USDG' ? 'FUSD' : 'USDG' },
			{ collateralWei: 11n }, { rateWei: 2n }, { pending: true },
		]) {
			const maxLoanRequest = { current: { account: 'wallet', loanToken: token, collateralWei: 10n, rateWei: 1n } };
			const values = [];
			executeLoanControl(body, {
				maxLoanRequest, account: 'wallet', wallet: { connected: true }, loanToken: token,
				collateralWei: 10n, rateWei: 1n, pending: false, quoteReady: true,
				usdgSelected: token === 'USDG', swap: { decimals }, maxBorrowWei: parseUnits('4000', decimals),
				formatUnits, DEBT_SUGGESTIONS: [0.5, 0.75, 0.88], parseUnits, MIN_DEBT: parseUnits('1000', 18),
				usdgPrincipal: amount => amount * 10n ** BigInt(18 - decimals), setDebtStr: value => values.push(value),
				...changed,
			});
			assert.equal(maxLoanRequest.current, null);
			assert.deepEqual(values, []);
		}
	});
}

test('manual edits cancel the timer and pending Max before engagement, emitting start only once', () => {
	const maxLoanRequest = { current: {} };
	const formStarted = { current: false };
	const calls = [];
	const scope = {
		firstField: 'collateral', maxLoanRequest, formStarted,
		autoLoanTimer: { current: 42 },
		clearTimeout: timer => calls.push(['clear', timer]),
		setEngaged: engaged => {
			assert.equal(maxLoanRequest.current, null);
			calls.push(['engaged', engaged]);
		},
		wallet: { connected: true }, spyMarketDetails: {},
		captureEvent: (...args) => calls.push(args),
	};
	executeLoanControl(controls.functionBody('markFormStarted'), scope);
	executeLoanControl(controls.functionBody('markFormStarted'), scope);
	assert.deepEqual(calls, [
		['clear', 42], ['engaged', true],
		['position_open_form_started', { first_field: 'collateral', wallet_connected: true, market_data_available: true }],
		['clear', 42], ['engaged', true],
	]);
	assert.equal(formStarted.current, true);
});

test('SPY Max queues the balance quote, resumes automatic loans and clears the old debt', () => {
	const maxLoanRequest = { current: null };
	const loanSetByUser = { current: true };
	const calls = [];
	const balance = parseUnits('12.5', 18);
	executeLoanControl(controls.maxCollateralClick(), {
		pending: false, wallet: { connected: true }, chainState: { data: { balance }, isError: false },
		account: 'wallet', loanToken: 'FUSD', rateWei: 1n, maxLoanRequest, loanSetByUser, formatUnits,
		markFormStarted: field => calls.push(['started', field]),
		captureEvent: (...args) => calls.push(args),
		setSpyStr: value => calls.push(['collateral', value]),
		setDebtStr: value => calls.push(['debt', value]),
	});
	assert.deepEqual(maxLoanRequest.current, { account: 'wallet', loanToken: 'FUSD', collateralWei: balance, rateWei: 1n });
	assert.equal(loanSetByUser.current, false);
	assert.deepEqual(calls, [
		['started', 'collateral'], ['max_amount_selected', { context: 'open_position', asset: 'SPY' }],
		['collateral', '12.5'], ['debt', ''],
	]);
});
