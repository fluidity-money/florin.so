import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { runInNewContext } from 'node:vm';
import { test } from 'node:test';

const source = readFileSync(new URL('../docs/_static/search-shortcut.js', import.meta.url), 'utf8');

function dispatch(overrides = {}, { mobile = false, missing = false } = {}) {
	const effects = [];
	const navigation = { checked: false };
	const input = { focus: () => effects.push('focus'), select: () => effects.push('select') };
	let handler;
	runInNewContext(source, {
		document: {
			addEventListener: (type, callback) => { assert.equal(type, 'keydown'); handler = callback; },
			querySelector: selector => selector === '.mobile-nav-state' ? navigation : missing ? null : input,
		},
		window: { matchMedia: () => ({ matches: mobile }) },
	});
	handler({ key: 'k', preventDefault: () => effects.push('prevent'), ...overrides });
	return { effects, navigation };
}

test('Control and Command K focus and select the existing docs query', () => {
	for (const modifiers of [{ ctrlKey: true }, { metaKey: true }, { ctrlKey: true, key: 'K' }]) {
		assert.deepEqual(dispatch(modifiers).effects, ['prevent', 'focus', 'select']);
	}
});

test('shortcut opens collapsed mobile navigation without changing desktop navigation', () => {
	assert.equal(dispatch({ ctrlKey: true }, { mobile: true }).navigation.checked, true);
	assert.equal(dispatch({ ctrlKey: true }).navigation.checked, false);
});

test('ordinary typing, other shortcuts, composition and handled events are preserved', () => {
	for (const overrides of [
		{}, { ctrlKey: true, key: 'f' }, { ctrlKey: true, altKey: true },
		{ ctrlKey: true, shiftKey: true }, { ctrlKey: true, isComposing: true },
		{ ctrlKey: true, defaultPrevented: true },
	]) assert.deepEqual(dispatch(overrides).effects, []);
	assert.deepEqual(dispatch({ ctrlKey: true }, { missing: true }).effects, []);
});
