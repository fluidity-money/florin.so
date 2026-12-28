import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import test from 'node:test';
import ts from 'typescript';

const read = (path) => readFileSync(new URL(`../${path}`, import.meta.url), 'utf8');
const compile = (source) => ts.transpileModule(source, {
	compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2022 },
}).outputText;
const errorExports = {};
new Function('require', 'exports', compile(read('lib/transaction-error.ts')))(
	createRequire(new URL('../lib/transaction-error.ts', import.meta.url)), errorExports,
);

// Like multiply-page's callback tests, execute production source with controlled
// dependencies. AST extraction preserves the entire async submit handler, including
// its nested approval/refresh helpers; no transaction logic is copied into tests.
const source = ts.createSourceFile('multiply-form.tsx', read('components/multiply-form.tsx'), ts.ScriptTarget.Latest, true, ts.ScriptKind.TSX);
const component = source.statements.find((node) => ts.isFunctionDeclaration(node) && node.name?.text === 'MultiplyForm');
const handler = component.body.statements.find((node) => ts.isFunctionDeclaration(node) && node.name?.text === 'openMultiplyPosition');
assert.ok(handler, 'production submit handler exists');
const handlerCode = compile(handler.getText(source));

async function submit(failure) {
	const events = [];
	const writes = [];
	const waits = [];
	const stages = [];
	const hashes = [];
	const openingGas = [];
	let walletReads = 0;
	let quotes = 0;
	const approvalHash = '0xapproval';
	const openingHash = '0xopening';
	const dependencies = {
		wallet: { connected: true, provider: {}, kind: 'injected' },
		account: '0xowner', zapperAddress: '0xzapper', exchangeAddress: '0xexchange',
		zapperConfigured: true, active: true, invalidData: false, pending: false,
		unsafe: false, belowMinimumDebt: false, insufficientSpy: false, insufficientEth: false,
		captureEvent: (name, properties) => events.push({ name, properties }),
		ROBINHOOD_TESTNET_CHAIN_ID: 46630,
		setError: () => {}, setTxHash: (hash) => hashes.push(hash), setOpenedPosition: () => {},
		setStage: (stage) => stages.push(stage),
		ensureRobinhoodTestnet: async () => {},
		readWalletState: async () => ({ balance: 10n, allowance: walletReads++ === 0 ? 0n : 10n, nativeBalance: 10n }),
		quoteMultiply: async () => {
			if (++quotes === 2 && failure === 'prepare') throw new Error('Quote unavailable');
			return { boldAmount: 1000n };
		},
		publicClient: {
			readContract: async () => 0n,
			simulateContract: async (request) => ({ request, result: 1000n }),
			// The open is sent with a 30% gas margin over this estimate.
			estimateContractGas: async (request) => {
				assert.equal(request.functionName, 'openLeveragedTroveWithSPY');
				return 880_000n;
			},
			waitForTransactionReceipt: async ({ hash }) => {
				waits.push(hash);
				assert.equal(stages.at(-1), 'confirming', 'UI confirms both kinds of transaction');
				assert.equal(hashes.at(-1), hash, 'pending transaction link retains the submitted hash');
				if (hash === approvalHash) {
					if (failure === 'approval-timeout') throw new Error('Receipt timed out');
					return { status: failure === 'approval-reverted' ? 'reverted' : 'success' };
				}
				if (failure === 'opening-timeout') throw new Error('Receipt timed out');
				return { status: 'reverted' };
			},
		},
		BORROW_CONTRACTS: {}, amounts: { flashLoanAmount: 10n, totalCollateral: 20n },
		sortedTrovesAbi: [], erc20Abi: [], priceFeedAbi: [], hintHelpersAbi: [], leverageZapperAbi: [],
		MIN_DEBT: 1000n, depositWei: 10n, rateWei: 1n, LIQUIDATOR_COMPENSATION_WETH: 1n,
		getFormOpeningHints: async () => ({ upperHint: 0n, lowerHint: 0n }),
		createWalletClient: () => ({
			writeContract: async ({ functionName, gas }) => {
				writes.push(functionName);
				if (functionName === 'approve') return approvalHash;
				openingGas.push(gas);
				if (failure === 'opening-rejected') throw Object.assign(new Error('User rejected the request'), { code: 4001 });
				return openingHash;
			},
		}),
		robinhoodTestnet: {}, custom: (provider) => provider,
		validatedOraclePrice: (price) => price, maxUpfrontFee: (fee) => fee,
		isMultiplyCollateralSafe: () => true, randomOwnerIndex: () => 1n, zeroAddress: '0xzero',
		describeTransactionError: errorExports.describeTransactionError,
		errorMessage: (error) => error.message,
	};
	const run = new Function(...Object.keys(dependencies), `${handlerCode}\nreturn openMultiplyPosition();`);
	await run(...Object.values(dependencies));
	assert.deepEqual(events.map(({ name }) => name), ['multiply_open_requested', 'multiply_open_failed']);
	assert.equal(stages.at(-1), 'idle');
	return { telemetry: events[1].properties, writes, waits, openingGas, approvalHash, openingHash };
}

for (const failure of ['approval-reverted', 'approval-timeout']) {
	test(`${failure}: approving telemetry while UI confirms, no opening submitted`, async () => {
		const result = await submit(failure);
		assert.equal(result.telemetry.failure_stage, 'approving');
		assert.equal(result.telemetry.had_transaction, false);
		if (failure === 'approval-reverted') assert.equal(result.telemetry.error_title, 'SPY approval reverted.');
		assert.deepEqual(result.writes, ['approve']);
		assert.deepEqual(result.waits, [result.approvalHash]);
	});
}

for (const [failure, stage] of [['prepare', 'preparing'], ['opening-rejected', 'opening']]) {
	test(`successful approval then ${failure}: approval does not count as an opening transaction`, async () => {
		const result = await submit(failure);
		assert.equal(result.telemetry.failure_stage, stage);
		assert.equal(result.telemetry.had_transaction, false);
		assert.deepEqual(result.waits, [result.approvalHash]);
		assert.deepEqual(result.writes, failure === 'prepare' ? ['approve'] : ['approve', 'openLeveragedTroveWithSPY']);
		if (failure === 'opening-rejected') assert.equal(result.telemetry.error_code, '4001');
	});
}

for (const failure of ['opening-reverted', 'opening-timeout']) {
	test(`${failure}: submitted opening counts as a transaction`, async () => {
		const result = await submit(failure);
		assert.equal(result.telemetry.failure_stage, 'confirming');
		assert.equal(result.telemetry.had_transaction, true);
		assert.deepEqual(result.writes, ['approve', 'openLeveragedTroveWithSPY']);
		assert.deepEqual(result.waits, [result.approvalHash, result.openingHash]);
		assert.deepEqual(result.openingGas, [1_144_000n]);
	});
}
