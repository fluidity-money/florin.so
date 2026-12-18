"""Regression tests for manually maintained sitemap dates."""

import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace
from xml.etree import ElementTree

from seo import build_sitemap


class SitemapDatesTest(unittest.TestCase):
	def build_entries(self, metadata):
		with tempfile.TemporaryDirectory() as output:
			app = SimpleNamespace(
				config=SimpleNamespace(html_baseurl='https://docs.florin.so/'),
				builder=SimpleNamespace(format='html', name='html', get_target_uri=lambda name: name + '.html'),
				env=SimpleNamespace(found_docs=set(metadata), metadata=metadata),
				outdir=output,
			)
			build_sitemap(app, None)
			root = ElementTree.parse(Path(output) / 'sitemap.xml')
			ns = {'s': 'http://www.sitemaps.org/schemas/sitemap/0.9'}
			return {
				entry.findtext('s:loc', namespaces=ns): entry.findtext('s:lastmod', namespaces=ns)
				for entry in root.findall('s:url', ns)
			}

	def test_dates_are_per_page_and_missing_dates_are_omitted(self):
		entries = self.build_entries({
			'index': {'last-updated': '2026-12-18'},
			'audits': {'last-updated': '2026-11-03'},
			'undated': {},
			'hidden': {'robots': 'noindex', 'last-updated': '2026-12-18'},
		})
		self.assertEqual(entries, {
			'https://docs.florin.so/index.html': '2026-12-18',
			'https://docs.florin.so/audits.html': '2026-11-03',
			'https://docs.florin.so/undated.html': None,
		})

	def test_invalid_dates_are_rejected(self):
		for value in ['2026-02-30', 'December 18, 2026', '20261218']:
			with self.subTest(value=value):
				with self.assertRaisesRegex(ValueError, 'audits: last-updated must be a valid YYYY-MM-DD date'):
					self.build_entries({'audits': {'last-updated': value}})


if __name__ == '__main__':
	unittest.main()
