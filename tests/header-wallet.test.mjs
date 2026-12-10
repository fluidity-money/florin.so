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
	const exports = {};
	const mocks = {
		react: { useId: () => 'account-popup', useState: () => [error, value => { error = value; }] },
		'next/link': { default: 'a' },
		'next/navigation': { usePathname: () => '/' },
		'../lib/use-hydrated': { useHydrated: () => true },
		'@reown/appkit/react': { useAppKit: () => ({ open: value => opened.push(value) }), useAppKitNetworkCore: () => ({ caipNetwork: { id: 46630, name: 'Robinhood' } }) },
		'@reown/appkit/networks': { robinhoodTestnet: { id: 46630 } },
		'./wallet/wallet': { useWallet: () => wallet },
		'./ui': { Button: 'button' },
		'../lib/analytics': { captureEvent() {} },
	};
	new Function('require', 'exports', outputText)(id => mocks[id] ?? require(id), exports);
	return { render: exports.Header, opened };
}

function nodes(tree) {
	if (!tree || typeof tree !== 'object') return [];
	if (Array.isArray(tree)) return tree.flatMap(nodes);
	if (typeof tree.type === 'function') return nodes(tree.type(tree.props));
	return [tree, ...nodes(tree.props?.children)];
}

test('disconnected header offers connect, and Reown address opens Account without a standalone disconnect', () => {
	const disconnected = setup({ connected: false });
	assert.equal(nodes(disconnected.render()).filter(n => n.props['data-connect-wallet']).length, 1);
	const reown = setup({ connected: true, kind: 'reown', short: '0x1234…abcd' });
	const buttons = nodes(reown.render()).filter(n => n.type === 'button');
	assert.equal(buttons.length, 1);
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
