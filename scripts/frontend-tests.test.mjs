import assert from 'node:assert/strict';
import { mkdtempSync, mkdirSync, writeFileSync, rmSync } from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';
import { changedPaths, dependencyClosure, discoverTests, isolated, nulPaths, parseOptions, root, runTests, selectTests } from './frontend-tests.mjs';

const inventory = discoverTests();
const change = paths => ({ paths, reason: 'fixture' });
const sha = 'a'.repeat(40);
function fixture(t, files) {
	const dir = mkdtempSync(path.join(os.tmpdir(), 'frontend-selector-'));
	t.after(() => rmSync(dir, { recursive: true, force: true }));
	for (const [file, content] of Object.entries(files)) {
		mkdirSync(path.dirname(path.join(dir, file)), { recursive: true });
		writeFileSync(path.join(dir, file), content);
	}
	return dir;
}

test('discovery includes all existing tests and the selector, not the stale public-site listing', () => {
	assert.ok(inventory.includes('scripts/frontend-tests.test.mjs'));
	assert.ok(inventory.includes('tests/vault.test.mjs'));
	assert.ok(inventory.includes('lib/transaction-error.test.cjs'));
	for (const file of Object.keys(isolated)) assert.ok(inventory.includes(file));
});

test('discovery includes new nested tests, handles unusual names and excludes deletions', t => {
	const name = 'tests/nested/a \n;$(false).test.mjs';
	const cwd = fixture(t, { [name]: '' });
	assert.deepEqual(discoverTests(cwd, () => `${name}\0tests/deleted.test.mjs\0${name}\0`), [name]);
	assert.throws(() => discoverTests(cwd, () => ''), /empty full suite/);
});

test('NUL paths retain newlines and malformed output fails closed', () => {
	assert.deepEqual(nulPaths('a\nb\0c\0'), ['a\nb', 'c']);
	assert.throws(() => nulPaths('partial'), /Unterminated/);
});

test('release baseline exactly matches release_changes.py and includes both rename sides', () => {
	const calls = [];
	const result = changedPaths({ release: true }, args => {
		calls.push(args);
		if (args[0] === 'describe') return 'release-previous\n';
		if (args[0] === 'rev-parse') return `${sha}\n`;
		return 'components/old.tsx\0components/new.tsx\0lib/deleted.ts\0';
	});
	assert.deepEqual(calls, [
		['describe', '--tags', '--match', 'release-*', '--abbrev=0', 'HEAD^'],
		['rev-parse', '--verify', '--end-of-options', 'release-previous^{commit}'],
		['diff', '--name-only', '--no-renames', '-z', sha, 'HEAD', '--'],
	]);
	assert.deepEqual(result.paths, ['components/old.tsx', 'components/new.tsx', 'lib/deleted.ts']);
});

test('local default unions staged, unstaged and untracked, including cancelling edits', () => {
	const calls = [];
	const result = changedPaths({}, args => {
		calls.push(args);
		return args.includes('--cached') ? 'components/staged.tsx\0' : 'components/local\nfile.tsx\0';
	});
	assert.deepEqual(result.paths, ['components/staged.tsx', 'components/local\nfile.tsx']);
	assert.deepEqual(calls, [
		['diff', '--name-only', '--no-renames', '-z', '--cached', 'HEAD', '--'],
		['diff', '--name-only', '--no-renames', '-z', '--'],
		['ls-files', '--others', '--exclude-standard', '-z'],
	]);
});

test('explicit base includes committed and local changes and never becomes a shell command', () => {
	const calls = [];
	changedPaths({ base: '--evil;$(false)' }, args => {
		calls.push(args);
		return args[0] === 'rev-parse' ? sha : '';
	});
	assert.deepEqual(calls[0], ['rev-parse', '--verify', '--end-of-options', '--evil;$(false)^{commit}']);
	assert.deepEqual(calls[1], ['diff', '--name-only', '--no-renames', '-z', sha, 'HEAD', '--']);
	assert.equal(calls.length, 5);
});

for (const failing of ['describe', 'rev-parse', 'diff', 'ls-files']) {
	test(`missing history or ${failing} failure runs full suite`, () => {
		const changes = changedPaths({ release: failing === 'describe', base: failing === 'rev-parse' ? 'missing' : undefined }, args => {
			if (args[0] === failing) throw new Error('unavailable');
			return '';
		});
		assert.equal(changes.paths, null);
		assert.equal(selectTests(inventory, changes).mode, 'full');
	});
}

test('UI source scopes include filesystem readers in lib and new unknown tests', () => {
	const tests = [...inventory, 'tests/new.test.mjs'];
	const selected = selectTests(tests, change(['components/landing.tsx', 'app/globals.css']));
	assert.equal(selected.mode, 'selected');
	assert.ok(selected.tests.length < tests.length);
	for (const file of ['tests/new.test.mjs', 'tests/vault.test.mjs', 'lib/borrow-contract.test.cjs', 'lib/transaction-error.test.cjs', 'lib/pending-positions.test.cjs', 'lib/safety-mode.test.cjs', 'scripts/frontend-tests.test.mjs']) assert.ok(selected.tests.includes(file), file);
});

test('shared borrow dependency selects direct and transitive consumers despite mocks', () => {
	const selected = selectTests(inventory, change(['lib/borrow-contract.ts']));
	assert.ok(selected.tests.includes('lib/usdg-borrow.test.cjs'));
	assert.ok(selected.tests.includes('lib/stability-pool-contract.test.cjs'));
	assert.ok(!selected.tests.includes('lib/multiply-contract.test.cjs'));
	assert.ok(!selected.tests.includes('lib/market-adjustments.test.cjs'));
});

test('transitive market source changes include the isolated market tests', () => {
	assert.ok(selectTests(inventory, change(['lib/florin-markets.ts'])).tests.includes('lib/market-adjustments.test.cjs'));
});

for (const file of ['lib/unknown.ts', 'public/new-asset.json', 'components/config.json', 'package-lock.json', 'next.config.js', '.npmrc', '.env.example', 'tsconfig.json', 'unknown/new.json', 'scripts/frontend-tests.mjs', '.github/workflows/deploy-vercel.yml', 'lib/new.test.cjs', 'docs/index.rst', 'cmd/server.go']) {
	test(`unmodelled/config/test change runs full: ${file}`, () => {
		assert.deepEqual(selectTests(inventory, change([file])).tests, inventory);
	});
}

test('no local changes is a deliberate empty selection', () => {
	assert.deepEqual(selectTests(inventory, change([])).tests, []);
});

test('audited loader edits invalidate the mapping instead of silently omitting dependencies', t => {
	const name = 'lib/market-adjustments.test.cjs';
	const cwd = fixture(t, { [name]: '// new filesystem dependency' });
	assert.equal(selectTests([name], change(['components/new.tsx']), cwd).mode, 'full');
});

test('graph follows relative imports, re-exports, require, JSON and cycles', t => {
	const cwd = fixture(t, {
		'lib/a.ts': "import './b'; export {x} from './c'; import('./data.json');",
		'lib/b.ts': "const x = require('./c');",
		'lib/c.ts': "import './a'; export const x = 1;",
		'lib/data.json': '{}',
	});
	assert.deepEqual([...dependencyClosure(['lib/a.ts'], cwd)].sort(), ['lib/a.ts', 'lib/b.ts', 'lib/c.ts', 'lib/data.json']);
});

for (const source of ["import x = require('./other');", "import './deleted';", 'import(variable);', "import fs from 'node:fs';", "import x from '@/alias';", "new URL('./data.json', import.meta.url)", 'const = broken']) {
	test(`graph rejects unsupported or deleted dependency: ${source}`, t => {
		const cwd = fixture(t, { 'lib/a.ts': source });
		assert.throws(() => dependencyClosure(['lib/a.ts'], cwd));
	});
}

test('test subprocess uses absolute argv paths without shell and propagates failures', () => {
	let captured;
	const status = runTests(['tests/a \n;$(false).test.mjs'], root, (...args) => { captured = args; return { status: 7 }; });
	assert.equal(status, 7);
	assert.equal(captured[2].shell, false);
	assert.deepEqual(captured[1], ['--test', path.join(root, 'tests/a \n;$(false).test.mjs')]);
	assert.equal(runTests(['x'], root, () => ({ status: null, signal: 'SIGTERM' })), 1);
	assert.throws(() => runTests(['x'], root, () => ({ error: new Error('spawn') })), /spawn/);
	assert.equal(runTests([], root, () => { throw new Error('must not launch'); }), 0);
});

test('CLI rejects ambiguous or invalid modes', () => {
	assert.deepEqual(parseOptions(['--base', 'HEAD~2', '--list']), { base: 'HEAD~2', list: true });
	for (const args of [['--oops'], ['--base'], ['--release', '--base', 'HEAD'], ['--all', '--release']]) assert.throws(() => parseOptions(args));
});
