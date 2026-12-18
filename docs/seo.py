"""Per-page SEO titles and automatically generated crawler discovery files."""

from datetime import date
from html import escape
from pathlib import Path
from urllib.parse import urljoin
from xml.etree import ElementTree

from docutils import nodes


def page_context(app, pagename, templatename, context, doctree):
	metadata = app.env.metadata.get(pagename, {})
	if metadata.get('seo-title'):
		context['title'] = metadata['seo-title']


def is_indexable(app, docname):
	metadata = app.env.metadata.get(docname, {})
	if 'noindex' in metadata.get('robots', '').lower():
		return False
	if docname.startswith('faq/'):
		# Metadata is not answer content. Publish a stub only after its section
		# contains something besides the question heading.
		sections = app.env.get_doctree(docname).findall(nodes.section)
		return any(len(section.children) > 1 for section in sections)
	return True


def build_sitemap(app, exception):
	if exception is not None or app.builder.format != 'html':
		return
	base = app.config.html_baseurl.rstrip('/') + '/'
	if not base.startswith(('https://', 'http://')):
		raise ValueError('Sitemap generation requires an absolute html_baseurl')
	namespace = 'http://www.sitemaps.org/schemas/sitemap/0.9'
	ElementTree.register_namespace('', namespace)
	root = ElementTree.Element(f'{{{namespace}}}urlset')
	for docname in sorted(app.env.found_docs):
		if is_indexable(app, docname):
			entry = ElementTree.SubElement(root, f'{{{namespace}}}url')
			location = ElementTree.SubElement(entry, f'{{{namespace}}}loc')
			location.text = urljoin(base, app.builder.get_target_uri(docname))
			updated = app.env.metadata.get(docname, {}).get('last-updated')
			if updated:
				try:
					if date.fromisoformat(updated).isoformat() != updated:
						raise ValueError('Noncanonical date')
				except ValueError as error:
					raise ValueError(f'{docname}: last-updated must be a valid YYYY-MM-DD date') from error
				ElementTree.SubElement(entry, f'{{{namespace}}}lastmod').text = updated
			frequency = ElementTree.SubElement(entry, f'{{{namespace}}}changefreq')
			frequency.text = 'weekly' if docname in {'index', 'faq'} or docname.startswith('faq/') else 'monthly'
	output = Path(app.outdir)
	# Preserve old published URLs without using them in navigation or the sitemap.
	if app.builder.name == 'dirhtml':
		for name in sorted(app.env.found_docs | {'search', 'genindex'}):
			if name == 'index':
				continue
			target = escape(urljoin(base, app.builder.get_target_uri(name)), quote=True)
			(output / (name + '.html')).write_text(
				'<!doctype html><html lang="en"><head><meta charset="utf-8">'
				'<meta http-equiv="refresh" content="0;url=' + target + '">'
				'<link rel="canonical" href="' + target + '"><title>Page moved</title>'
				'</head><body><a href="' + target + '">Continue to page</a></body></html>',
				encoding='utf-8',
			)
	ElementTree.ElementTree(root).write(output / 'sitemap.xml', encoding='utf-8', xml_declaration=True)
	(output / 'robots.txt').write_text(
		f'User-agent: *\nAllow: /\n\nSitemap: {base}sitemap.xml\n', encoding='utf-8'
	)


def setup(app):
	app.connect('html-page-context', page_context)
	app.connect('build-finished', build_sitemap)
	return {'parallel_read_safe': True, 'parallel_write_safe': True}
