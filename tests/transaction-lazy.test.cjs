const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const Module = require('node:module');
const ts = require('typescript');

// Execute emitted modules with observable chunk boundaries, without a browser,
// network, real wallet, or changing the application's module cache.
function loader(overrides = {}) {
  const loaded = [];
  const cache = new Map();
  function load(relative) {
    const filename = path.resolve(__dirname, '..', relative);
    if (cache.has(filename)) return cache.get(filename).exports;
    loaded.push(relative);
    const mod = new Module(filename, module);
    mod.filename = filename;
    mod.paths = Module._nodeModulePaths(path.dirname(filename));
    cache.set(filename, mod);
    mod.require = id => {
      if (Object.hasOwn(overrides, id)) return overrides[id]();
      if (id.startsWith('.')) {
        return load(path.relative(path.resolve(__dirname, '..'), path.resolve(path.dirname(filename), `${id}.ts`)));
      }
      return require(id);
    };
    mod._compile(ts.transpileModule(fs.readFileSync(filename, 'utf8'), {
      compilerOptions: { target: ts.ScriptTarget.ES2022, module: ts.ModuleKind.CommonJS, esModuleInterop: true },
    }).outputText, filename);
    return mod.exports;
  }
  return { load, loaded };
}

test('shared validation imports do not evaluate permit, solver or USDG RPC chunks', async () => {
  const { load, loaded } = loader();
  const contract = load('lib/borrow-contract.ts');
  const opening = load('lib/opening-capacity.ts');
  const usdg = load('lib/usdg-borrow.ts');
  assert.deepEqual(loaded, ['lib/borrow-contract.ts', 'lib/opening-capacity.ts', 'lib/opening-batch.ts', 'lib/usdg-borrow.ts']);
  assert.equal(usdg.parseUsdgAmount('1.23', 6), 1230000n);
  assert.equal(opening.formatOpeningMax(10n ** 18n), '1.00');
  assert.match(opening.validateOpeningAmount(0n, 0n, 0n, 0n, 0n), /Total debt/);
  await opening.solveOpeningMax(0n, 0n, 0n, 1n, async () => 0n);
  assert(loaded.includes('lib/opening-solver.ts'));
  assert(!loaded.includes('lib/collateral-permit.ts'));
  await assert.rejects(contract.prepareCollateralPermit({}, contract.CONTRACTS.spyToken, 0n), /collateral/);
  assert(loaded.includes('lib/collateral-permit.ts'));
  assert(!loaded.includes('lib/usdg-opening.ts'));
  await assert.rejects(usdg.readUsdgOpeningState({ getChainId: async () => 1 }), /network/);
  assert(loaded.includes('lib/usdg-opening.ts'));
});

test('chunk download failures propagate instead of allowing an approximate quote or permit', async () => {
  const failure = new Error('Chunk download failed');
  const fail = () => { throw failure; };
  const { load } = loader({ './collateral-permit': fail, './opening-solver': fail, './usdg-opening': fail });
  await assert.rejects(load('lib/borrow-contract.ts').prepareCollateralPermit(), error => error === failure);
  await assert.rejects(load('lib/opening-capacity.ts').solveOpeningMax(), error => error === failure);
  await assert.rejects(load('lib/usdg-borrow.ts').readUsdgOpeningState(), error => error === failure);
  await assert.rejects(load('lib/usdg-borrow.ts').quoteUsdgOpening(), error => error === failure);
});

test('account hook mount does not load account actions; invocation preserves the wallet/input', async () => {
  const wallet = { address: '0x123', provider: {} };
  const calls = [];
  const { load, loaded } = loader({
    react: () => ({ useCallback: fn => fn }),
    '../components/wallet/wallet': () => ({ useWallet: () => wallet }),
    '../lib/account-actions': () => {
      calls.push('loaded');
      return { createAccountFlorinOpenPosition: async (address, sign, input) => {
        assert.equal(address, wallet.address);
        assert.equal(typeof sign, 'function');
        calls.push(input);
        return { hash: '0xhash' };
      } };
    },
  });
  const account = load('hooks/useAccount.ts').default();
  assert.deepEqual(loaded, ['hooks/useAccount.ts']);
  assert.deepEqual(calls, []);
  const input = { openPosition: {}, gasToken: 'SPY', gasTokenAmt: '0', dryrun: false };
  assert.deepEqual(await account.createAccountFlorinOpenPosition(input), { hash: '0xhash' });
  assert.deepEqual(calls, ['loaded', input]);
});

test('opening keeps live inputs and current-input query keys rather than deferred validation', () => {
  const source = fs.readFileSync(path.resolve(__dirname, '../components/open-position-form.tsx'), 'utf8');
  assert.match(source, /value=\{spyStr\}/);
  assert.match(source, /value=\{debtStr\}/);
  assert.match(source, /setSpyStr\(event.target.value\)/);
  assert.match(source, /setDebtStr\(event.target.value.replaceAll\(',', ''\)\)/);
  assert.match(source, /collateralWei.toString\(\), borrowedWei.toString\(\), outputWei.toString\(\), rateWei.toString\(\)/);
  assert.doesNotMatch(source, /useDeferredValue|debounce|useMemo/);
  for (const file of ['components/open-position-form.tsx', 'hooks/useAccount.ts', 'lib/robinhood-client.ts']) {
    assert.doesNotMatch(fs.readFileSync(path.resolve(__dirname, '..', file), 'utf8'), /@reown\/appkit\/networks/);
  }
});
