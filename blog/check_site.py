"""Check a built blog: uv run --with-requirements blog/requirements.txt python blog/check_site.py."""
from datetime import date
import json
from pathlib import Path
import shutil
from urllib.parse import unquote, urlsplit
from xml.etree import ElementTree

from playwright.sync_api import sync_playwright

from conf import posts

ROOT = Path(__file__).parent / '_build/html'
HIDDEN_PATHS = {ROOT / post['slug'] / 'index.html' for post in posts if not post['visible']}


def check_links(page, path):
	for link in page.locator('a[href], link[href], img[src]').evaluate_all('(nodes) => nodes.map(n => n.getAttribute("href") || n.getAttribute("src"))'):
		url = urlsplit(link)
		if url.scheme or url.netloc or not url.path:
			continue
		assert not url.path.endswith('.html'), (path, link)
		target = path.parent / unquote(url.path)
		assert (target / 'index.html').is_file() if target.is_dir() else target.is_file(), (path, link)
		resolved = (target / 'index.html' if target.is_dir() else target).resolve()
		assert resolved not in HIDDEN_PATHS, (path, 'link to hidden article', link)


def check_metadata(page, path):
	assert page.locator('h1:visible').count() == 1, path
	canonical = page.locator('link[rel=canonical]').get_attribute('href')
	assert canonical.startswith('https://'), path
	assert canonical.endswith('/') and '.html' not in canonical, canonical
	assert page.locator('meta[property="og:url"]').get_attribute('content') == canonical
	data = json.loads(page.locator('script[type="application/ld+json"]').text_content())
	assert data['url'] == canonical
	image = page.locator('meta[property="og:image"]').get_attribute('content')
	assert (ROOT / '_static/social' / image.rsplit('/', 1)[1]).exists(), image
	if path == ROOT / 'index.html':
		assert page.locator('.tag-list, a[href*="tags/"]').count() == 0
	if path.parent.parent.name == 'articles':
		assert page.locator('.article-header .cover h1').count() == 1
		assert data['@type'] == 'BlogPosting'
		published = page.locator('.article-header time')
		assert published.count() == 1 and published.is_visible()
		publication_date = date.fromisoformat(published.get_attribute('datetime'))
		post = next(post for post in posts if ROOT / post['slug'] / 'index.html' == path)
		assert data['datePublished'] == publication_date.isoformat() == post['published'].isoformat()
		assert data['dateModified'] == post.get('updated', post['published']).isoformat()
		assert data['inLanguage'] == 'en'
		assert data['articleSection'] == post['category']
		assert published.text_content() == publication_date.strftime('Published %B %-d, %Y')
		assert page.locator('.article-header .tag-list a').count() > 0


def check_layout(page, path, width, mode):
	page.set_viewport_size({'width': width, 'height': 850})
	page.emulate_media(color_scheme=mode)
	page.goto(path.resolve().as_uri())
	page.evaluate('document.fonts.ready')
	assert page.evaluate('document.documentElement.scrollWidth <= innerWidth'), (path, width, mode)
	page.evaluate('scrollTo(0, 600)')
	assert page.locator('.sticky-header').bounding_box()['y'] == 0
	page.evaluate('scrollTo(0, 0)')
	cta = page.locator('.product-cta')
	if path.parent.name == 'borrowing-without-selling':
		assert cta.count() == 1
	for callout in cta.all():
		assert callout.evaluate('(el) => el.tagName === "A"')
		assert callout.get_attribute('href') in ('https://florin.so/open', 'https://florin.so/stability')
		assert callout.locator('a, button').count() == 0
		assert callout.bounding_box()['height'] >= 44
		assert callout.evaluate('(el) => el.scrollWidth <= el.clientWidth')
	cover = page.locator('.cover').first
	assert cover.evaluate('(el) => el.scrollHeight <= el.clientHeight'), (path, width, mode, 'cover overflow')


def main():
	paths = [ROOT / 'index.html', *sorted((ROOT / 'articles').glob('*/index.html')), *sorted((ROOT / 'tags').glob('*/index.html'))]
	assert len(paths) >= 3
	assert HIDDEN_PATHS <= set(paths), 'Missing hidden article pages'
	expected_sitemap = set()
	with sync_playwright() as playwright:
		browser = playwright.chromium.launch(executable_path=shutil.which('chromium'), args=['--no-sandbox', '--allow-file-access-from-files'])
		page = browser.new_page()
		for path in paths:
			page.goto(path.resolve().as_uri())
			check_metadata(page, path)
			if path not in HIDDEN_PATHS:
				expected_sitemap.add(page.locator('link[rel=canonical]').get_attribute('href'))
			check_links(page, path)
			for width in (320, 390, 768, 1440):
				for mode in ('light', 'dark'):
					check_layout(page, path, width, mode)
		page.set_viewport_size({'width': 1440, 'height': 1100})
		page.goto((ROOT / 'articles/borrowing-without-selling/index.html').resolve().as_uri())
		page.screenshot(path='/tmp/florin-blog-header.png')
		for image in (ROOT / '_static/social').glob('*.png'):
			page.goto(image.resolve().as_uri())
			assert page.locator('img').evaluate('(img) => img.naturalWidth === 1200 && img.naturalHeight === 630')
		browser.close()
	sitemap = ElementTree.parse(ROOT / 'sitemap.xml').getroot()
	assert {url.find('{*}loc').text for url in sitemap} == expected_sitemap
	for url in sitemap:
		post = next((post for post in posts if url.find('{*}loc').text.endswith('/' + post['slug'] + '/')), None)
		if post:
			assert url.find('{*}changefreq').text == 'monthly'
			assert url.find('{*}lastmod').text == post.get('updated', post['published']).isoformat()
		else:
			path = urlsplit(url.find('{*}loc').text).path.strip('/')
			archive_posts = [post for post in posts if post['visible'] and (not path or path.removeprefix('tags/') in post['tags'])]
			expected_date = max((post.get('updated', post['published']) for post in archive_posts), default=None)
			if expected_date is None:
				assert url.find('{*}lastmod') is None
			else:
				assert url.find('{*}lastmod').text == expected_date.isoformat()
			assert url.find('{*}changefreq').text == 'weekly'
	print('PASS: all pages, local links, metadata, share image dimensions, sitemap, sticky header, and mobile/desktop light/dark layouts')


if __name__ == '__main__':
	main()
