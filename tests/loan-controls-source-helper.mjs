import assert from 'node:assert/strict';
import ts from 'typescript';

// Parse TSX rather than tying executable regression tests to indentation.
export function loanControlsSource(source) {
	const file = ts.createSourceFile('open-position-form.tsx', source, ts.ScriptTarget.Latest, true, ts.ScriptKind.TSX);
	function one(predicate, description) {
		const matches = [];
		function visit(node) {
			if (predicate(node)) matches.push(node);
			ts.forEachChild(node, visit);
		}
		visit(file);
		assert.equal(matches.length, 1, `Expected exactly one ${description}`);
		return matches[0];
	}
	return {
		functionBody(name) {
			return one(node => ts.isFunctionDeclaration(node) && node.name?.text === name, name).body.getText(file).slice(1, -1);
		},
		maxLoanEffect() {
			const call = one(node => ts.isCallExpression(node) && node.expression.getText(file) === 'useEffect'
				&& node.arguments[0]?.body?.statements?.some(statement => ts.isVariableStatement(statement)
					&& statement.declarationList.declarations.some(declaration => declaration.name.getText(file) === 'request'
						&& declaration.initializer?.getText(file) === 'maxLoanRequest.current')), 'Max loan effect');
			return call.arguments[0].body.getText(file).slice(1, -1);
		},
		maxCollateralClick() {
			const button = one(node => ts.isJsxOpeningElement(node) && node.tagName.getText(file) === 'button'
				&& node.attributes.properties.some(attribute => ts.isJsxAttribute(attribute)
					&& attribute.name.getText(file) === 'aria-label'
					&& attribute.initializer?.text === 'Use maximum SPY collateral'), 'SPY Max button');
			const click = button.attributes.properties.find(attribute => attribute.name?.getText(file) === 'onClick');
			assert.ok(click?.initializer?.expression?.body, 'SPY Max must have a click handler');
			return click.initializer.expression.body.getText(file).slice(1, -1);
		},
	};
}

export function executeLoanControl(body, scope) {
	const { outputText } = ts.transpileModule(body, { compilerOptions: { target: ts.ScriptTarget.ES2022 } });
	return new Function(...Object.keys(scope), outputText)(...Object.values(scope));
}
