"""RSS output regressions: python -m unittest test_rss."""
from datetime import date
from pathlib import Path
from tempfile import TemporaryDirectory
from types import SimpleNamespace
import unittest
from xml.etree import ElementTree as ET

from rss import ATOM, write_feed


class FeedTest(unittest.TestCase):
	def test_feed(self):
		old = dict(slug='articles/old', title='Old', description='Older summary', published=date(2026, 12, 15))
		new = dict(slug='articles/new', title='Stocks & DeFi', description='Read <more> & learn', published=date(2026, 12, 16))
		hidden = dict(old, slug='articles/hidden')
		for suffix in ('/', '.html'):
			with self.subTest(suffix=suffix), TemporaryDirectory() as out:
				app = SimpleNamespace(
					outdir=out,
					config=SimpleNamespace(html_baseurl='https://example.com/blog/', html_title='Field Guide', html_context={'posts': [old, new], 'all_posts': [old, new, hidden]}),
					builder=SimpleNamespace(format='html', get_target_uri=lambda slug: slug + suffix),
				)
				write_feed(app, None)
				root = ET.parse(Path(out, 'rss.xml')).getroot()
				self.assertEqual(root.attrib, {'version': '2.0'})
				channel = root.find('channel')
				self.assertEqual(channel.findtext('title'), 'Field Guide')
				self.assertEqual(channel.find(f'{{{ATOM}}}link').get('href'), 'https://example.com/blog/rss.xml')
				items = channel.findall('item')
				self.assertEqual([item.findtext('title') for item in items], ['Stocks & DeFi', 'Old'])
				self.assertEqual(items[0].findtext('description'), new['description'])
				self.assertEqual(items[0].findtext('pubDate'), 'Wed, 16 Dec 2026 00:00:00 GMT')
				url = 'https://example.com/blog/articles/new' + suffix
				self.assertEqual(items[0].findtext('link'), url)
				self.assertEqual(items[0].findtext('guid'), url)
				self.assertEqual(items[0].find('guid').get('isPermaLink'), 'true')
				original = Path(out, 'rss.xml').read_bytes()
				write_feed(app, None)
				self.assertEqual(Path(out, 'rss.xml').read_bytes(), original)
				app.config.html_context['posts'] = []
				write_feed(app, None)
				self.assertEqual(ET.parse(Path(out, 'rss.xml')).findall('channel/item'), [])

	def test_skips_failed_or_non_html_build(self):
		with TemporaryDirectory() as out:
			app = SimpleNamespace(outdir=out, builder=SimpleNamespace(format='html'))
			write_feed(app, RuntimeError('failed build'))
			app.builder.format = 'latex'
			write_feed(app, None)
			self.assertFalse(Path(out, 'rss.xml').exists())


if __name__ == '__main__':
	unittest.main()
