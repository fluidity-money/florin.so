"""Sitemap archive freshness regressions: python -m unittest test_seo."""
from datetime import date
import unittest
from xml.etree import ElementTree

from seo import sitemap_entry


class ArchiveDatesTest(unittest.TestCase):
	def test_dates_follow_only_relevant_posts(self):
		posts = [
			{'slug': 'articles/new', 'published': date(2026, 12, 16), 'tags': ['defi']},
			{'slug': 'articles/old', 'published': date(2026, 12, 15), 'tags': ['risk']},
		]
		def lastmod(name):
			return ElementTree.fromstring(sitemap_entry(name, 'https://blog.florin.so/', posts)).findtext('lastmod')

		self.assertEqual(lastmod('index'), '2026-12-16')
		self.assertEqual(lastmod('tags/defi'), '2026-12-16')
		self.assertEqual(lastmod('tags/risk'), '2026-12-15')
		posts[1]['updated'] = date(2026, 12, 17)
		self.assertEqual(lastmod('index'), '2026-12-17')
		self.assertEqual(lastmod('tags/risk'), '2026-12-17')
		self.assertEqual(lastmod('tags/defi'), '2026-12-16')
		self.assertIsNone(lastmod('tags/unused'))
		posts.clear()
		self.assertIsNone(lastmod('index'))


if __name__ == '__main__':
	unittest.main()
