const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const ts = require('typescript');
const path = require('node:path');
const source = name => fs.readFileSync(path.join(__dirname, name), 'utf8');
function compile(text, bindings = {}) {
	const js = ts.transpileModule(text, { compilerOptions: { target: ts.ScriptTarget.ES2022, module: ts.ModuleKind.CommonJS } }).outputText;
	const exports = {};
	new Function('exports', ...Object.keys(bindings), js)(exports, ...Object.values(bindings));
	return exports;
}
const { safeErrorDetails } = compile(source('error-telemetry.ts'));

test('safe nested scalar metadata, redaction, bounded depth and cycles', () => {
	const cause = { name: 'RpcError', code: -32000, reason: 'denied', shortMessage: 'Failed https://user:password@rpc.test/key?token=secret 0xabcdef signature: secret', request: { secret: true } };
	const error = Object.assign(new Error('Wallet failed\nRequest: private'), { cause, code: 4001 });
	cause.cause = error;
	const result = safeErrorDetails(error);
	assert.equal(result.error_code, 4001);
	assert.equal(result.error_shortMessage, 'Wallet failed');
	assert.equal(result.error_cause_1_name, 'RpcError');
	assert.equal(result.error_cause_1_reason, 'denied');
	assert.doesNotMatch(JSON.stringify(result), /secret|password|rpc\.test|abcdef|Request|stack|request/);
	assert.ok(Object.values(safeErrorDetails({ name: 'a '.repeat(400), cause: { cause: { cause: { cause: { name: 'too deep' } } } } })).every(value => value.length <= 180));
	assert.doesNotMatch(JSON.stringify(safeErrorDetails(error, false)), /shortMessage|reason|Wallet failed/);
	assert.deepEqual(safeErrorDetails(new Proxy({}, { get() { throw Error('bad getter'); } })), {});
});

test('redacts credentials, calldata, opaque signatures and all URL schemes before truncation', () => {
	for (const message of ['token=private', 'Bearer private', 'password: private', 'calldata: private', 'signature="private"', 'wss://private', 'user:private@host', '0x1234', 'A'.repeat(100)]) {
		assert.doesNotMatch(JSON.stringify(safeErrorDetails({ message })), /private|1234|A{40}/);
	}
});

// Parse TSX so function boundaries do not depend on indentation or adjacent JSX.
function functionSource(text, name) {
	const file = ts.createSourceFile('component.tsx', text, ts.ScriptTarget.Latest, true, ts.ScriptKind.TSX);
	const matches = [];
	function visit(node) {
		if (ts.isFunctionDeclaration(node) && node.name?.text === name) matches.push(node);
		ts.forEachChild(node, visit);
	}
	visit(file);
	assert.equal(matches.length, 1, `Expected exactly one function declaration named ${name}`);
	assert.ok(matches[0].body, `Expected a body for ${name}`);
	return matches[0].getText(file);
}

test('function extraction ignores indentation and adjacent JSX, and rejects ambiguous or missing declarations', async () => {
	for (const indent of ['  ', '\t']) {
		const text = `function Component() {
${indent}async function transact() { return { value: 'actual body' }; }
${indent}const renamedLabel = 'label';
${indent}return <div>{renamedLabel}</div>;
}`;
		const extracted = functionSource(text, 'transact');
		assert.equal(extracted, "async function transact() { return { value: 'actual body' }; }");
		const { transact } = compile(`${extracted}\nexports.transact = transact;`);
		assert.deepEqual(await transact(), { value: 'actual body' });
	}
	assert.throws(() => functionSource('function other() {}', 'transact'), /exactly one function declaration/);
	assert.throws(() => functionSource('function transact() {} function transact() {}', 'transact'), /exactly one function declaration/);
});

const pool = source('../components/stability-pool.tsx');
const receiptSource = functionSource(pool, 'waitForReceipt');
function receiptHarness(wait) {
	const context = { failure_stage: 'wallet_submission' };
	const { waitForReceipt } = compile(`${receiptSource}\nexports.waitForReceipt = waitForReceipt;`, {
		robinhoodPublicClient: { waitForTransactionReceipt: wait }, setTxHash() {}, setStage() {},
	});
	return { context, run: () => waitForReceipt('0xoriginal', context) };
}
test('timeout keeps invocation hash and unknown receipt, never inferred reverted', async () => {
	const h = receiptHarness(async () => { throw Error('timeout'); });
	await assert.rejects(h.run(), /timeout/);
	assert.deepEqual(h.context, { failure_stage: 'receipt_waiting', tx_hash: '0xoriginal' });
});
test('actual reverted and successful receipts are recorded before validation/post processing', async () => {
	for (const status of ['reverted', 'success']) {
		const h = receiptHarness(async () => ({ status }));
		if (status === 'reverted') await assert.rejects(h.run(), /reverted/);
		else await h.run();
		assert.equal(h.context.receipt_status, status);
		assert.equal(h.context.failure_stage, status === 'success' ? 'post_confirm_processing' : 'receipt_waiting');
	}
});
test('replacement records mined status and reason including cancellation; each invocation is independent', async () => {
	for (const reason of ['repriced', 'cancelled', 'replaced']) {
		const h = receiptHarness(async ({ onReplaced }) => {
			onReplaced({ reason, transaction: { hash: '0xnew' }, transactionReceipt: { status: 'success' } });
			return { status: 'success' };
		});
		if (reason === 'repriced') await h.run();
		else await assert.rejects(h.run(), /cancelled or replaced/);
		assert.equal(h.context.tx_hash, '0xnew');
		assert.equal(h.context.replacement_hash, '0xnew');
		assert.equal(h.context.replacement_reason, reason);
		assert.equal(h.context.receipt_status, 'success');
	}
});
test('all action paths wire local context and precise stages without altering disconnected path', () => {
	assert.match(pool, /const context: TransactionFailureContext = \{ failure_stage: 'switching' \}/);
	assert.equal((pool.match(/writeContract\(simulation.request\), context\)/g) || []).length, 5);
	assert.equal((pool.match(/context.failure_stage = 'wallet_submission'/g) || []).length, 5);
	assert.equal((pool.match(/context.failure_stage = 'validation'/g) || []).length, 2);
	assert.match(pool, /failure_stage = 'fresh_reads';\s*if \(action === 'deposit'\)/);
	assert.equal((pool.match(/context.failure_stage = 'simulation'/g) || []).length, 4);
	assert.match(pool, /captureEvent\('stability_pool_action_failed', \{\s*\.\.\.context,\s*\.\.\.safeErrorDetails\(cause\),\s*action,\s*chain_id: ROBINHOOD_TESTNET_CHAIN_ID,\s*wallet_kind: wallet.kind,\s*coverage_risk: coverageRisk/);
	assert.ok(pool.indexOf('await wallet.connect()') < pool.indexOf('const context:'));
});

test('actual transaction catch reports the failing phase and retains successful receipt on refresh failure', async () => {
	const transactSource = functionSource(pool, 'transact');
	for (const stage of ['switching', 'fresh_reads', 'validation', 'simulation', 'wallet_submission', 'receipt_waiting', 'post_confirm_processing']) {
		const events = [];
		const fail = phase => { if (phase === stage) throw Error('test failure'); };
		const { transact } = compile(`${receiptSource}\n${transactSource}\nexports.transact = transact;`, {
			wallet: { connected: true, provider: {}, kind: 'test' }, account: '0xaccount', pending: false,
			captureEvent: (name, properties) => events.push({ name, properties }),
			ROBINHOOD_TESTNET_CHAIN_ID: 1, coverageRisk: 'ok',
			setError() {}, setSuccess() {}, setTxHash() {}, setStage() {}, setAmountStr() {},
			ensureRobinhoodTestnet: async () => fail('switching'),
			createWalletClient: () => ({ writeContract: async () => { fail('wallet_submission'); return '0xsubmitted'; } }),
			robinhoodTestnet: {}, custom: () => ({}),
			robinhoodPublicClient: {
				readContract: async () => { fail('fresh_reads'); return 10n; },
				simulateContract: async () => { fail('simulation'); return { request: {} }; },
				waitForTransactionReceipt: async () => { fail('receipt_waiting'); return { status: 'success' }; },
			},
			CONTRACTS: {}, erc20Abi: [], stabilityPoolAbi: [], amount: 1n,
			validateStabilityPoolAmount: () => { fail('validation'); return null; },
			prepareMarketAction: () => () => {}, formatUnits: () => '1', money: () => '1',
			position: { refetch: async () => fail('post_confirm_processing') },
			errorMessage: error => error.message, safeErrorDetails,
		});
		await transact('deposit');
		const failure = events.find(event => event.name === 'stability_pool_action_failed').properties;
		assert.equal(failure.failure_stage, stage);
		assert.equal(failure.tx_hash, ['receipt_waiting', 'post_confirm_processing'].includes(stage) ? '0xsubmitted' : undefined);
		assert.equal(failure.receipt_status, stage === 'post_confirm_processing' ? 'success' : undefined);
	}
});

test('position load classifies each failure, preserves HTTP status and ignores abort without owner/response leakage', async () => {
	const hook = source('use-open-positions.ts');
	const loadSource = hook.slice(hook.indexOf('    async function load()'), hook.indexOf('    void load();'));
	for (const stage of ['fetch', 'http', 'json', 'graphql', 'invalid-data', 'abort', 'success']) {
		const events = [];
		const controller = new AbortController();
		if (stage === 'abort') controller.abort();
		const { load } = compile(`${loadSource}\nexports.load = load;`, {
			controller, wallet: 'private-owner', FLORIN_GRAPH_URL: 'https://private', OPEN_POSITIONS_QUERY: 'query',
			fetch: async () => {
				if (['fetch', 'abort'].includes(stage)) throw Error('private-owner');
				return { ok: stage !== 'http', status: stage === 'http' ? 503 : 200, json: async () => {
					if (stage === 'json') throw SyntaxError('private response');
					return stage === 'graphql' ? { errors: [{ message: 'private-owner' }] } : { data: {} };
				} };
			},
			parseOpenPositions: () => stage === 'invalid-data' ? null : [],
			pendingPositions: { reconcile() {} }, setRequest() {}, console: { error() {} },
			captureEvent: (name, properties) => events.push({ name, properties }), safeErrorDetails,
		});
		await load();
		if (['abort', 'success'].includes(stage)) { assert.deepEqual(events, []); continue; }
		assert.equal(events.length, 1);
		assert.equal(events[0].name, 'position_load_failed');
		assert.equal(events[0].properties.failure_stage, stage);
		assert.equal(events[0].properties.operation, 'OpenPositions');
		assert.equal(events[0].properties.http_status, stage === 'fetch' ? undefined : stage === 'http' ? 503 : 200);
		assert.doesNotMatch(JSON.stringify(events), /private|owner|response/);
	}
});
