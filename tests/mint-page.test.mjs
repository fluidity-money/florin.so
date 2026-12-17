import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';

const read = (path) => readFileSync(new URL(`../${path}`, import.meta.url), 'utf8');

test('borrow page labels the selected output token while keeping USDG debt in FUSD', () => {
	const open = read('components/open-position-form.tsx');

	assert.doesNotMatch(open, /BOLD/);
	assert.match(open, /useState<LoanToken>\('FUSD'\)/);
	assert.match(open, /aria-label=\{`\$\{loanToken\} to borrow`\}/);
	assert.match(open, /usdgSelected \? 'USDG borrowed' : 'FUSD minted'/);
	assert.match(open, /usdgSelected \? 'Borrow USDG →' : 'Mint FUSD →'/);
	assert.match(open, /Your debt and repayments are in FUSD/);
});

test('mint page shows liquidation price for the proposed position', () => {
  const open = read('components/open-position-form.tsx');

  assert.match(open, /const liquidationPrice =/);
  assert.match(open, /Liquidation price/);
});

test('borrowing Loan has no Max button while collateral retains Max', () => {
	const open = read('components/open-position-form.tsx');
	const loan = open.slice(open.indexOf('function renderBorrowLoan()'), open.indexOf('function renderBorrowLoan()') + open.slice(open.indexOf('function renderBorrowLoan()')).indexOf('<TokenSelect'));
	assert.match(loan, /swap__amount/);
	assert.doesNotMatch(loan, /swap__max/);
	assert.equal((open.match(/className="swap__max"/g) || []).length, 1);
	assert.doesNotMatch(open, /formatLoanMax/);
});

test('mint page uses the live market average without inventing queue depth', () => {
  const open = read('components/open-position-form.tsx');

  assert.match(open, /redemptionRisk/);
  assert.match(open, /redemption risk/);
  assert.match(open, /marketAverageRate/);
  assert.doesNotMatch(open, /Redeemable before you|queueAhead|RATE_BOOK_TOTAL/);
});

test('mint flow signs SPY permit and sends native compensation in one zapper transaction', () => {
  const open = read('components/open-position-form.tsx');

  assert.match(open, /functionName: 'openTroveWithRawETHPermit'/);
  assert.match(open, /value: LIQUIDATOR_COMPENSATION_WETH/);
  assert.match(open, /CONTRACTS\.gasCompZapper/);
  assert.match(open, /walletClient.signTypedData\(typedPermit\)/);
  assert.doesNotMatch(open, /functionName: '(approve|deposit|openTrove)'/);
  assert.match(open, /one transaction with 0\.001 ETH/);
  assert.doesNotMatch(open, /0\.001 SPY gas-compensation deposit/);
});

test('mint failures show an explanation and report the error to PostHog', () => {
  const open = read('components/open-position-form.tsx');

  assert.match(open, /captureEvent\('position_open_failed'/);
  assert.match(open, /error\.explanation/);
  assert.match(open, /Technical details/);
  assert.match(open, /<code>\{error\.technicalDetails\}<\/code>/);
  assert.match(open, /txHash && \(pending \|\| error\)/);
  assert.match(open, /failure_stage: description\.stage/);
});