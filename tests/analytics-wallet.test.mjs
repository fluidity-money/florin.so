import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';
import ts from 'typescript';

function load(path, imports, globals = {}) {
  const code = ts.transpileModule(readFileSync(new URL(`../${path}`, import.meta.url), 'utf8'), {
    compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2022, jsx: ts.JsxEmit.ReactJSX },
  }).outputText;
  const context = { exports: {}, require: id => { assert.ok(id in imports, id); return imports[id]; }, ...globals };
  vm.runInNewContext(code, context);
  return context.exports;
}

const A = `0x${'a'.repeat(40)}`;
const B = `0x${'b'.repeat(40)}`;
function fixture({ key = 'test', persisted = null, delayed = false } = {}) {
  const calls = [];
  const requests = [];
  let id = persisted ?? 'anonymous';
  let properties = persisted ? { wallet_address: persisted.slice(7) } : {};
  let loaded;
  const sdk = {
    init(_key, options) { calls.push('init'); loaded = () => options.loaded(sdk); if (!delayed) loaded(); },
    get_distinct_id: () => id,
    get_property: key => key === '$user_id' && id.startsWith('wallet:') ? id : undefined,
    reset() { calls.push('reset'); id = 'fresh-anonymous'; properties = {}; },
    identify(next, props) { calls.push(['identify', next, { ...props }, id]); id = next; },
    setPersonPropertiesForFlags(props, reload = true) { properties = { ...properties, ...props }; if (reload) sdk.reloadFeatureFlags(); },
    reloadFeatureFlags() { requests.push({ id, ...properties }); },
    capture(event) { calls.push(event); },
  };
  const analytics = load('lib/analytics.ts', {
    'posthog-js': { default: sdk },
    './snitch': { startSnitch() { calls.push('snitch'); }, captureSnitchEvent() {} },
    './ui-analytics': { listenForUiEvents() { calls.push('listen'); } },
  }, { process: { env: { NEXT_PUBLIC_POSTHOG_KEY: key } }, window: { location: { pathname: '/' } } });
  return { analytics, calls, requests, ready: () => loaded() };
}

test('switch and disconnect reset identity before reloading flags, including persisted sessions', () => {
  for (const persisted of [null, `wallet:${A}`]) {
    const { analytics, calls, requests } = fixture({ persisted });
    analytics.setAnalyticsWallet(A);
    analytics.startPostHog();
    analytics.setAnalyticsWallet(B);
    assert.deepEqual(calls.filter(Array.isArray).at(-1), ['identify', `wallet:${B}`, { wallet_address: B }, 'fresh-anonymous']);
    assert.deepEqual(requests.at(-1), { id: `wallet:${B}`, wallet_address: B });
    analytics.setAnalyticsWallet(null);
    assert.deepEqual(requests.at(-1), { id: 'fresh-anonymous', wallet_address: null });
    assert.equal(calls.filter(call => call === 'reset').length, 2);
    const count = requests.length;
    analytics.setAnalyticsWallet(null);
    assert.equal(requests.length, count);
  }
});

test('startup clears a persisted wallet when disconnected or connected to another wallet', () => {
  for (const address of [null, B]) {
    const { analytics, calls, requests } = fixture({ persisted: `wallet:${A}` });
    analytics.setAnalyticsWallet(address);
    analytics.startPostHog();
    assert.ok(calls.includes('reset'));
    assert.deepEqual(requests.at(-1), { id: address ? `wallet:${B}` : 'fresh-anonymous', wallet_address: address });
  }
});

test('SDK readiness uses only the latest wallet and a missing key stays inert', () => {
  for (const address of [null, B]) {
    const { analytics, calls, requests, ready } = fixture({ delayed: true });
    analytics.setAnalyticsWallet(A);
    analytics.startPostHog();
    analytics.setAnalyticsWallet(address);
    assert.deepEqual(calls, ['init']);
    ready();
    assert.deepEqual(requests.at(-1), { id: address ? `wallet:${B}` : 'anonymous', wallet_address: address });
  }
  const { analytics, calls } = fixture({ key: '' });
  analytics.setAnalyticsWallet(A);
  analytics.startPostHog();
  analytics.setAnalyticsWallet(null);
  assert.deepEqual(calls, []);
});

test('UiAnalytics publishes hydrated and subsequent wallet context, without starting analytics', () => {
  const { analytics, calls, requests } = fixture();
  let wallet = { connected: true, address: A };
  const effects = [];
  const { UiAnalytics } = load('components/ui-analytics.tsx', {
    'next/navigation': { usePathname: () => '/' },
    react: { useRef: value => ({ current: value }), useEffect: effect => effects.push(effect) },
    '../lib/analytics': analytics,
    './wallet/wallet': { useWallet: () => wallet },
  });
  const render = () => { UiAnalytics(); effects.splice(0).forEach(effect => effect()); };
  render();
  assert.deepEqual(calls, []);
  analytics.startPostHog();
  assert.equal(requests.at(-1).wallet_address, A);
  wallet = { connected: true, address: B };
  render();
  assert.equal(requests.at(-1).wallet_address, B);
  wallet = { connected: false, address: B }; // stale address must not imply connection
  render();
  assert.equal(requests.at(-1).wallet_address, null);
});

test('anonymous startup then connect and reconnect reloads flags without linking old wallets', () => {
  const { analytics, calls, requests } = fixture();
  analytics.startPostHog();
  assert.deepEqual(requests.at(-1), { id: 'anonymous', wallet_address: null });
  analytics.setAnalyticsWallet(A);
  assert.deepEqual(requests.at(-1), { id: `wallet:${A}`, wallet_address: A });
  analytics.setAnalyticsWallet(null);
  analytics.setAnalyticsWallet(B);
  assert.deepEqual(calls.filter(Array.isArray).at(-1), ['identify', `wallet:${B}`, { wallet_address: B }, 'fresh-anonymous']);
  assert.deepEqual(requests.at(-1), { id: `wallet:${B}`, wallet_address: B });
});

test('connected hydration waits for analytics startup and targets lowercase wallet', () => {
  const { analytics, calls, requests } = fixture();
  analytics.setAnalyticsWallet(A.toUpperCase());
  assert.deepEqual(calls, []);
  analytics.startAnalytics();
  assert.deepEqual(calls.find(Array.isArray), ['identify', `wallet:${A}`, { wallet_address: A }, 'anonymous']);
  assert.deepEqual(requests.at(-1), { id: `wallet:${A}`, wallet_address: A });
  const count = requests.length;
  analytics.setAnalyticsWallet(A);
  analytics.startAnalytics();
  assert.equal(requests.length, count);
  assert.equal(calls.filter(call => call === 'listen').length, 1);
});
