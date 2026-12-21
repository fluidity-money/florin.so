import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import test from 'node:test';
import ts from 'typescript';
import { loanControlsSource, executeLoanControl } from './loan-controls-source-helper.mjs';
import { renderToStaticMarkup } from 'react-dom/server';

const require = createRequire(import.meta.url);
const read = (path) => readFileSync(new URL(path, import.meta.url), 'utf8');
function loadComponent(name) {
	const source = read(`../components/${name}.tsx`);
	const { outputText } = ts.transpileModule(source, { compilerOptions: { jsx: ts.JsxEmit.ReactJSX, module: ts.ModuleKind.CommonJS } });
	const exports = {};
	new Function('require', 'exports', outputText)((id) => id === './token-icon' ? loadComponent('token-icon') : require(id), exports);
	return exports;
}
const { LoanTokenToggle } = loadComponent('loan-token-toggle');
const form = read('../components/open-position-form.tsx');
const css = read('../app/globals.css');
const props = { value: 'FUSD', intro: true, disabled: false, onChange() {}, onIntroEnd() {} };

test('intro is an aria-hidden seven-row reel ending on FUSD without selecting anything', () => {
	let changes = 0;
	let ended = 0;
	const tree = LoanTokenToggle({ ...props, onChange: () => changes++, onIntroEnd: () => ended++ });
	const reel = tree.props.children.props.children;
	assert.deepEqual(reel.props.children.map((row) => row.props.children[1]), ['FUSD', 'USDG', 'FUSD', 'USDG', 'FUSD', 'USDG', 'FUSD']);
	reel.props.onAnimationEnd();
	assert.equal(ended, 1);
	assert.equal(changes, 0);
	const html = renderToStaticMarkup(tree);
	assert.match(html, /type="button"/);
	assert.match(html, /aria-label="Loan token FUSD. Switch to USDG"/);
	assert.match(html, /aria-hidden="true"/);
});

test('PostHog spin flag defaults off and only gates the decorative intro', () => {
	assert.match(form, /const enableLoanTokenSpin = useFeature\('enable-loan-token-spin', false\)/);
	const expression = form.match(/intro=\{([^}]+)\}/)[1];
	const intro = new Function('enableLoanTokenSpin', 'loanTokenIntro', `return ${expression}`);
	for (const enabled of [undefined, false, true]) {
		for (const eligible of [false, true]) {
			const changes = [];
			const tree = LoanTokenToggle({ ...props, intro: intro(enabled, eligible), onChange: token => changes.push(token) });
			assert.equal(renderToStaticMarkup(tree).includes('reel--intro'), enabled === true && eligible);
			tree.props.onClick();
			assert.deepEqual(changes, ['USDG']);
		}
	}
	// Flag loading or disabling cannot force animation; completion/selection stays final.
	assert.equal(Boolean(intro(false, true)), false);
	assert.equal(intro(true, true), true);
	assert.equal(intro(true, false), false);
	// The front page opts out even when the remote feature flag is enabled.
	assert.match(read('../components/landing/landing.tsx'), /<OpenPositionForm[^>]*animateLoanToken=\{false\}/);
	assert.match(form, /animateLoanToken = true/);
	assert.match(form, /\[loanTokenIntro, setLoanTokenIntro\] = useState\(animateLoanToken\)/);
	assert.doesNotMatch(renderToStaticMarkup(LoanTokenToggle({ ...props, intro: intro(true, false) })), /reel--intro/);
});

test('explicit toggles work in both directions, but never while pending', () => {
	for (const value of ['FUSD', 'USDG']) {
		for (const disabled of [false, true]) {
			const changes = [];
			const tree = LoanTokenToggle({ ...props, intro: false, value, disabled, onChange: (token) => changes.push(token) });
			tree.props.onClick();
			assert.equal(tree.props.disabled, disabled);
			assert.deepEqual(changes, disabled ? [] : [value === 'FUSD' ? 'USDG' : 'FUSD']);
			assert.doesNotMatch(renderToStaticMarkup(tree), /reel--intro/);
		}
	}
});

test('both controls share selection; even reselecting FUSD cancels intro without changing amounts', () => {
	assert.equal((form.match(/onChange=\{selectLoanToken\}/g) || []).length, 2);
	assert.match(form, /<LoanTokenToggle[\s\S]*?value=\{loanToken\}[\s\S]*?disabled=\{pending\}/);
	const body = loanControlsSource(form).functionBody('selectLoanToken');
	for (const pending of [false, true]) {
		for (const currentToken of ['FUSD', 'USDG']) {
			for (const symbol of ['FUSD', 'USDG']) {
				const request = { account: 'wallet', loanToken: currentToken, collateralWei: 10n, rateWei: 1n };
				const maxLoanRequest = { current: request };
				const state = { intro: true, token: currentToken, events: [], debt: '3000', collateral: '10' };
				executeLoanControl(body, {
					symbol, pending, loanToken: currentToken, maxLoanRequest,
					setLoanTokenIntro: value => { state.intro = value; },
					setLoanToken: value => { state.token = value; },
					captureEvent: (...args) => state.events.push(args),
					setDebtStr: value => { state.debt = value; },
					setSpyStr: value => { state.collateral = value; },
				});
				assert.equal(state.intro, pending);
				assert.equal(state.token, pending ? currentToken : symbol);
				assert.equal(maxLoanRequest.current, pending ? request : null);
				assert.equal(state.debt, '3000');
				assert.equal(state.collateral, '10');
				assert.deepEqual(state.events, !pending && symbol !== currentToken
					? [['loan_token_selected', { context: 'open_position', asset: symbol }]] : []);
			}
		}
	}
	assert.doesNotMatch(body, /setDebtStr|setSpyStr|setAutoMaxLoan/);
	assert.match(form, /onIntroEnd=\{\(\) => setLoanTokenIntro\(false\)\}/);
	const submit = form.match(/<Button\s+variant="primary"[\s\S]*?\{buttonLabel\}[\s\S]*?<\/Button>/)[0];
	assert.doesNotMatch(submit, /usdgSelected/);
	assert.match(submit, /void openTrove\(\)/);
});

test('interest selection starts at the protocol minimum without a zero-rate preview', async () => {
	assert.match(form, /min=\{MIN_RATE\} max=\{MAX_RATE\}/);
	assert.doesNotMatch(form, /enable-0-percent-caret|swap__zero-rate|zero-interest-rate-note|0% interest rate positions/);
	assert.doesNotMatch(css, /swap__zero-rate/);
	// The slider (0.1% steps) and the typed rate (0.01%) both go through clampRate: 0.5% to 25%.
	assert.match(form, /setRate\(clampRate\(parseFloat\(event\.target\.value\)\)\)/);
	assert.match(form, /step=\{RATE_SLIDER_STEP\}/);
	const rateSource = read('../components/rate-value.tsx');
	assert.match(rateSource, /export const RATE_STEP = 0\.0001;/);
	assert.match(rateSource, /export const RATE_SLIDER_STEP = 0\.001;/);
	const clampRate = new Function('MIN_RATE', 'MAX_RATE', `return function ${rateSource.match(/function clampRate(\([\s\S]*?\n\})/)[1].replace(/: number/g, '')}`)(0.005, 0.25);
	for (const value of [0, 0.0025, 0.005]) assert.equal(clampRate(value), 0.005);
	assert.equal(clampRate(0.0075), 0.0075);
	assert.equal(clampRate(0.06374), 0.0637);
	assert.equal(clampRate(0.4), 0.25);
	// Retain the defensive guard even though the slider no longer allows zero.
	const guard = form.match(/async function openTrove\(\) \{([\s\S]*?)if \(!wallet.connected/)[1];
	await new Function('rateWei', `return (async () => { ${guard} throw new Error('guard bypassed'); })()`)(0n);
});

test('CSS clips vertical reel, finishes on FUSD, supports reduced motion and keyboard focus', () => {
	assert.match(css, /loan-token-toggle__window\s*\{[^}]*height: 1\.25em;[^}]*overflow: hidden;/);
	assert.match(css, /translateY\(-7\.5em\)/);
	assert.match(css, /prefers-reduced-motion: reduce\)\s*\{\s*\.loan-token-toggle__reel--intro\s*\{\s*animation-duration: 0s;/);
	assert.match(css, /loan-token-toggle:focus-visible\s*\{[^}]*outline: 2px solid currentColor/);
});
