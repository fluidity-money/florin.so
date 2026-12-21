import { defineConfig } from '@playwright/test';

export default defineConfig({
	testDir: '.',
	testMatch: '**/*.spec.ts',
	fullyParallel: false,
	workers: 1,
	retries: 0,
	timeout: Number(process.env.FC_TIMEOUT_MS ?? 180_000),
	expect: { timeout: 5000 },
	outputDir: '../../test-results/opening-browser',
	reporter: [['list']],
	use: { browserName: 'chromium', headless: true },
	webServer: {
		command: 'npx vite --config tests/browser/vite.config.ts',
		cwd: '../..',
		url: 'http://127.0.0.1:4179',
		reuseExistingServer: false,
		timeout: 90_000,
	},
});
