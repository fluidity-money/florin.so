import json
from pathlib import Path
import tempfile
import unittest

from deploy_blog import deploy, listing


ENV = {
	'BUNNY_BLOG_STORAGE_HOST': 'storage.bunnycdn.com',
	'BUNNY_BLOG_STORAGE_ZONE': 'florin-blog',
	'BUNNY_BLOG_STORAGE_ACCESS_KEY': 'storage-test-key',
	'BUNNY_BLOG_PULL_ZONE_ID': '123',
	'BUNNY_API_KEY': 'account-test-key',
}


class DeploymentTests(unittest.TestCase):
	def setUp(self):
		self.temp = tempfile.TemporaryDirectory()
		self.addCleanup(self.temp.cleanup)
		self.root = Path(self.temp.name)
		(self.root / 'index.html').write_text('<h1>Blog</h1>')
		(self.root / 'font file.woff2').write_bytes(b'\x00\xff\x01')
		self.calls = []
		self.list_count = 0
		self.failure = None
		self.storage_name = 'florin-blog'
		self.remains = False

	def send(self, method, url, key, data=None):
		self.calls.append((method, url, key, data))
		if method == self.failure:
			raise RuntimeError('Simulated failure')
		if '/pullzone/' in url and method == 'GET':
			return b'{"StorageZoneId": 456}'
		if '/storagezone/' in url:
			return json.dumps({'Name': self.storage_name}).encode()
		if method == 'GET':
			self.list_count += 1
			if self.list_count == 1 or self.remains:
				return b'[{"ObjectName":"old directory","IsDirectory":true},{"ObjectName":"old.html","IsDirectory":false}]'
			return b'[]'
		return b''

	def test_clear_then_upload_then_purge(self):
		deploy(self.root, ENV, self.send)
		self.assertEqual([call[0] for call in self.calls],
			['GET', 'GET', 'GET', 'DELETE', 'DELETE', 'GET', 'PUT', 'PUT', 'POST'])
		self.assertTrue(self.calls[3][1].endswith('/old%20directory/'))
		self.assertEqual(self.calls[6][3], b'\x00\xff\x01')
		self.assertTrue(self.calls[6][1].endswith('/font%20file.woff2'))
		self.assertEqual(self.calls[-1][1], 'https://api.bunny.net/pullzone/123/purgeCache')
		self.assertEqual(self.calls[-1][2], ENV['BUNNY_API_KEY'])
		self.assertEqual(self.calls[3][2], ENV['BUNNY_BLOG_STORAGE_ACCESS_KEY'])

	def test_missing_build_never_contacts_storage(self):
		(self.root / 'index.html').unlink()
		with self.assertRaises(ValueError):
			deploy(self.root, ENV, self.send)
		self.assertEqual(self.calls, [])

	def test_invalid_configuration_never_contacts_storage(self):
		for key, value in [('BUNNY_API_KEY', ''), ('BUNNY_BLOG_STORAGE_HOST', 'evil.example'),
			('BUNNY_BLOG_STORAGE_ZONE', '../docs'), ('BUNNY_BLOG_PULL_ZONE_ID', '0')]:
			with self.subTest(key=key), self.assertRaises(ValueError):
				deploy(self.root, {**ENV, key: value}, self.send)
		self.assertEqual(self.calls, [])

	def test_mismatched_zone_never_deletes(self):
		self.storage_name = 'docs'
		with self.assertRaises(ValueError):
			deploy(self.root, ENV, self.send)
		self.assertTrue(all(call[0] == 'GET' for call in self.calls))

	def test_delete_and_upload_failures_prevent_purge(self):
		for failure in ['DELETE', 'PUT']:
			self.calls = []
			self.list_count = 0
			self.failure = failure
			with self.subTest(failure=failure), self.assertRaises(RuntimeError):
				deploy(self.root, ENV, self.send)
			self.assertNotIn('POST', [call[0] for call in self.calls])

	def test_remaining_files_prevent_upload(self):
		self.remains = True
		with self.assertRaises(RuntimeError):
			deploy(self.root, ENV, self.send)
		self.assertNotIn('PUT', [call[0] for call in self.calls])

	def test_purge_failure_fails_deployment(self):
		self.failure = 'POST'
		with self.assertRaises(RuntimeError):
			deploy(self.root, ENV, self.send)

	def test_unsafe_listing_rejected(self):
		for name in ['..', '.', '/docs', 'sub/file', 'sub\\file', '']:
			with self.subTest(name=name), self.assertRaises(ValueError):
				listing(json.dumps([{'ObjectName': name, 'IsDirectory': True}]))


if __name__ == '__main__':
	unittest.main()
