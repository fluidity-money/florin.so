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

test('pool position shows only for a connected wallet with a deposit, rewards or a read error', () => {
	const body = stability.match(/function PoolPosition\([\s\S]*?\) \{\n([\s\S]*?)\n[\t ]+return \(/)?.[1];
	assert.ok(body);
	const show = new Function('connected', 'readFailed', 'deposit', 'fusdReward', 'spyReward', `${body}\nreturn true;`);
	assert.equal(show(false, false, 5n, 0n, 0n), null);
	assert.equal(show(true, false, 0n, 0n, 0n), null);
	assert.equal(show(true, false, 5n, 0n, 0n), true);
	assert.equal(show(true, false, 0n, 1n, 0n), true);
	assert.equal(show(true, false, 0n, 0n, 1n), true);
	assert.equal(show(true, true, 0n, 0n, 0n), true);
	assert.match(stability, /<PoolPosition\n[\t ]+connected=\{wallet\.connected\}\n[\t ]+readFailed=\{position\.isError\}/);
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
