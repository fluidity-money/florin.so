import assert from 'node:assert/strict';
import { existsSync, readFileSync } from 'node:fs';
import test from 'node:test';

const root = new URL('../', import.meta.url);

test('Vercel stages CSP on every route without enforcing script restrictions', () => {
	const config = JSON.parse(text('vercel.json'));
	assert.equal(config.git.deploymentEnabled, false);
	const headers = config.headers.find((rule) => rule.source === '/(.*)').headers;
	assert.equal(headers.some(({ key }) => key.toLowerCase() === 'content-security-policy'), false);
	const policy = headers.find(({ key }) => key === 'Content-Security-Policy-Report-Only').value;
	const directives = new Map(policy.split(';').map((part) => {
		const [name, ...sources] = part.trim().split(/\s+/);
		return [name, sources];
	}));
	assert.deepEqual(directives.get('default-src'), ["'self'"]);
	assert.deepEqual(directives.get('object-src'), ["'none'"]);
	assert.deepEqual(directives.get('frame-ancestors'), ["'none'"]);
	assert.deepEqual(directives.get('base-uri'), ["'self'"]);
	assert.deepEqual(directives.get('form-action'), ["'self'"]);
	assert.equal(directives.get('script-src').includes("'unsafe-inline'"), false);
	assert.doesNotMatch(policy, /\*|unsafe-eval|nonce-/);
	for (const origin of [
		'https://graph.superposition.so',
		'https://accounts.superposition.so',
		'https://snitch.superposition.so',
		'https://rpc.testnet.chain.robinhood.com',
		'https://us.i.posthog.com',
		'https://api.web3modal.org',
		'wss://relay.walletconnect.org',
	]) {
		assert.ok(directives.get('connect-src').includes(origin), origin);
	}
});

function text(path) {
  return readFileSync(new URL(path, root), 'utf8');
}

test('the site has no password gate', () => {
  assert.equal(existsSync(new URL('middleware.ts', root)), false);
  assert.equal(existsSync(new URL('app/api/gate/route.ts', root)), false);
  assert.equal(existsSync(new URL('lib/beta-gate.ts', root)), false);
  assert.equal(existsSync(new URL('lib/beta-gate-page.ts', root)), false);
  assert.doesNotMatch(text('.env.example'), /BETA_PASSWORD/);
  assert.doesNotMatch(text('README.md'), /password|beta gate/i);
});
