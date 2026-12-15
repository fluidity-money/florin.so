"""Derive editorial covers from article content during the Sphinx build."""

from hashlib import sha256
import re

from docutils import nodes


def article_cover(document):
	text = document.astext()
	words = re.findall(r"[a-z]+", text.lower())
	borrowing = sum(words.count(word) for word in ('collateral', 'debt', 'liquidation', 'borrow'))
	yielding = sum(words.count(word) for word in ('yield', 'fees', 'rewards', 'interest'))
	digest = sha256(text.encode()).digest()
	return {
		'title': next(document.findall(nodes.title)).astext(),
		'cover': 'borrow' if borrowing > yielding else 'yield',
		'cover_seed': digest[0] % 24,
		'cover_topics': [title.astext() for title in document.findall(nodes.title)][1:4],
	}


def prepare_covers(app, env):
	for post in app.config.html_context['posts']:
		post.update(article_cover(env.get_doctree(post['slug'])))


def setup(app):
	app.connect('env-updated', prepare_covers)
	return {'version': '1.0', 'parallel_read_safe': True}
