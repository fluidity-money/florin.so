Florin Blog
===========

Standalone Sphinx editorial site, separate from the developer documentation.
HTML title cards are derived from article content; the same template is rendered
as 1200×630 PNG images during the build for social previews.

Build and check
---------------

With ``uv`` installed, run ``make html`` from this directory. The Makefile
loads the dependencies in ``requirements.txt`` into an isolated environment and
uses system Chromium, or installs Playwright Chromium when it is absent.
On machines missing browser system libraries, use the ``--with-deps`` command
below once (it may require administrator privileges).

Alternatively, from the repository root::

    uv run --with-requirements blog/requirements.txt python -m playwright install --with-deps chromium
    uv run --with-requirements blog/requirements.txt sphinx-build -E -W --keep-going -b html blog blog/_build/html
    uv run --with-requirements blog/requirements.txt python blog/check_site.py

The renderer uses system Chromium when available, otherwise Playwright's browser.
Chromium is build-only: the deployed site does not require JavaScript or a server.
Do not edit files in ``_build``; they are generated.

Public URL
----------

``BLOG_BASE_URL`` sets the absolute HTTPS public URL, including any path prefix.
It defaults to ``https://blog.florin.so/``. Set the GitHub Actions variable of the
same name if the production URL differs. Canonical URLs, Open Graph images,
JSON-LD and sitemap URLs all use this value. Confirm it before deployment.

Posts and tags
--------------

Write articles in ``articles/`` and add them to the hidden toctree in ``index.rst``.
Register each post in ``conf.py`` with its slug, description, category, reading
 time and tags. The article's reST heading supplies the title during the build.

Tags use stable lowercase slugs, separate from their display labels. For example::

    'tags': ['defi', 'borrowing', 'collateral', 'risk'],

Define each tag in the ``tags`` dictionary in ``conf.py`` with a ``title`` and a
useful topic-specific ``description``. Unknown tags fail the build. Used tags get
archive pages automatically; unused definitions are not linked or published.
A tag named ``collateral`` is linkable at ``tags/collateral.html`` relative to
the blog's public URL. Keep slugs stable when changing labels so existing links
continue to work. Link these pages from relevant product pages or other posts.

Current post assignments:

* Borrowing without selling: DeFi, Borrowing, Collateral, Risk.
* Where does DeFi yield actually come from?: DeFi, Yield, Risk.

SEO
---

The build emits canonical links, unique descriptions, Open Graph/Twitter cards,
BlogPosting/CollectionPage JSON-LD, a sitemap and robots.txt. Search utility pages
are marked noindex. No publication dates, ratings or person credentials are invented.

Before publication, fact-check the example articles, add real authors/reviewers,
publication/update dates and authoritative sources. Financial content especially
benefits from transparent ownership, expert review and clear risk explanations.
Submit ``sitemap.xml`` in Search Console and verify crawler access on the live CDN.
Use a small stable topic taxonomy; tagging alone does not improve rankings.

Deployment configuration is documented in ``DEPLOYMENT.md``.
