import json
from pathlib import Path
import tempfile
import unittest

from deploy_docs import deploy


ENV = {
	'BUNNY_STORAGE_HOST': 'storage.bunnycdn.com',
	'BUNNY_STORAGE_ZONE': 'florin-docs',
	'BUNNY_STORAGE_ACCESS_KEY': 'storage-test-key',
	'BUNNY_DOCS_PULL_ZONE_ID': '123',
	'BUNNY_API_KEY': 'account-test-key',
}


class DeploymentTests(unittest.TestCase):
	def setUp(self):
		self.temp = tempfile.TemporaryDirectory()
		self.addCleanup(self.temp.cleanup)
		self.root = Path(self.temp.name)
		(self.root / 'index.html').write_text('<h1>Docs</h1>')
		(self.root / 'font file.woff2').write_bytes(b'\x00\xff\x01')
		self.calls = []
		self.failure = None
		self.storage_name = 'florin-docs'
		self.base = 'https://storage.bunnycdn.com/florin-docs/'
		self.remote = {self.base + 'old directory/old.html': b'keep', self.base + 'index.html': b'old'}

	def send(self, method, url, key, data=None):
		self.calls.append((method, url, key, data))
		if method == self.failure:
			raise RuntimeError('Simulated failure')
		if '/pullzone/' in url and method == 'GET':
			return b'{"StorageZoneId": 456}'
		if '/storagezone/' in url:
			return json.dumps({'Name': self.storage_name}).encode()
		if method == 'PUT':
			self.remote[url] = data
		elif method != 'POST':
			raise AssertionError(f'Unexpected request: {method} {url}')
		return b''

	def test_upload_preserves_existing_files_then_purges(self):
		deploy(self.root, ENV, self.send)
		self.assertEqual([call[0] for call in self.calls],
			['GET', 'GET', 'PUT', 'PUT', 'POST'])
		self.assertEqual(self.remote[self.base + 'old directory/old.html'], b'keep')
		self.assertEqual(self.remote[self.base + 'index.html'], (self.root / 'index.html').read_bytes())
		self.assertEqual(self.calls[2][3], b'\x00\xff\x01')
		self.assertTrue(self.calls[2][1].endswith('/font%20file.woff2'))
		self.assertEqual(self.calls[-1][1], 'https://api.bunny.net/pullzone/123/purgeCache')
		self.assertEqual(self.calls[-1][2], ENV['BUNNY_API_KEY'])
		self.assertEqual(self.calls[2][2], ENV['BUNNY_STORAGE_ACCESS_KEY'])

	def test_missing_build_never_contacts_storage(self):
		(self.root / 'index.html').unlink()
		with self.assertRaises(ValueError):
			deploy(self.root, ENV, self.send)
		self.assertEqual(self.calls, [])

	def test_invalid_configuration_never_contacts_storage(self):
		for key, value in [('BUNNY_API_KEY', ''), ('BUNNY_STORAGE_HOST', 'evil.example'),
			('BUNNY_STORAGE_ZONE', '../docs'), ('BUNNY_DOCS_PULL_ZONE_ID', '0')]:
			with self.subTest(key=key), self.assertRaises(ValueError):
				deploy(self.root, {**ENV, key: value}, self.send)
		self.assertEqual(self.calls, [])

	def test_mismatched_zone_never_uploads(self):
		self.storage_name = 'docs'
		with self.assertRaises(ValueError):
			deploy(self.root, ENV, self.send)
		self.assertTrue(all(call[0] == 'GET' for call in self.calls))

	def test_upload_failure_prevents_purge_and_preserves_existing_files(self):
		self.failure = 'PUT'
		before = self.remote.copy()
		with self.assertRaises(RuntimeError):
			deploy(self.root, ENV, self.send)
		self.assertNotIn('POST', [call[0] for call in self.calls])
		self.assertEqual(self.remote, before)

	def test_purge_failure_fails_deployment(self):
		self.failure = 'POST'
		with self.assertRaises(RuntimeError):
			deploy(self.root, ENV, self.send)

	def test_prefixed_upload_preserves_root_files(self):
		deploy(self.root, {**ENV, 'BUNNY_STORAGE_PATH': '/docs path/'}, self.send)
		for method, url, key, data in self.calls:
			if method == 'PUT':
				self.assertIn('/florin-docs/docs%20path/', url)
		self.assertEqual(self.remote[self.base + 'index.html'], b'old')
		self.assertEqual(self.remote[self.base + 'old directory/old.html'], b'keep')

	def test_invalid_prefix_never_contacts_storage(self):
		for prefix in ['../docs', 'docs/../other', 'docs/./other', 'docs\\other']:
			with self.subTest(prefix=prefix), self.assertRaises(ValueError):
				deploy(self.root, {**ENV, 'BUNNY_STORAGE_PATH': prefix}, self.send)
		self.assertEqual(self.calls, [])

	def test_symlink_never_contacts_storage(self):
		(self.root / 'linked.html').symlink_to(self.root / 'index.html')
		with self.assertRaises(ValueError):
			deploy(self.root, ENV, self.send)
		self.assertEqual(self.calls, [])


if __name__ == '__main__':
	unittest.main()
