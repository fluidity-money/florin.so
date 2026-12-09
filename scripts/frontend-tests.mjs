import { createHash } from 'node:crypto';
import { existsSync, readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { isBuiltin } from 'node:module';
import { execFileSync, spawnSync } from 'node:child_process';
import ts from 'typescript';

export const root = fileURLToPath(new URL('../', import.meta.url));
const testPattern = /\.(?:test|spec)\.(?:mjs|cjs|js)$/;
const sourcePattern = /\.(?:tsx?|jsx?|mjs|cjs|json)$/;
const frontendRoots = /^(?:app|components|hooks|lib|public)\//;

// Audited source-text loader entry points, NOT a test inventory. All other tests
// conservatively depend on every frontend source directory. Hash mismatches
// disable the optimization until the loader's file dependencies are re-reviewed.
export const isolated = {
	'lib/market-adjustments.test.cjs': {
		hash: '05ab63328017d4d004d6929506ceeadbfd64cbe973895e8713d83d9c6971a575',
		roots: ['lib/market-adjustments.ts'],
	},
	'lib/multiply-contract.test.cjs': {
		hash: '17be0bc8573a7f94ac06fc263636759c24f3b0009025c5b6a45eeba765c6b8e2',
		roots: ['lib/multiply-contract.ts'],
	},
	'lib/stability-pool-contract.test.cjs': {
		hash: 'b368df726659debb0288d7cc98e40211a36baa96cb5c9c0220de560770b7dfdf',
		roots: ['lib/borrow-contract.ts'],
	},
	'lib/usdg-borrow.test.cjs': {
		hash: '63823b0aac54fdf00e349f1a57356c59b1ba087415b66f7528bdfc0dcec2ada3',
		roots: ['lib/usdg-borrow.ts', 'lib/borrow-contract.ts'],
	},
};

export function git(args, cwd = root) {
	return execFileSync('git', args, { cwd, encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'] });
}

export function nulPaths(output) {
	if (output && !output.endsWith('\0')) throw new Error('Unterminated Git path list');
	return output.split('\0').filter(Boolean);
}

export function discoverTests(cwd = root, run = args => git(args, cwd)) {
	const files = nulPaths(run(['ls-files', '--cached', '--others', '--exclude-standard', '-z']));
	const tests = [...new Set(files)].filter(file => testPattern.test(file) && existsSync(path.join(cwd, file))).sort();
	if (!tests.length) throw new Error('No JavaScript tests discovered; refusing an empty full suite');
	return tests;
}

export function changedPaths(options, run = git) {
	try {
		let base = options.base;
		if (options.release) {
			base = run(['describe', '--tags', '--match', 'release-*', '--abbrev=0', 'HEAD^']).trim();
			if (!base) throw new Error('No preceding reachable release');
		}
		const diff = ['diff', '--name-only', '--no-renames', '-z'];
		const outputs = [];
		if (base) {
			const commit = run(['rev-parse', '--verify', '--end-of-options', `${base}^{commit}`]).trim();
			if (!/^[a-f0-9]{40,64}$/.test(commit)) throw new Error('Invalid baseline commit');
			outputs.push(run([...diff, commit, 'HEAD', '--']));
		}
		if (!options.release) {
			outputs.push(run([...diff, '--cached', 'HEAD', '--']));
			outputs.push(run([...diff, '--']));
			outputs.push(run(['ls-files', '--others', '--exclude-standard', '-z']));
		}
		return { paths: [...new Set(outputs.flatMap(nulPaths))], reason: base ? `Compared with ${base}` : 'Staged, unstaged and untracked changes' };
	} catch (error) {
		return { paths: null, reason: `Full suite: change detection unavailable (${error.message.split('\n')[0]})` };
	}
}

function localImport(from, specifier, cwd) {
	const base = path.posix.normalize(path.posix.join(path.posix.dirname(from), specifier));
	if (base.startsWith('../')) throw new Error('Dependency outside repository');
	const candidates = [base, ...['.ts', '.tsx', '.js', '.jsx', '.mjs', '.cjs', '.json', '/index.ts', '/index.tsx', '/index.js'].map(ext => base + ext)];
	const found = candidates.find(file => sourcePattern.test(file) && existsSync(path.join(cwd, file)));
	if (!found) throw new Error(`Unresolved dependency: ${from} -> ${specifier}`);
	return found;
}

function imports(file, source) {
	const tree = ts.createSourceFile(file, source, ts.ScriptTarget.Latest, true);
	if (tree.parseDiagnostics.length) throw new Error(`Cannot parse ${file}`);
	const refs = new Set();
	function visit(node) {
		if (ts.isImportEqualsDeclaration(node)) throw new Error(`Unsupported import assignment in ${file}`);
		if ((ts.isImportDeclaration(node) || ts.isExportDeclaration(node)) && node.moduleSpecifier) refs.add(node.moduleSpecifier.text);
		if (ts.isCallExpression(node) && ['require', 'import'].includes(node.expression.getText(tree))) {
			if (node.arguments.length !== 1 || !ts.isStringLiteralLike(node.arguments[0])) throw new Error(`Dynamic dependency in ${file}`);
			refs.add(node.arguments[0].text);
		}
		if (ts.isNewExpression(node) && ['URL', 'Function'].includes(node.expression.getText(tree))) throw new Error(`Runtime dependency in ${file}`);
		ts.forEachChild(node, visit);
	}
	visit(tree);
	return refs;
}

// Follow imports even when tests mock them; over-selection is safer. Source-text
// fs loaders live in the audited tests above, not in this import graph.
export function dependencyClosure(entries, cwd = root) {
	const seen = new Set();
	const queue = [...entries];
	while (queue.length) {
		const file = queue.pop();
		if (seen.has(file)) continue;
		seen.add(file);
		const source = readFileSync(path.join(cwd, file), 'utf8');
		if (file.endsWith('.json')) continue;
		for (const ref of imports(file, source)) {
			if (ref.startsWith('.')) queue.push(localImport(file, ref, cwd));
			else if (isBuiltin(ref) || /^(?:@\/|~\/|\/|#)/.test(ref)) throw new Error(`Unmodelled dependency ${ref}`);
		}
	}
	return seen;
}

export function selectTests(tests, changes, cwd = root) {
	const full = reason => ({ tests, mode: 'full', reason });
	if (changes.paths === null) return full(changes.reason);
	// No ignore list: even docs/backend/config changes are conservatively full.
	// Unknown dependencies must never produce a successful empty selection.
	if (changes.paths.some(file => !frontendRoots.test(file) || testPattern.test(file))) return full('Changed file outside modelled frontend source directories');
	try {
		const graphs = new Map();
		for (const [test, entry] of Object.entries(isolated)) {
			if (!tests.includes(test)) continue;
			const hash = createHash('sha256').update(readFileSync(path.join(cwd, test))).digest('hex');
			if (hash !== entry.hash) return full(`Dependency review required: ${test}`);
			graphs.set(test, dependencyClosure(entry.roots, cwd));
		}
		const known = new Set([...graphs.values()].flatMap(graph => [...graph]));
		const uiSource = /^(?:app|components|hooks)\/.*\.(?:tsx?|css)$/;
		if (changes.paths.some(file => !known.has(file) && !uiSource.test(file))) return full('Unknown frontend dependency or asset');
		const selected = tests.filter(test => !graphs.has(test) || changes.paths.some(file => graphs.get(test).has(file)));
		if (!changes.paths.length) return { tests: [], mode: 'selected', reason: changes.reason };
		return { tests: selected, mode: 'selected', reason: 'Conservative source scopes and audited transitive dependencies' };
	} catch (error) {
		return full(`Dependency analysis unavailable: ${error.message}`);
	}
}

export function parseOptions(args) {
	const options = {};
	while (args.length) {
		const arg = args.shift();
		if (arg === '--base') {
			options.base = args.shift();
			if (!options.base || options.base.startsWith('--')) throw new Error('--base requires a revision');
		} else if (['--all', '--release', '--list'].includes(arg)) options[arg.slice(2)] = true;
		else throw new Error(`Unknown option: ${arg}`);
	}
	if (options.release && options.base) throw new Error('--release and --base are mutually exclusive');
	if (options.all && (options.release || options.base)) throw new Error('--all cannot be combined with a baseline');
	return options;
}

export function runTests(tests, cwd = root, spawn = spawnSync) {
	if (!tests.length) return 0;
	const result = spawn(process.execPath, ['--test', ...tests.map(file => path.resolve(cwd, file))], { cwd, stdio: 'inherit', shell: false });
	if (result.error) throw result.error;
	return result.status ?? 1;
}

export function main(args) {
	const options = parseOptions([...args]);
	const tests = discoverTests();
	const selection = options.all ? { tests, mode: 'full', reason: 'Explicit full suite' } : selectTests(tests, changedPaths(options));
	console.log(JSON.stringify(selection, null, 2));
	if (!options.list) process.exitCode = runTests(selection.tests);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
	try { main(process.argv.slice(2)); }
	catch (error) { console.error(error.message); process.exitCode = 1; }
}
