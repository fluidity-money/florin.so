import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';
import { createRequire } from 'node:module';
import test from 'node:test';
import ts from 'typescript';
import * as viem from 'viem';
import { robinhoodTestnet } from '@reown/appkit/networks';

const read = path => readFileSync(new URL(`../${path}`, import.meta.url), 'utf8');
const address = '0x0000000000000000000000000000000000000001';
const account = '0x0000000000000000000000000000000000000002';
const abi = viem.parseAbi(['function value(uint256 id) view returns (uint256)', 'function fetchPrice() returns (uint256, bool)', 'function act() payable returns (uint256)']);
const router = robinhoodTestnet.contracts.multicall3.address;

// Execute the actual shared-client module, replacing only its HTTP transport.
// All encoding, scheduling, public actions and decoding are real installed viem.
function fixture({ unbatched = false, failId } = {}) {
  const requests = [];
  const respond = data => {
    const { functionName, args } = viem.decodeFunctionData({ abi, data });
    const result = functionName === 'fetchPrice' ? [123n, false] : (args?.[0] ?? 123n);
    return viem.encodeFunctionResult({ abi, functionName, result });
  };
  const transport = viem.custom({ request: async request => {
    requests.push(request);
    assert.equal(request.method, 'eth_call');
    const [{ to, data }] = request.params;
    if (to.toLowerCase() !== router) return respond(data);
    const { functionName, args: [calls] } = viem.decodeFunctionData({ abi: viem.multicall3Abi, data });
    assert.equal(functionName, 'aggregate3');
    return viem.encodeFunctionResult({ abi: viem.multicall3Abi, functionName, result: calls.map(call => {
      assert.equal(call.target.toLowerCase(), address);
      assert.equal(call.allowFailure, true);
      const { args } = viem.decodeFunctionData({ abi, data: call.callData });
      if (failId !== undefined && args?.[0] === failId) return { success: false, returnData: '0x' };
      return { success: true, returnData: respond(call.callData) };
    }) });
  } }, { retryCount: 0 });
  const source = ts.transpileModule(read('lib/robinhood-client.ts'), { compilerOptions: { module: ts.ModuleKind.CommonJS } }).outputText;
  const module = { exports: {} };
  const require = createRequire(import.meta.url);
  new Function('require', 'module', 'exports', source)(name => name === 'viem' ? {
    ...viem, http: () => transport,
    createPublicClient: options => viem.createPublicClient(unbatched ? { ...options, batch: undefined } : options),
  } : require(name), module, module.exports);
  const client = module.exports.robinhoodPublicClient;
  return { client, requests };
}
const value = (client, id, options = {}) => client.readContract({ address, abi, functionName: 'value', args: [id], ...options });
const calls = request => viem.decodeFunctionData({ abi: viem.multicall3Abi, data: request.params[0].data }).args[0];

test('shared client turns six eligible reads into one aggregate3 eth_call', async () => {
  for (const unbatched of [true, false]) {
    const { client, requests } = fixture({ unbatched });
    const ids = [1n, 2n, 3n, 4n, 5n, 6n];
    assert.deepEqual(await Promise.all(ids.map(id => value(client, id))), ids);
    assert.equal(requests.length, unbatched ? 6 : 1);
    if (!unbatched) {
      assert.deepEqual(client.batch, { multicall: { batchSize: 1024, wait: 0 } });
      assert.equal(calls(requests[0]).length, 6);
    }
  }
});

test('different pinned blocks and latest never share an aggregate', async () => {
  const { client, requests } = fixture();
  await Promise.all([value(client, 1n, { blockNumber: 100n }), value(client, 2n, { blockNumber: 100n }), value(client, 3n, { blockNumber: 101n }), value(client, 4n)]);
  assert.deepEqual(requests.map(r => [r.params[1], calls(r).length]).sort(), [['0x64', 2], ['0x65', 1], ['latest', 1]]);
});

test('stateful fetchPrice and payable sender simulations remain direct and isolated', async () => {
  const { client, requests } = fixture();
  const results = await Promise.all([
    client.simulateContract({ address, abi, functionName: 'fetchPrice', blockNumber: 100n }),
    client.simulateContract({ address, abi, functionName: 'fetchPrice', blockNumber: 100n }),
    client.simulateContract({ address, abi, functionName: 'act', account, value: 7n, blockNumber: 100n }),
    value(client, 1n, { blockNumber: 100n }), value(client, 2n, { blockNumber: 100n }),
  ]);
  assert.deepEqual(results[0].result, [123n, false]);
  assert.deepEqual(results[1].result, [123n, false]);
  assert.equal(requests.length, 4);
  const direct = requests.filter(r => r.params[0].to === address);
  assert.equal(direct.length, 3);
  assert.ok(direct.every(r => r.params[1] === '0x64'));
  assert.equal(direct[2].params[0].from, account);
  assert.equal(direct[2].params[0].value, '0x7');
});

test('sender-dependent reads and explicit batch:false bypass multicall', async () => {
  const { client, requests } = fixture();
  await Promise.all([value(client, 1n, { account }), value(client, 2n, { batch: false }), value(client, 3n)]);
  assert.equal(requests.length, 3);
  assert.equal(requests.filter(r => r.params[0].to === address).length, 2);
  assert.equal(requests.find(r => r.params[0].from)?.params[0].from, account);
});

test('calldata larger than the configured cap is split without losing results', async () => {
  const { client, requests } = fixture();
  const ids = Array.from({ length: 40 }, (_, i) => BigInt(i));
  assert.deepEqual(await Promise.all(ids.map(id => value(client, id))), ids);
  assert.equal(requests.length, 2);
  for (const request of requests) {
    assert.ok(calls(request).reduce((size, call) => size + (call.callData.length - 2) / 2, 0) <= 1024);
  }
});

test('a reverted member rejects only its own read', async () => {
  const { client, requests } = fixture({ failId: 2n });
  const results = await Promise.allSettled([value(client, 1n), value(client, 2n)]);
  assert.equal(requests.length, 1);
  assert.deepEqual(results[0], { status: 'fulfilled', value: 1n });
  assert.equal(results[1].status, 'rejected');
});

test('frontend public clients are consolidated without changing wallet clients', () => {
  const files = ['app', 'components', 'hooks', 'lib'].flatMap(dir => readdirSync(new URL(`../${dir}/`, import.meta.url), { recursive: true }).filter(f => /\.(ts|tsx)$/.test(f)).map(f => `${dir}/${f}`));
  assert.deepEqual(files.filter(f => /createPublicClient\s*\(/.test(read(f))), ['lib/robinhood-client.ts']);
  for (const file of ['components/open-position-form.tsx', 'components/multiply-form.tsx']) {
    assert.match(read(file), /import \{ robinhoodPublicClient as publicClient \} from '\.\.\/lib\/robinhood-client'/);
    assert.match(read(file), /createWalletClient\(/);
  }
});
