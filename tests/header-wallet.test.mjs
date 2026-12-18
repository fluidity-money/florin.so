import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import test from 'node:test';
import ts from 'typescript';

const require = createRequire(import.meta.url);
const source = readFileSync(new URL('../components/Header.tsx', import.meta.url), 'utf8');
const { outputText } = ts.transpileModule(source, { compilerOptions: { jsx: ts.JsxEmit.ReactJSX, module: ts.ModuleKind.CommonJS } });

function setup(wallet) {
	let error = false;
	const opened = [];
	wallet.openAccount ??= () => opened.push({ view: 'Account' });
	const exports = {};
	const mocks = {
		react: { useId: () => 'account-popup', useState: () => [error, value => { error = value; }] },
		'next/link': { default: 'a' },
		'next/navigation': { usePathname: () => '/' },
		'../lib/use-hydrated': { useHydrated: () => true },
		'./wallet/wallet': { useWallet: () => wallet },
		'./ui': { Button: 'button' },
		'./error-support': { ErrorSupport: 'error-support' },
		'../lib/analytics': { captureEvent() {} },
	};
	new Function('require', 'exports', outputText)(id => mocks[id] ?? require(id), exports);
	return { render: exports.Header, opened };
}

test('lazy backend publishes account actions, network state, theme changes and disconnects', async () => {
	const backendSource = readFileSync(new URL('../components/wallet/wallet-backend.tsx', import.meta.url), 'utf8');
	const backendCode = ts.transpileModule(backendSource, { compilerOptions: { jsx: ts.JsxEmit.ReactJSX, module: ts.ModuleKind.CommonJS } }).outputText;
	let account = { isConnected: true, address: '0x1234567890abcdef' };
	let network = { id: 46630, name: 'Robinhood' };
	let theme = 'dark';
	let snapshot;
	let disconnects = 0;
	const opened = [];
	const themes = [];
	const provider = { request() {} };
	const exports = {};
	const mocks = {
		react: { memo: fn => fn, useMemo: fn => fn(), useEffect: fn => fn() },
		'@reown/appkit/react': {
			AppKitProvider: 'appkit', useAppKitAccount: () => account,
			useAppKit: () => ({ open: async value => { opened.push(value); } }),
			useDisconnect: () => ({ disconnect: async () => { disconnects++; } }),
			useAppKitProvider: () => ({ walletProvider: provider }),
			useAppKitNetworkCore: () => ({ caipNetwork: network }),
			useAppKitTheme: () => ({ setThemeMode: value => themes.push(value) }),
		},
		'@reown/appkit-adapter-wagmi': { WagmiAdapter: class {} },
		'@reown/appkit/networks': { robinhoodTestnet: { id: 46630 } },
		'../../lib/theme-mode': { useThemeMode: () => theme },
	};
	new Function('require', 'exports', backendCode)(id => mocks[id] ?? require(id), exports);
	const tree = exports.default({ projectId: 'test', publish: value => { snapshot = value; } });
	assert.equal(tree.props.allowUnsupportedChain, true);
	const bridge = tree.props.children;
	bridge.type(bridge.props);
	assert.equal(snapshot.connected, true);
	assert.equal(snapshot.address, account.address);
	assert.equal(snapshot.provider, provider);
	assert.equal(snapshot.chainName, 'Robinhood');
	assert.equal(snapshot.onExpectedChain, true);
	await snapshot.connect(); await snapshot.openAccount(); await snapshot.disconnect();
	assert.deepEqual(opened, [{ view: 'Connect' }, { view: 'Account' }]);
	assert.equal(disconnects, 1);
	account = { isConnected: false };
	network = undefined;
	theme = 'light';
	bridge.type(bridge.props);
	assert.equal(snapshot.connected, false);
	assert.equal(snapshot.address, null);
	assert.equal(snapshot.onExpectedChain, false);
	assert.deepEqual(themes, ['dark', 'light']);
});

test('unknown and wrong networks stay visibly unsafe in the header', () => {
	for (const chainName of [undefined, 'Other network']) {
		const app = setup({ connected: true, kind: 'reown', chainName, onExpectedChain: false });
		const tree = nodes(app.render());
		assert.ok(tree.some(n => n.props.className === 'account-pill account-pill--wrong'));
		assert.ok(tree.some(n => n.props.children === 'Wrong network'));
	}
});

function nodes(tree) {
	if (!tree || typeof tree !== 'object') return [];
	if (Array.isArray(tree)) return tree.flatMap(nodes);
	if (typeof tree.type === 'function') return nodes(tree.type(tree.props));
	return [tree, ...nodes(tree.props?.children)];
}

test('disconnected header offers connect, and Reown address opens Account without a standalone disconnect', () => {
	const disconnected = setup({ connected: false });
	assert.equal(nodes(disconnected.render()).filter(n => n.props['data-connect-wallet']).length, 1);
	const reown = setup({ connected: true, kind: 'reown', short: '0x1234…abcd', chainName: 'Robinhood', onExpectedChain: true });
	const buttons = nodes(reown.render()).filter(n => n.type === 'button');
	assert.equal(buttons.length, 1);
	assert.equal(buttons[0].props.className, 'account-pill');
	assert.equal(buttons[0].props.title, 'Connected to Robinhood');
	assert.ok(nodes(buttons[0]).some(n => n.props.children === '0x1234…abcd'));
	buttons[0].props.onClick();
	assert.deepEqual(reown.opened, [{ view: 'Account' }]);
});

test('injected wallet disconnect lives inside its dismissible account popup and handles failures', async () => {
	let calls = 0;
	const wallet = { connected: true, kind: 'injected', short: '0x1234…abcd', disconnect: async () => { calls++; throw Error('rejected'); } };
	const app = setup(wallet);
	const tree = nodes(app.render());
	const popup = tree.find(n => n.props.popover === 'auto');
	assert.equal(popup.props.role, 'dialog');
	assert.equal(tree.find(n => n.props.popoverTarget).props.popoverTarget, popup.props.id);
	const disconnect = nodes(popup).find(n => n.type === 'button');
	assert.equal(disconnect.props.children, 'Disconnect');
	disconnect.props.onClick();
	await new Promise(resolve => setImmediate(resolve));
	assert.equal(calls, 1);
	assert.ok(nodes(app.render()).some(n => n.props.role === 'alert'));
	wallet.disconnect = async () => { calls++; wallet.connected = false; };
	nodes(app.render()).find(n => n.props.children === 'Disconnect').props.onClick();
	await new Promise(resolve => setImmediate(resolve));
	assert.equal(calls, 2);
	assert.ok(nodes(app.render()).some(n => n.props['data-connect-wallet']));
	assert.ok(!nodes(app.render()).some(n => n.props.popover));
});
