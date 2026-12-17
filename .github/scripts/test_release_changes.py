"""Release scopes and parent-history baseline; no commits or network needed."""

from pathlib import Path
import runpy
import subprocess
import tempfile
import unittest
from unittest.mock import patch

from release_changes import classify, release_changes


UNCHANGED = {'go': False, 'web': False, 'docs': False, 'blog': False}


class ClassificationTests(unittest.TestCase):
	def test_web_only_skips_static_sites(self):
		for path in ['app/page.tsx', 'public/nested/site.css', 'lib/client.js',
			'package.json', 'package-lock.json', '.github/workflows/warm-web-cache.yml']:
			with self.subTest(path=path):
				self.assertEqual(classify([path]), {**UNCHANGED, 'web': True})

	def test_static_sites_are_independent(self):
		for scope in ['docs', 'blog']:
			for path in [f'{scope}/index.rst', f'{scope}/_static/nested/site.css',
				f'{scope}/_static/nested/site.js', f'{scope}/requirements.txt',
				f'{scope}/package-lock.json', f'{scope}/Makefile', f'{scope}/conf.py',
				f'{scope}/_ext/build.py', f'.github/workflows/deploy-{scope}.yml',
				f'.github/scripts/deploy_{scope}.py', f'.github/scripts/test_deploy_{scope}.py']:
				with self.subTest(path=path):
					self.assertEqual(classify([path]), {**UNCHANGED, scope: True})

	def test_go_only_and_shared_application_files(self):
		self.assertEqual(classify(['cmd/indexer/main.go']), {**UNCHANGED, 'go': True})
		for path in ['lib/abi.json', 'Makefile', '.github/workflows/deploy-vercel.yml']:
			with self.subTest(path=path):
				self.assertEqual(classify([path]), {**UNCHANGED, 'go': True, 'web': True})

	def test_backend_instance_units_and_webhook(self):
		for path in ['florin-graph@.service', 'florin-graph@.socket',
			'florin-ingestor@.service', 'florin-interest@.service',
			'florin-interest@.timer', '.github/workflows/release-webhook.yml']:
			with self.subTest(path=path):
				self.assertEqual(classify([path]), {**UNCHANGED, 'go': True})

	def test_detector_and_its_tests_invalidate_all_scopes(self):
		for path in ['.github/scripts/release_changes.py',
			'.github/scripts/test_release_changes.py', '.github/workflows/release-changes.yml']:
			with self.subTest(path=path):
				self.assertEqual(classify([path]), dict.fromkeys(UNCHANGED, True))

	def test_unchanged_and_unrelated_paths(self):
		self.assertEqual(classify([]), UNCHANGED)
		self.assertEqual(classify(['', 'README.md', 'blogroll.txt']), UNCHANGED)

	def test_mixed_scopes_accumulate(self):
		self.assertEqual(classify(['blog/post.rst', 'docs/index.rst', 'app/page.tsx']),
			{**UNCHANGED, 'blog': True, 'docs': True, 'web': True})


class ReleaseBaselineTests(unittest.TestCase):
	def test_first_release_checks_every_scope_without_diff(self):
		with patch('release_changes.subprocess.run', return_value=subprocess.CompletedProcess(
			[], 128, stdout='')) as describe, patch('release_changes.subprocess.check_output') as diff:
			self.assertEqual(release_changes(), dict.fromkeys(UNCHANGED, True))
			describe.assert_called_once_with(
				['git', 'describe', '--tags', '--match', 'release-*', '--abbrev=0', 'HEAD^'],
				capture_output=True, text=True)
			diff.assert_not_called()

	def test_release_diff_includes_deletions_and_both_rename_sides(self):
		# --no-renames represents a move as old and new paths; no filesystem lookup.
		cases = [
			(b'', UNCHANGED),
			(b'blog/deleted.css\0', {**UNCHANGED, 'blog': True}),
			(b'docs/deleted.js\0', {**UNCHANGED, 'docs': True}),
			(b'blog/old.js\0docs/new.js\0', {**UNCHANGED, 'blog': True, 'docs': True}),
			(b'blog/old.css\0public/new.css\0', {**UNCHANGED, 'blog': True, 'web': True}),
			(b'blog/nested/a\npublic.css\0', {**UNCHANGED, 'blog': True}),
		]
		for raw, expected in cases:
			with self.subTest(raw=raw), patch('release_changes.subprocess.run',
				return_value=subprocess.CompletedProcess([], 0, stdout='release-prior\n')) as describe, \
				patch('release_changes.subprocess.check_output', return_value=raw) as diff:
				self.assertEqual(release_changes(), expected)
				self.assertEqual(describe.call_args.args[0][-1], 'HEAD^')
				diff.assert_called_once_with(['git', 'diff', '--name-only', '--no-renames',
					'-z', 'release-prior', 'HEAD'])

	def test_diff_failure_is_not_an_unchanged_release(self):
		with patch('release_changes.subprocess.run',
			return_value=subprocess.CompletedProcess([], 0, stdout='release-prior\n')), \
			patch('release_changes.subprocess.check_output',
				side_effect=subprocess.CalledProcessError(128, ['git', 'diff'])):
			with self.assertRaises(subprocess.CalledProcessError):
				release_changes()

	def test_cli_emits_all_four_lowercase_outputs(self):
		with tempfile.TemporaryDirectory() as temp:
			output = Path(temp) / 'outputs'
			with patch.dict('os.environ', {'GITHUB_OUTPUT': str(output)}), \
				patch('subprocess.run', return_value=subprocess.CompletedProcess(
					[], 0, stdout='release-prior\n')), \
				patch('subprocess.check_output', return_value=b'blog/post.rst\0'):
				runpy.run_path(str(Path(__file__).with_name('release_changes.py')), run_name='__main__')
			self.assertEqual(output.read_text(), 'go=false\nweb=false\ndocs=false\nblog=true\n')


if __name__ == '__main__':
	unittest.main()
