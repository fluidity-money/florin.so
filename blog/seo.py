"""Tag archives, canonical metadata, sitemap and raster social covers."""
from html import escape as html_escape
import json
from pathlib import Path
import re
import shutil
from tempfile import TemporaryDirectory
from urllib.parse import urlparse
from xml.sax.saxutils import escape

from playwright.sync_api import sync_playwright


def tag_pages(app):
	posts = app.config.html_context['posts']
	for slug, tag in app.config.html_context['tags'].items():
		if not re.fullmatch(r'[a-z0-9]+(?:-[a-z0-9]+)*', slug):
			raise ValueError(f'Invalid tag slug: {slug}')
		tag_posts = [post for post in posts if slug in post['tags']]
		if tag_posts:
			yield f'tags/{slug}', {'title': tag['title'], 'tag': tag, 'tag_posts': tag_posts}, 'layout.html'


def active_tags(app):
	posts = app.config.html_context['posts']
	tags = app.config.html_context['tags']
	for post in posts:
		unknown = set(post['tags']) - tags.keys()
		if unknown:
			raise ValueError(f'Unknown tags: {unknown}')
	return {slug: tag for slug, tag in tags.items() if any(slug in post['tags'] for post in posts)}


def page_metadata(app, pagename, templatename, context, doctree):
	base = app.config.html_baseurl
	if urlparse(base).scheme != 'https' or not urlparse(base).netloc:
		raise ValueError('BLOG_BASE_URL must be an absolute HTTPS URL')
	posts = app.config.html_context['all_posts']
	post = next((post for post in posts if post['slug'] == pagename), None)
	canonical = base + ('' if pagename == 'index' else app.builder.get_target_uri(pagename))
	context['active_tags'] = active_tags(app)
	context['canonical_url'] = canonical
	context['page_description'] = (post or context.get('tag', {})).get('description', 'Learn how DeFi works, and how to use it. Ideas, perspectives, and practical guides from the Florin team.')
	context['social_image'] = base + '_static/social/' + (Path(post['slug']).name if post else 'index') + '.png'
	schema = {
		'@context': 'https://schema.org',
		'@type': 'BlogPosting' if post else 'CollectionPage',
		'headline': post['title'] if post else context.get('title', 'Florin Field Guide'),
		'url': canonical,
		'description': context['page_description'],
		'image': context['social_image'],
		'publisher': {'@type': 'Organization', 'name': 'Florin', 'url': 'https://florin.so'},
	}
	if post:
		schema.update(
			datePublished=post['published'].isoformat(),
			dateModified=post.get('updated', post['published']).isoformat(),
			inLanguage='en',
			articleSection=post['category'],
		)
		schema.update(author={'@type': 'Organization', 'name': 'Florin', 'url': 'https://florin.so'}, mainEntityOfPage=canonical, keywords=[app.config.html_context['tags'][tag]['title'] for tag in post['tags']])
	context['structured_data'] = json.dumps(schema).replace('<', r'\u003c')


def render_images(app, posts):
	out = Path(app.outdir)
	destination = out / '_static/social'
	destination.mkdir(parents=True, exist_ok=True)
	with sync_playwright() as playwright, TemporaryDirectory(dir=out) as temporary:
		browser = playwright.chromium.launch(executable_path=shutil.which('chromium'), args=['--no-sandbox', '--allow-file-access-from-files'])
		page = browser.new_page(viewport={'width': 1200, 'height': 630}, device_scale_factor=1, color_scheme='light')
		for post in posts:
			cover = app.builder.templates.render('cover.html', {'post': post})
			html = '<html><head><meta charset="utf-8"><link rel="stylesheet" href="' + (out / '_static/journal.css').as_uri() + '"><style>body{margin:0}.cover{width:1200px;height:630px;aspect-ratio:auto;border-radius:0;padding:60px}.cover-title{font-size:70px;font-weight:700}.cover-top{font-size:24px}.cover-top>span:first-child{font-size:32px}.cover-brand .brand-mark{width:30px;height:36px}</style></head><body>' + cover + '</body></html>'
			file = Path(temporary) / 'cover.html'
			file.write_text(html)
			page.goto(file.as_uri())
			page.evaluate('document.fonts.ready')
			page.locator('.cover').screenshot(path=str(destination / (Path(post['slug']).name + '.png')))
		browser.close()


def sitemap_entry(name, url, posts):
	"""Use editorial dates, never build times, for article and archive freshness."""
	post = next((post for post in posts if post['slug'] == name), None)
	metadata = ''
	if name == 'index' or name.startswith('tags/'):
		archive_posts = posts if name == 'index' else [post for post in posts if name.removeprefix('tags/') in post['tags']]
		modified = max((post.get('updated', post['published']) for post in archive_posts), default=None)
		if modified is not None:
			metadata = '<lastmod>' + modified.isoformat() + '</lastmod>'
		metadata += '<changefreq>weekly</changefreq>'
	if post:
		modified = post.get('updated', post['published'])
		if modified < post['published']:
			raise ValueError(f'Updated date precedes publication: {name}')
		metadata = '<lastmod>' + modified.isoformat() + '</lastmod><changefreq>monthly</changefreq>'
	return '<url><loc>' + escape(url) + '</loc>' + metadata + '</url>'


def finish(app, exception):
	if exception is not None or app.builder.format != 'html':
		return
	posts = app.config.html_context['posts']
	generic = {'slug': 'index', 'title': 'Learn how DeFi works, and how to use it.', 'category': 'Florin Field Guide', 'cover': 'borrow', 'cover_seed': 0}
	render_images(app, [*app.config.html_context['all_posts'], generic])
	pages = ['index', *[post['slug'] for post in posts], *[f'tags/{slug}' for slug in app.config.html_context['tags'] if any(slug in post['tags'] for post in posts)]]
	base = app.config.html_baseurl
	urls = [base + ('' if name == 'index' else app.builder.get_target_uri(name)) for name in pages]
	# Keep previously published .html URLs working after switching to dirhtml.
	if app.builder.name == 'dirhtml':
		for name, url in zip(pages, urls):
			if name == 'index':
				continue
			target = html_escape(url, quote=True)
			Path(app.outdir, name + '.html').write_text(
				'<!doctype html><html lang="en"><head><meta charset="utf-8">'
				'<meta http-equiv="refresh" content="0;url=' + target + '">'
				'<link rel="canonical" href="' + target + '"><title>Page moved</title>'
				'</head><body><a href="' + target + '">Continue to page</a></body></html>'
			)
	Path(app.outdir, 'sitemap.xml').write_text('<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">' + ''.join(sitemap_entry(name, url, posts) for name, url in zip(pages, urls)) + '</urlset>')
	Path(app.outdir, 'robots.txt').write_text('User-agent: *\nAllow: /\nSitemap: ' + base + 'sitemap.xml\n')


def setup(app):
	app.connect('html-collect-pages', tag_pages)
	app.connect('html-page-context', page_metadata)
	app.connect('build-finished', finish)
	return {'version': '1.0', 'parallel_read_safe': True}
