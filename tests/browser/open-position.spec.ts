import { test, expect, type Browser, type Page, type TestInfo } from '@playwright/test';
import fc from 'fast-check';
import { decodeFunctionData } from 'viem';
import { CONTRACTS, gasCompZapperAbi } from '../../lib/borrow-contract';
import { USDG_ZAPPER } from '../../lib/usdg-borrow';
import { usdgZapperAbi } from '../../lib/usdg-opening';

type Token = 'FUSD' | 'USDG';
const WAD = 10n ** 18n;
const tokenArb = fc.constantFrom<Token>('FUSD', 'USDG');
const bad = fc.oneof(
	fc.constantFrom('', ' ', '.', '-', '-1', '+1000', '1e3', '0x400', 'NaN', 'Infinity', '1..0', '1_000', '\u00a0', '\u200b1200', '💸', '１２３', '1000 USDG', '9'.repeat(320)),
	fc.string({ maxLength: 48 }).map(s => `x${s}`),
);
const submit = (page: Page) => page.getByRole('button', { name: /^(Mint FUSD|Borrow USDG) →$/ });
const debt = (page: Page) => page.getByRole('textbox', { name: /^(FUSD|USDG) to borrow$/ });
const collateral = (page: Page) => page.getByRole('textbox', { name: 'SPY collateral' });

async function select(page: Page, token: Token) {
	if (await page.getByRole('textbox', { name: `${token} to borrow` }).count() === 0) {
		await page.getByRole('button', { name: /^Loan token/ }).click();
	}
}
async function settled(page: Page) {
	await expect.poll(() => page.evaluate(() => window.openingFixture.pending + window.openingFixture.queries)).toBe(0);
	// Let React Query's batched notifications and React commit finish, not a
	// guessed network sleep. Timed auto-loan behavior is advanced explicitly.
	await page.evaluate(() => new Promise<void>(resolve => requestAnimationFrame(() => requestAnimationFrame(() => resolve()))));
}
async function healthy(page: Page) {
	await expect(collateral(page)).toBeVisible();
	await expect(page.locator('#root')).not.toContainText(/NaN|Infinity|∞/);
	// Inputs are not textContent: raw garbage may remain editable, not displayed
	// as calculated output. Unexpected boundary calls are never silently defaulted.
	expect(await page.evaluate(() => window.openingFixture.unexpected)).toEqual([]);
}

let caseNumber = 0;
async function isolated(browser: Browser, info: TestInfo, run: (page: Page) => Promise<void>) {
	const context = await browser.newContext({ serviceWorkers: 'block' });
	const errors: string[] = [];
	const network: string[] = [];
	await context.route('**/*', route => {
		const url = new URL(route.request().url());
		if (url.origin === 'http://127.0.0.1:4179') return route.continue();
		network.push(url.href);
		return route.abort();
	});
	await context.tracing.start({ screenshots: true, snapshots: true, sources: true });
	const page = await context.newPage();
	page.on('pageerror', error => errors.push(error.message));
	const number = ++caseNumber;
	try {
		await page.goto('http://127.0.0.1:4179');
		await expect(collateral(page)).toBeVisible();
		await run(page);
		await healthy(page);
		expect(errors, 'uncaught browser errors').toEqual([]);
		expect(network, 'external network must not be used').toEqual([]);
		await context.tracing.stop();
	} catch (error) {
		const path = info.outputPath(`counterexample-${number}.zip`);
		await context.tracing.stop({ path });
		await info.attach(`counterexample-${number}`, { path, contentType: 'application/zip' });
		await info.attach(`fixture-${number}`, { body: JSON.stringify(await page.evaluate(() => ({
			...window.openingFixture, held: window.openingFixture.held.map(h => h.amount),
		})).catch(() => null), null, 2), contentType: 'application/json' });
		throw error;
	} finally { await context.close(); }
}
async function property<T>(browser: Browser, info: TestInfo, arbitrary: fc.Arbitrary<T>, run: (page: Page, value: T) => Promise<void>) {
	const runs = Number(process.env.FC_RUNS ?? 12);
	if (!Number.isSafeInteger(runs) || runs < 1) throw new Error('FC_RUNS must be a positive integer');
	const seed = Number(process.env.FC_SEED ?? 20261221);
	if (!Number.isSafeInteger(seed)) throw new Error('FC_SEED must be an integer');
	const result = await fc.check(fc.asyncProperty(arbitrary, value => isolated(browser, info, page => run(page, value))), {
		numRuns: runs,
		seed,
		...(process.env.FC_PATH ? { path: process.env.FC_PATH } : {}),
		verbose: 1,
	});
	if (result.failed) {
		const replay = { seed: result.seed, path: result.counterexamplePath, counterexample: result.counterexample,
			numRuns: result.numRuns, numShrinks: result.numShrinks, error: String(result.errorInstance) };
		await info.attach('fast-check-minimized.json', { body: JSON.stringify(replay, null, 2), contentType: 'application/json' });
		throw new Error(`Property failed. Replay with FC_SEED=${result.seed} FC_PATH='${result.counterexamplePath}' and --grep '${info.title}'\n${JSON.stringify(replay, null, 2)}`);
	}
}

async function fillValid(page: Page, token: Token = 'FUSD', amount = '1200', spy = '10') {
	await select(page, token);
	// Set debt first so the collateral auto-suggestion cannot race an assertion.
	await debt(page).fill(amount);
	await collateral(page).fill(spy);
	await settled(page);
}
async function blocked(page: Page) {
	await settled(page);
	await expect(submit(page)).toBeDisabled();
	// Actual pointer dispatch on the disabled button: no forced handler call.
	await submit(page).dispatchEvent('click');
	expect(await page.evaluate(() => window.openingFixture.walletCalls)).toEqual([]);
	expect(await page.evaluate(() => window.openingFixture.simulations)).toEqual([]);
}
// Independent exact decimal oracle; deliberately does not call production parsers.
function units(value: string, decimals: number) {
	const [whole, fraction = ''] = value.split('.');
	return BigInt(whole + fraction.padEnd(decimals, '0'));
}
async function reachesSend(page: Page, token: Token, amount: string, spy = '10') {
	await expect(submit(page)).toBeEnabled();
	await submit(page).click();
	await expect.poll(() => page.evaluate(() => window.openingFixture.walletCalls.filter(c => c.method === 'eth_sendTransaction').length)).toBe(1);
	const calls = await page.evaluate(() => window.openingFixture.walletCalls);
	const permit = JSON.parse((calls.find(c => c.method === 'eth_signTypedData_v4')!.params as string[])[1]);
	expect(BigInt(permit.message.value)).toBe(units(spy, 18));
	const tx = (calls.find(c => c.method === 'eth_sendTransaction')!.params as { data: `0x${string}`; value: string; to: string }[])[0];
	expect(tx.to.toLowerCase()).toBe((token === 'USDG' ? USDG_ZAPPER : CONTRACTS.gasCompZapper).toLowerCase());
	const decoded = decodeFunctionData({ abi: token === 'USDG' ? usdgZapperAbi : gasCompZapperAbi, data: tx.data });
	expect(decoded.functionName).toBe(token === 'USDG' ? 'openTroveWithRawETHPermitSwap' : 'openTroveWithRawETHPermit');
	const args = decoded.args as unknown as [{ value: bigint }, { collAmount: bigint; boldAmount: bigint; usdgAmount?: bigint }];
	expect(args[0].value).toBe(units(spy, 18));
	expect(args[1].collAmount).toBe(units(spy, 18));
	const answer = await page.evaluate(() => window.openingFixture.usdgAnswer);
	const principal = token === 'USDG' ? units(amount, 18) * BigInt(answer) / 100_000_000n : units(amount, 18);
	expect(args[1].boldAmount).toBe(principal);
	if (token === 'USDG') expect(args[1].usdgAmount).toBe(units(amount, 6));
	expect(BigInt(tx.value)).toBe(1_000_000_000_000_000n);
	await expect(submit(page)).toBeEnabled();
}

test('regression: excess FUSD precision never silently rounds into a transaction', async ({ browser }, info) => {
	await isolated(browser, info, async page => {
		await fillValid(page, 'FUSD', '1200.0000000000000000001');
		await blocked(page);
	});
});

test('malformed amounts fail closed and recover after garbage', async ({ browser }, info) => {
	await property(browser, info, fc.tuple(tokenArb, fc.boolean(), bad), async (page, [token, isCollateral, value]) => {
		await fillValid(page, token);
		await (isCollateral ? collateral(page) : debt(page)).fill(value);
		// Clearing debt intentionally re-enables following collateral only upon
		// the next collateral edit; no such edit is made before this assertion.
		await blocked(page);
		await healthy(page);
		await fillValid(page, token);
		await reachesSend(page, token, '1200');
	});
});

test('valid boundary amounts retain exact token units at the wallet boundary', async ({ browser }, info) => {
	await property(browser, info, fc.tuple(tokenArb, fc.integer({ min: 1000, max: 4000 }), fc.integer({ min: 0, max: 999999 }), fc.integer({ min: 0, max: 999999 })),
		async (page, [token, whole, fraction, spyFraction]) => {
			const amount = `${whole}.${String(fraction).padStart(6, '0')}${token === 'FUSD' ? '000000000001' : ''}`;
			const spy = `10.${String(spyFraction).padStart(18, '0')}`;
			await fillValid(page, token, amount, spy);
			await reachesSend(page, token, amount, spy);
		});
});

test('nearly valid numbers respect precision, minimum debt, balance and capacity', async ({ browser }, info) => {
	await property(browser, info, fc.tuple(tokenArb, fc.constantFrom('precision', 'tiny', 'minimum', 'capacity', 'balance'), fc.integer({ min: 1, max: 9 })),
		async (page, [token, kind, digit]) => {
			const amounts = {
				precision: '1200.' + '0'.repeat(token === 'USDG' ? 6 : 18) + digit,
				tiny: token === 'USDG' ? '0.000001' : '0.000000000000000001',
				minimum: `990.${digit}`,
				capacity: String(5000 + digit),
				balance: '1200',
			};
			const spy = kind === 'balance' ? `100.00000000000000000${digit}` : '10';
			await fillValid(page, token, amounts[kind], spy);
			await blocked(page);
		});
});

test('out-of-order quotes cannot authorize the newer input', async ({ browser }, info) => {
	await property(browser, info, fc.tuple(tokenArb, fc.integer({ min: 1100, max: 1199 }), fc.boolean()), async (page, [token, first, oldFirst]) => {
		// Warm a different query key: a still-fresh cached quote may legitimately
		// authorize its own input during a background refetch.
		await fillValid(page, token, '1500');
		const old = (BigInt(first) * WAD).toString();
		const next = (BigInt(first + 100) * WAD).toString();
		await page.evaluate(amounts => { window.openingFixture.holdAmounts = amounts; }, [old, next]);
		await debt(page).fill(String(first));
		await expect.poll(() => page.evaluate(() => window.openingFixture.held.length)).toBe(1);
		await debt(page).fill(String(first + 100));
		await expect.poll(() => page.evaluate(() => window.openingFixture.held.length)).toBe(2);
		await expect(submit(page)).toBeDisabled();
		if (oldFirst) {
			await page.evaluate(amount => window.openingFixture.release(amount), old);
			await expect.poll(() => page.evaluate(amount => window.openingFixture.completedFees.includes(amount), old)).toBe(true);
			await page.evaluate(() => new Promise<void>(resolve => requestAnimationFrame(() => requestAnimationFrame(() => resolve()))));
			await expect(submit(page)).toBeDisabled();
		}
		await page.evaluate(amount => window.openingFixture.release(amount), next);
		await expect(submit(page)).toBeEnabled();
		const preview = await page.locator('.swap__meta--compact').allTextContents();
		if (!oldFirst) await page.evaluate(amount => window.openingFixture.release(amount), old);
		await settled(page);
		await expect(debt(page)).toHaveValue(String(first + 100));
		const completed = await page.evaluate(() => window.openingFixture.completedFees);
		expect(completed.lastIndexOf(old) < completed.lastIndexOf(next)).toBe(oldFirst);
		expect(await page.locator('.swap__meta--compact').allTextContents()).toEqual(preview);
		await reachesSend(page, token, String(first + 100));
	});
});

test('manual loan edits survive generated actions and delayed Max responses', async ({ browser }, info) => {
	await property(browser, info, fc.tuple(tokenArb, fc.array(fc.constantFrom('loan', 'collateral', 'token', 'clear'), { minLength: 1, maxLength: 5 })), async (page, [initial, actions]) => {
		await fillValid(page, initial);
		await page.evaluate(() => { window.openingFixture.holdAll = true; });
		await page.getByRole('button', { name: 'Use maximum SPY collateral' }).click();
		await expect(collateral(page)).toHaveValue('100');
		await expect.poll(() => page.evaluate(() => window.openingFixture.held.length)).toBeGreaterThan(0);
		let token = initial;
		for (const action of actions) {
			switch (action) {
				case 'loan': await debt(page).fill('1300'); break;
				case 'collateral': await collateral(page).fill('11'); break;
				case 'clear': await debt(page).fill(''); break;
				case 'token':
					token = token === 'FUSD' ? 'USDG' : 'FUSD';
					await select(page, token);
					break;
			}
		}
		// Final manual edit invalidates every pending Max and auto-follow request.
		await debt(page).fill('1400');
		const expected = '1400';
		await page.evaluate(() => window.openingFixture.release());
		await settled(page);
		await page.waitForTimeout(350); // production 300ms auto-follow timer
		await settled(page);
		await expect(debt(page)).toHaveValue(expected);
		await reachesSend(page, token, expected, await collateral(page).inputValue());
	});
});

test('USDG amounts retain their non-parity oracle conversion', async ({ browser }, info) => {
	await property(browser, info, fc.tuple(fc.integer({ min: 99_000_001, max: 101_000_003 }), fc.integer({ min: 1, max: 999999 })), async (page, [answer, fraction]) => {
		await page.evaluate(value => { window.openingFixture.usdgAnswer = String(value); }, answer);
		const amount = `1200.${String(fraction).padStart(6, '0')}`;
		await fillValid(page, 'USDG', amount);
		await reachesSend(page, 'USDG', amount);
	});
});

for (const token of ['FUSD', 'USDG'] as const) {
	test(`${token}: huge numeric strings fail closed in both fields`, async ({ browser }, info) => {
		await isolated(browser, info, async page => {
			await fillValid(page, token);
			await debt(page).fill('9'.repeat(320));
			await blocked(page);
			await healthy(page);
			await fillValid(page, token);
			await collateral(page).fill('9'.repeat(320));
			await blocked(page);
			await healthy(page);
			await fillValid(page, token);
			await reachesSend(page, token, '1200');
		});
	});

	test(`${token}: switching token alone cancels pending Max`, async ({ browser }, info) => {
		await isolated(browser, info, async page => {
			await fillValid(page, token);
			await page.evaluate(() => { window.openingFixture.holdAll = true; });
			await page.getByRole('button', { name: 'Use maximum SPY collateral' }).click();
			await expect.poll(() => page.evaluate(() => window.openingFixture.held.length)).toBeGreaterThan(0);
			await select(page, token === 'FUSD' ? 'USDG' : 'FUSD');
			await page.evaluate(() => window.openingFixture.release());
			await settled(page);
			await expect(collateral(page)).toHaveValue('100');
			await expect(debt(page)).toHaveValue('');
			await blocked(page);
		});
	});
}

