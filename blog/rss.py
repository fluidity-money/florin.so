"""RSS summaries for the published Field Guide articles."""
from datetime import datetime, time, timezone
from email.utils import format_datetime
from pathlib import Path
from xml.etree import ElementTree as ET


ATOM = 'http://www.w3.org/2005/Atom'
ET.register_namespace('atom', ATOM)


def write_feed(app, exception):
	if exception is not None or app.builder.format != 'html':
		return
	base = app.config.html_baseurl
	posts = app.config.html_context['posts']
	root = ET.Element('rss', version='2.0')
	channel = ET.SubElement(root, 'channel')
	ET.SubElement(channel, 'title').text = app.config.html_title
	ET.SubElement(channel, 'link').text = base
	ET.SubElement(channel, 'description').text = 'Ideas, perspectives, and practical guides from the Florin team.'
	ET.SubElement(channel, 'language').text = 'en'
	ET.SubElement(channel, f'{{{ATOM}}}link', href=base + 'rss.xml', rel='self', type='application/rss+xml')
	for post in sorted(posts, key=lambda post: post['published'], reverse=True):
		url = base + app.builder.get_target_uri(post['slug'])
		item = ET.SubElement(channel, 'item')
		ET.SubElement(item, 'title').text = post['title']
		ET.SubElement(item, 'link').text = url
		ET.SubElement(item, 'guid', isPermaLink='true').text = url
		ET.SubElement(item, 'description').text = post['description']
		published = datetime.combine(post['published'], time.min, tzinfo=timezone.utc)
		ET.SubElement(item, 'pubDate').text = format_datetime(published, usegmt=True)
	ET.ElementTree(root).write(Path(app.outdir, 'rss.xml'), encoding='utf-8', xml_declaration=True)


def setup(app):
	app.connect('build-finished', write_feed)
	return {'version': '1.0', 'parallel_read_safe': True}
