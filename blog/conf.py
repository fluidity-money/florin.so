"""Standalone editorial blog; deliberately separate from the developer docs."""

from datetime import date
import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

project = 'Florin Field Guide'
copyright = '2026, Florin'
author = 'Florin'
extensions = ['covers', 'seo', 'rss']
html_baseurl = os.environ.get('BLOG_BASE_URL', 'https://blog.florin.so/').rstrip('/') + '/'
templates_path = ['_templates']
exclude_patterns = ['_build', '_includes', 'README.rst', 'Thumbs.db', '.DS_Store']
# Articles may exist before they are added to the published navigation.
suppress_warnings = ['toc.not_included']
html_theme = 'basic'
html_static_path = ['_static']
html_title = 'Florin Field Guide'
html_use_index = False
html_copy_source = False
html_show_sourcelink = False
html_permalinks = False

# Shared card and article metadata. Article bodies remain ordinary reST files.
# Set 'updated': date(...) when an article receives a substantive update.
# Without it, sitemap lastmod and structured dateModified use 'published'.
# Monthly changefreq is a crawl hint, not an automatically advanced update date.
posts = [
	{
		'slug': 'articles/how-can-i-get-stocks-on-robinhood-chain',
		'visible': True,
		'title': 'How to buy tokenised stocks on Robinhood Chain',
		'description': 'Walk through a $50 AAPL swap in Robinhood Wallet, compare two quotes and see how to buy SPY on Uniswap.',
		'category': 'DeFi essentials',
		'tags': ['defi', 'robinhood-chain', 'risk'],
		'reading_time': '4 min read',
		'cover_style': 'chain',
		'published': date(2026, 12, 23),
	},
	{
		'slug': 'articles/whats-on-robinhood-chain',
		'visible': True,
		'title': 'What is being built on Robinhood Chain?',
		'description': 'How Robinhood Chain has grown since it went live, and the lending markets, exchanges and launchpads people are using on it.',
		'category': 'Ecosystem',
		'tags': ['defi', 'robinhood-chain'],
		'reading_time': '4 min read',
		'cover_style': 'chain',
		'published': date(2026, 12, 16),
	},
	{
		'slug': 'articles/borrowing-without-selling',
		'visible': True,
		'title': 'Borrowing without selling: a guide to collateral in DeFi',
		'description': 'How borrowing against an asset works, how far prices can fall before you are liquidated, and why your interest rate matters.',
		'category': 'Borrowing',
		'tags': ['defi', 'borrowing', 'collateral', 'risk'],
		'reading_time': '3 min read',
		'published': date(2026, 12, 15),
	},
	{
		'slug': 'articles/where-defi-yield-comes-from',
		'visible': True,
		'title': 'Where does DeFi yield actually come from?',
		'description': 'Interest, trading fees, rewards and liquidations each pay you for something different. Here is who pays, and what can go wrong.',
		'category': 'DeFi essentials',
		'tags': ['defi', 'yield', 'risk'],
		'reading_time': '3 min read',
		'published': date(2026, 12, 15),
	},
]
tags = {
	'defi': {'title': 'DeFi', 'description': 'Understand decentralized finance, from borrowing against assets to the sources of yield.'},
	'borrowing': {'title': 'Borrowing', 'description': 'How decentralized borrowing works, and what to consider before taking on debt.'},
	'collateral': {'title': 'Collateral', 'description': 'Learn how collateral backs loans and why its value matters.'},
	'yield': {'title': 'Yield', 'description': 'Follow the sources of DeFi returns, including fees, interest and token incentives.'},
	'robinhood-chain': {'title': 'Robinhood Chain', 'description': 'What is happening on Robinhood Chain, and the projects being built on it.'},
	'risk': {'title': 'Risk', 'description': 'Explore liquidation, changing rates and the risks behind DeFi strategies.'},
}
# Hidden posts stay accessible by URL but are omitted from listings and the sitemap.
html_context = {'all_posts': posts, 'posts': [post for post in posts if post['visible']], 'tags': tags}
