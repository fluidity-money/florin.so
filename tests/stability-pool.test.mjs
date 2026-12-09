import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';

const stability = readFileSync(new URL('../components/stability-pool.tsx', import.meta.url), 'utf8');

test('stability page reads the connected wallet position and rewards', () => {
  assert.match(stability, /getCompoundedBoldDeposit/);
  assert.match(stability, /getDepositorCollGain/);
  assert.match(stability, /getDepositorYieldGainWithPending/);
  assert.match(stability, /stashedColl/);
  assert.match(stability, /functionName: 'getTotalBoldDeposits'/);
  assert.match(stability, /functionName: 'deposits'/);
  assert.match(stability, /Your pool position/);
});

test('disconnected pool position opens only the wallet prompt and reports connection failures', async () => {
	const card = stability.slice(stability.indexOf('<div className="pool pool--position">'), stability.indexOf('<Tabs'));
	assert.match(card, /!wallet.connected &&/);
	assert.match(card, /type="button"/);
	assert.match(card, /aria-label="Connect wallet to view your pool position"/);
	const handler = card.match(/onClick=\{async \(\) => \{([\s\S]*?)\n\t{6}\}\}/);
	assert.ok(handler);
	const errors = [];
	let connections = 0;
	const wallet = { connect: async () => { connections++; } };
	const click = new Function('wallet', 'setError', 'errorMessage', `return async () => {${handler[1]}}`)(wallet, value => errors.push(value), cause => cause.message);
	await click();
	assert.equal(connections, 1);
	assert.deepEqual(errors, [null]);
	wallet.connect = async () => { throw new Error('Connection rejected'); };
	await click();
	assert.deepEqual(errors, [null, null, 'Connection rejected']);
});

test('stability page can deposit and withdraw FUSD', () => {
  assert.match(stability, /functionName: 'provideToSP'/);
  assert.match(stability, /functionName: 'withdrawFromSP'/);
	// Deposits need no FUSD approval; the pool pulls through sendToPool.
	assert.doesNotMatch(stability, /functionName: '(approve|allowance)'/);
	assert.doesNotMatch(stability, /approving|Approve FUSD/);
  assert.match(stability, /CONTRACTS\.stabilityPool/);
  assert.match(stability, /Deposit FUSD/);
  assert.match(stability, /Withdraw FUSD/);
});

test('earn tabs show Compound before Claim rewards', () => {
	assert.match(stability, /\['update', 'compound', 'claim'\] as const/);
});

test('stability page can claim FUSD and SPY rewards', () => {
  assert.match(stability, /functionName: 'claimAllCollGains'/);
  assert.match(stability, /Claim rewards/);
  assert.match(stability, /withdrawFromSP/);
});

test('stability transactions expose progress, errors, and explorer links', () => {
  assert.match(stability, /Waiting for confirmation/);
  assert.match(stability, /role="alert"/);
  assert.match(stability, /blockExplorers\.default\.url/);
  assert.match(stability, /setAmountStr\(formatUnits\(maxAmount, 18\)\)/);
  assert.doesNotMatch(stability, /replaceAll\(','/);
  assert.doesNotMatch(stability, /transactions coming soon/i);
});
