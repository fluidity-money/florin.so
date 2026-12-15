"""Standalone editorial blog; deliberately separate from the developer docs."""

import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

project = 'Florin Field Guide'
copyright = '2026, Florin'
author = 'Florin'
extensions = ['covers', 'seo']
html_baseurl = os.environ.get('BLOG_BASE_URL', 'https://blog.florin.so/').rstrip('/') + '/'
templates_path = ['_templates']
exclude_patterns = ['_build', '_includes', 'README.rst', 'Thumbs.db', '.DS_Store']
html_theme = 'basic'
html_static_path = ['_static']
html_title = 'Florin Field Guide'
html_use_index = False
html_copy_source = False
html_show_sourcelink = False
html_permalinks = False

# Shared card and article metadata. Article bodies remain ordinary reST files.
posts = [
	{
		'slug': 'articles/borrowing-without-selling',
		'title': 'Borrowing without selling: a guide to collateral in DeFi',
		'description': 'Your assets can stay invested. Your risk does not stand still. A plain-language look at collateral, borrowing, and the space between them.',
		'category': 'Borrowing',
		'tags': ['defi', 'borrowing', 'collateral', 'risk'],
		'reading_time': '4 min read',
	},
	{
		'slug': 'articles/where-defi-yield-comes-from',
		'title': 'Where does DeFi yield actually come from?',
		'description': 'Behind every yield is someone paying for something. Follow the money before you follow the percentage.',
		'category': 'DeFi essentials',
		'tags': ['defi', 'yield', 'risk'],
		'reading_time': '4 min read',
	},
]
tags = {
	'defi': {'title': 'DeFi', 'description': 'Understand decentralized finance, from borrowing against assets to the sources of yield.'},
	'borrowing': {'title': 'Borrowing', 'description': 'How decentralized borrowing works, and what to consider before taking on debt.'},
	'collateral': {'title': 'Collateral', 'description': 'Learn how collateral backs loans and why its value matters.'},
	'yield': {'title': 'Yield', 'description': 'Follow the sources of DeFi returns, including fees, interest and token incentives.'},
	'risk': {'title': 'Risk', 'description': 'Explore liquidation, changing rates and the risks behind DeFi strategies.'},
}
html_context = {'posts': posts, 'tags': tags}
