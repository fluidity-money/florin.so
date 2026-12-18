import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import test from 'node:test';
import ts from 'typescript';

const require = createRequire(import.meta.url);
const source = readFileSync(new URL('../components/wallet/wallet-provider.tsx', import.meta.url), 'utf8');
const backend = readFileSync(new URL('../components/wallet/wallet-backend.tsx', import.meta.url), 'utf8');
const contract = readFileSync(new URL('../components/wallet/wallet.tsx', import.meta.url), 'utf8');
const output = ts.transpileModule(source, { compilerOptions: { jsx: ts.JsxEmit.ReactJSX, module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2020 } }).outputText;
const tick = () => new Promise(resolve => setTimeout(resolve, 10));

// A hook harness (like header-wallet.test) exercises the facade without loading
// a browser SDK or adding dependencies to the project. Its tree assertions also
// protect the reconciliation boundary: children never move under the backend.
function setup(projectId = 'test-project') {
  const slots = [];
  let cursor = 0;
  let effects = [];
  let loads = 0;
  let failImport = false;
  const timers = [];
  const listeners = new Map();
  const cleanups = [];
  const empty = { connected: false, address: null, short: null, kind: 'none', mock: false, provider: null, connect() {}, disconnect() {} };
  const context = { Provider: 'wallet-context' };
  const react = {
    Component: class {},
    useState(initial) {
      const index = cursor++;
      if (!(index in slots)) slots[index] = typeof initial === 'function' ? initial() : initial;
      return [slots[index], value => { slots[index] = typeof value === 'function' ? value(slots[index]) : value; }];
    },
    useRef(initial) {
      const index = cursor++;
      return slots[index] ??= { current: initial };
    },
    useCallback(fn, deps) {
      const index = cursor++;
      const old = slots[index];
      if (!old || deps.some((v, i) => v !== old.deps[i])) slots[index] = { fn, deps };
      return slots[index].fn;
    },
    useEffect(fn, deps) {
      const index = cursor++;
      const old = slots[index];
      if (!old || deps.some((v, i) => v !== old[i])) effects.push(fn);
      slots[index] = deps;
    },
  };
  const window = {
    setTimeout(fn) { timers.push(fn); return timers.length; }, clearTimeout() {},
    requestIdleCallback(fn) { timers.push(fn); return timers.length; }, cancelIdleCallback() {},
  };
  const document = {
    addEventListener(name, fn) { listeners.set(name, fn); },
    removeEventListener(name) { listeners.delete(name); },
  };
  const exports = {};
  const Backend = () => null;
  const mocks = {
    react, './wallet': { NULL_WALLET: empty, WalletContext: context },
		'../error-support': { ErrorSupport: 'error-support' },
    '../../lib/snitch': { setSnitchWallet() {} },
  };
  new Function('require', 'exports', 'process', 'window', 'document', output)(id => {
    if (id === './wallet-backend') {
      loads++;
      if (failImport) throw Error('chunk unavailable');
      return { default: Backend };
    }
    return mocks[id] ?? require(id);
  }, exports, { env: { NEXT_PUBLIC_REOWN_PROJECT_ID: projectId } }, window, document);
  const children = require('react').createElement('input', { defaultValue: 'unsaved edit' });
  const provider = exports.WalletProvider({ children });
  return {
    render() { cursor = 0; return provider.type(provider.props); },
    effects() { const queued = effects; effects = []; for (const fn of queued) { const cleanup = fn(); if (cleanup) cleanups.push(cleanup); } },
    cleanup() { cleanups.forEach(fn => fn()); },
    get loads() { return loads; },
    fail(value) { failImport = value; },
    children, timers, listeners, window, empty,
    ready(tree, wallet) { tree.props.children[3].props.children.props.publish(wallet); },
  };
}

test('real React SSR includes disconnected application content without evaluating the SDK', () => {
  const exports = {};
  const React = require('react');
  const context = React.createContext(null);
  new Function('require', 'exports', 'process', output)(id => {
    if (id === './wallet') return { NULL_WALLET: { connected: false, provider: null }, WalletContext: context };
    if (id === '../../lib/snitch') return { setSnitchWallet() {} };
		if (id === '../error-support') return { ErrorSupport: 'error-support' };
    assert.notEqual(id, './wallet-backend', 'SSR must not evaluate the wallet SDK');
    return require(id);
  }, exports, { env: { NEXT_PUBLIC_REOWN_PROJECT_ID: 'test-project' } });
  function Content() {
    const wallet = React.useContext(context);
    return React.createElement('main', null, wallet.connected ? 'Connected' : 'Borrow against SPY');
  }
  const html = require('react-dom/server').renderToString(React.createElement(exports.WalletProvider, null, React.createElement(Content)));
  assert.match(html, /<main>Borrow against SPY<\/main>/);
  assert.doesNotMatch(html, /Opening wallet/);
});

test('SSR facade is disconnected with the original children and no SDK load', () => {
  const app = setup();
  const tree = app.render();
  assert.equal(tree.type, 'wallet-context');
  assert.equal(tree.props.value.connected, false);
  assert.equal(tree.props.value.provider, null);
  assert.equal(tree.props.children[0], app.children);
  assert.equal(app.loads, 0);
});

test('connect reports immediate progress, coalesces clicks, and retains children through backend publication', async () => {
  const app = setup();
  const before = app.render();
  const request = before.props.value.connect();
  assert.equal(before.props.value.connect(), request);
  const loading = app.render();
  assert.equal(loading.props.value.connecting, true);
  assert.equal(loading.props.children[1].props.role, 'status');
  assert.equal(app.loads, 0);
  await tick();
  const loaded = app.render();
  let opens = 0;
  const wallet = { ...app.empty, kind: 'reown', connect() { opens++; } };
  app.ready(loaded, wallet);
  await request;
  const after = app.render();
  assert.equal(opens, 1);
  assert.equal(app.loads, 1);
  assert.equal(after.props.value.connecting, false);
  assert.equal(after.type, before.type);
  assert.equal(after.props.children[0], before.props.children[0]);
  assert.equal(loaded.props.children[3].props.children.props.children, undefined);
});

test('initial hydration loads the wallet without idle or intent and restores sessions without opening a modal', async () => {
  const app = setup();
  app.render(); app.effects();
  assert.equal(app.loads, 0);
  assert.equal(app.timers.length, 0, 'must not wait for an idle callback or delay');
  assert.equal(app.listeners.size, 0, 'must not wait for pointer or keyboard intent');
  await tick();
  assert.equal(app.loads, 1, 'hydration itself starts loading the backend');
  let opens = 0;
  app.ready(app.render(), { ...app.empty, connected: true, address: '0x123', provider: {}, connect() { opens++; } });
  const tree = app.render();
  assert.equal(tree.props.value.connected, true);
  assert.equal(tree.props.value.address, '0x123');
  assert.equal(opens, 0);
  app.cleanup();
  assert.equal(app.listeners.size, 0);
});

test('chunk failures are recoverable and do not replace application children', async () => {
  const app = setup();
  app.fail(true);
  const request = app.render().props.value.connect();
  await assert.rejects(request, /chunk unavailable/);
  const failed = app.render();
  assert.equal(failed.props.children[0], app.children);
  assert.equal(failed.props.children[2].props.role, 'alert');
  assert.equal(failed.props.value.connecting, false);
  app.fail(false);
  const retry = failed.props.value.connect();
  await tick();
  app.ready(app.render(), app.empty);
  await retry;
  assert.equal(app.loads, 2);
});

test('backend render failures reject initialization and leave forms outside the error boundary', async () => {
  const app = setup();
  const request = app.render().props.value.connect();
  await tick();
  app.render().props.children[3].props.onError(Error('SDK failed'));
  await assert.rejects(request, /SDK failed/);
  assert.equal(app.render().props.children[0], app.children);
});

test('a backend crash after publication reports an error and retries without moving children', async () => {
  const app = setup();
  const request = app.render().props.value.connect();
  await tick();
  app.ready(app.render(), { ...app.empty, connected: true, address: '0x123' });
  await request;
  const connected = app.render();
  connected.props.children[3].props.onError(Error('late SDK failure'));
  const failed = app.render();
  assert.equal(failed.props.value.connected, false);
  assert.equal(failed.props.children[2].props.role, 'alert');
  assert.equal(failed.props.children[0], connected.props.children[0]);
  const retry = failed.props.value.connect();
  assert.equal(app.render().props.children[2], null);
  await tick();
  const loaded = app.render();
  assert.notEqual(loaded.props.children[3].key, connected.props.children[3].key);
  app.ready(loaded, app.empty);
  await retry;
  assert.equal(app.render().props.value.connecting, false);
  assert.equal(app.render().props.children[0], app.children);
});

test('injected fallback reconnects, tracks accounts, and tolerates unsupported permission revocation', async () => {
  const app = setup('');
  const calls = [];
  const events = new Map();
  app.window.ethereum = {
    async request({ method }) {
      calls.push(method);
      if (method === 'wallet_revokePermissions') throw Error('unsupported');
      return ['0x123456789012345'];
    },
    on(name, fn) { events.set(name, fn); },
    removeListener(name) { events.delete(name); },
  };
  assert.equal(app.render().props.value.connected, false);
  app.effects(); await tick();
  assert.equal(app.render().props.value.connected, true);
  await app.render().props.value.connect();
  await app.render().props.value.disconnect();
  assert.equal(app.render().props.value.connected, false);
  events.get('accountsChanged')(['0xother']);
  assert.equal(app.render().props.value.address, '0xother');
  assert.deepEqual(calls, ['eth_accounts', 'eth_requestAccounts', 'wallet_revokePermissions']);
  assert.equal(app.loads, 0);
  app.cleanup();
  assert.equal(events.size, 0);
});

test('facade and context have no eager SDK imports; backend retains account/network safeguards', () => {
  for (const text of [source, contract]) {
    assert.doesNotMatch(text, /from ['"](?:@reown|wagmi|@wagmi)/);
  }
  assert.match(source, /import\('\.\/wallet-backend'\)/);
  assert.match(backend, /allowUnsupportedChain/);
  assert.match(backend, /view: 'Account'/);
  assert.match(backend, /onExpectedChain: caipNetwork\?\.id === robinhoodTestnet\.id/);
  assert.match(backend, /export default memo\(WalletBackend\)/);
});
