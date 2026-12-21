import { defineConfig } from 'vite';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.dirname(fileURLToPath(import.meta.url));
const repo = path.resolve(root, '../..');
const boundaries = path.join(root, 'boundaries.tsx');
const aliases: Record<string, string> = {
	'components/wallet/wallet': 'useWallet',
	'lib/use-florin-markets': 'useFlorinMarkets, useMarketAction',
	'lib/use-market-hours': 'useMarketClosed',
	'lib/analytics': 'captureEvent',
	'hooks/useAccount': 'useAccount as default',
	'hooks/useFeature': 'useFeature as default',
};

export default defineConfig({
	root,
	publicDir: path.join(repo, 'public'),
	// Never read .env files or carry a production RPC/provider into the fixture.
	envDir: false,
	define: { 'process.env': '{}' },
	plugins: [{
		name: 'opening-external-boundaries',
		enforce: 'pre',
		resolveId(source, importer) {
			if (source === 'next/link') return '\0fixture:Link as default';
			if (!importer || !source.startsWith('.')) return;
			const resolved = path.resolve(path.dirname(importer), source).replace(/\.(tsx?|jsx?)$/, '');
			if (resolved === path.join(repo, 'lib/robinhood-client')) return path.join(root, 'fixture.ts');
			for (const [module, exports] of Object.entries(aliases)) {
				if (resolved === path.join(repo, module)) return `\0fixture:${exports}`;
			}
		},
		load(id) {
			if (id.startsWith('\0fixture:')) return `export { ${id.slice('\0fixture:'.length)} } from ${JSON.stringify(boundaries)}`;
		},
	}],
	server: { host: '127.0.0.1', port: 4179, strictPort: true, fs: { allow: [repo] } },
});
