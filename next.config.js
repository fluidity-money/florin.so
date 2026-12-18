const { execSync } = require('node:child_process');
const { version } = require('./package.json');

// Tag-triggered deployments provide the release tag through GitHub Actions.
// Locally, only use a tag on HEAD; untagged builds show the package version.
function releaseTag() {
	if (process.env.GITHUB_REF_TYPE === 'tag' && process.env.GITHUB_REF_NAME) {
		return process.env.GITHUB_REF_NAME;
	}
	try {
		return execSync('git describe --tags --exact-match HEAD', { stdio: ['ignore', 'pipe', 'ignore'] })
			.toString()
			.trim();
	} catch {
		return '';
	}
}

// Use the checked-out commit's date, never the build machine's current date.
function commitDate() {
	try {
		return execSync('git log -1 --format=%cs HEAD', { stdio: ['ignore', 'pipe', 'ignore'] })
			.toString()
			.trim();
	} catch {
		return '';
	}
}

/** @type {import('next').NextConfig} */
const nextConfig = {
  reactStrictMode: true,
  transpilePackages: ['@reown/appkit', '@reown/appkit-adapter-wagmi'],
  env: {
    NEXT_PUBLIC_APP_VERSION: version,
		NEXT_PUBLIC_RELEASE_TAG: releaseTag(),
		NEXT_PUBLIC_COMMIT_DATE: commitDate(),
  },
  // Multiply was renamed Leverage. Keep old links and posts working.
  async redirects() {
    return [{ source: '/multiply', destination: '/leverage', permanent: true }];
  },
};

module.exports = nextConfig;
