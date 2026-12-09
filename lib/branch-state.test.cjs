const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const ts = require('typescript');
const viem = require('viem');
const { QueryClient } = require('@tanstack/react-query');

// Run the actual shared client, query options and readers; only HTTP is mocked.
function fixture() {
	const requests = [];
	const members = [];
	const W = 10n ** 18n;
	const values = { MCR: W, CCR: W, getEntireBranchColl: W, getEntireBranchDebt: W,
		activePool: '0x0000000000000000000000000000000000000001', hasBeenShutDown: false,
		aggRecordedDebt: W, calcPendingAggInterest: 0n, aggWeightedDebtSum: W };
	const abi = viem.parseAbi(Object.keys(values).map(name => `function ${name}() view returns (${name === 'activePool' ? 'address' : name === 'hasBeenShutDown' ? 'bool' : 'uint256'})`).concat('function fetchPrice() returns (uint256, bool)'));
	let oracleFailure = false;
	const respond = data => {
		const { functionName } = viem.decodeFunctionData({ abi, data });
		members.push(functionName);
		return viem.encodeFunctionResult({ abi, functionName, result: functionName === 'fetchPrice' ? [W, oracleFailure] : values[functionName] });
	};
	const transport = viem.custom({ request: async request => {
		requests.push(request);
		if (request.method === 'eth_getBlockByNumber') return { number: '0x2a', hash: `0x${'ab'.repeat(32)}`, timestamp: '0x1' };
		assert.equal(request.method, 'eth_call');
		const { data } = request.params[0];
		assert.equal(request.params[1], '0x2a');
		if (data.startsWith(viem.toFunctionSelector('aggregate3((address,bool,bytes)[])'))) {
			const { args: [calls] } = viem.decodeFunctionData({ abi: viem.multicall3Abi, data });
			return viem.encodeFunctionResult({ abi: viem.multicall3Abi, functionName: 'aggregate3', result: calls.map(call => ({ success: true, returnData: respond(call.callData) })) });
		}
		return respond(data);
	} }, { retryCount: 0 });
	const modules = new Map();
	function load(name) {
		const filename = path.resolve(__dirname, name);
		if (modules.has(filename)) return modules.get(filename).exports;
		const module = { exports: {} };
		modules.set(filename, module);
		const code = ts.transpileModule(fs.readFileSync(filename, 'utf8'), { compilerOptions: { target: ts.ScriptTarget.ES2022, module: ts.ModuleKind.CommonJS } }).outputText;
		new Function('require', 'module', 'exports', code)(id => {
			if (id === 'viem') return { ...viem, http: () => transport };
			return id.startsWith('./') ? load(`${id}.ts`) : require(id);
		}, module, module.exports);
		return module.exports;
	}
	return { requests, members, values, failOracle: () => { oracleFailure = true; },
		options: load('use-branch-state.ts').branchStateOptions,
		client: load('robinhood-client.ts').robinhoodPublicClient,
		readers: load('opening-capacity.ts') };
}

test('four shared startup consumers issue 4 RPC operations; engagement adds only fee aggregate and canonical check', async () => {
	const f = fixture();
	const cache = new QueryClient();
	try {
		const snapshots = await Promise.all(Array.from({ length: 4 }, () => cache.fetchQuery(f.options)));
		assert.ok(snapshots.every(value => value === snapshots[0]));
		assert.equal(f.requests.length, 4);
		assert.equal(f.requests.filter(r => r.method === 'eth_getBlockByNumber').length, 2);
		assert.equal(f.members.filter(name => name === 'fetchPrice').length, 1);
		assert.equal(f.members.filter(name => name === 'CCR').length, 1);
		assert.equal(f.members.includes('aggRecordedDebt'), false);
		const state = await f.readers.readOpeningState(f.client, snapshots[0]);
		assert.equal(f.requests.length, 6);
		assert.equal(state.blockHash, snapshots[0].blockHash);
		assert.equal(state.readAt, snapshots[0].readAt);
		assert.equal(f.members.filter(name => name === 'fetchPrice').length, 1);
		await f.readers.readOpeningState(f.client);
		assert.equal(f.members.filter(name => name === 'fetchPrice').length, 2);
	} finally { cache.clear(); }
});

test('shared snapshot fails closed on shutdown and oracle failure; last-good cache is not authorization', async () => {
	const f = fixture();
	const cache = new QueryClient();
	try {
		const good = await cache.fetchQuery(f.options);
		f.failOracle();
		await assert.rejects(cache.fetchQuery({ ...f.options, staleTime: 0 }), /oracle reported/);
		const query = cache.getQueryState(f.options.queryKey);
		assert.equal(query.data, good);
		assert.throws(() => f.readers.requireOpeningQuote({ data: query.data, isError: query.status === 'error' }), /unavailable/);
		f.values.hasBeenShutDown = true;
		await assert.rejects(f.readers.readBranchState(f.client), /shut down/);
	} finally { cache.clear(); }
});
