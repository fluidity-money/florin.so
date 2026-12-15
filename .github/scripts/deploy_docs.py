"""Replace the dedicated docs storage zone, then invalidate its CDN cache."""

import json
import os
from pathlib import Path
import re
import sys
import time
from urllib.error import HTTPError, URLError
from urllib.parse import quote
from urllib.request import build_opener, HTTPRedirectHandler, Request


class NoRedirects(HTTPRedirectHandler):
	def redirect_request(self, req, fp, code, msg, headers, newurl):
		return None


def request(method, url, key, data=None):
	"""Bounded retries; never forward credentials through a redirect."""
	opener = build_opener(NoRedirects())
	for attempt in range(4):
		try:
			req = Request(url, data=data, method=method, headers={
				'AccessKey': key,
				'Content-Type': 'application/octet-stream',
			})
			with opener.open(req, timeout=120) as response:
				return response.read()
		except HTTPError as error:
			# A retried DELETE may find the first attempt already succeeded.
			if method == 'DELETE' and error.code == 404:
				return b''
			if error.code not in (408, 429, 500, 502, 503, 504) or attempt == 3:
				raise RuntimeError(f'{method} failed with HTTP {error.code}') from None
		except (URLError, TimeoutError):
			if attempt == 3:
				raise RuntimeError(f'{method} failed: connection error or timeout') from None
		time.sleep(2 ** attempt)


def configuration(env):
	keys = ('BUNNY_STORAGE_HOST', 'BUNNY_STORAGE_ZONE',
		'BUNNY_STORAGE_ACCESS_KEY', 'BUNNY_DOCS_PULL_ZONE_ID', 'BUNNY_API_KEY')
	values = []
	for key in keys:
		value = env.get(key, '')
		if not value or value != value.strip() or '\n' in value or '\r' in value:
			raise ValueError(f'Missing or invalid {key}')
		values.append(value)
	host, zone, storage_key, pull_zone, api_key = values
	if not re.fullmatch(r'([a-z]+\.)?storage\.bunnycdn\.com', host):
		raise ValueError('Invalid Bunny storage hostname')
	if not re.fullmatch(r'[A-Za-z0-9_-]+', zone):
		raise ValueError('Invalid Bunny storage zone')
	if not re.fullmatch(r'[1-9][0-9]*', pull_zone):
		raise ValueError('Invalid Bunny pull zone ID')
	return f'https://{host}/{zone}/', storage_key, pull_zone, api_key


def listing(raw):
	entries = json.loads(raw)
	if not isinstance(entries, list):
		raise ValueError('Expected a Bunny directory listing')
	paths = []
	for entry in entries:
		name = entry['ObjectName']
		if not isinstance(name, str) or name in ('', '.', '..') or '/' in name or '\\' in name:
			raise ValueError('Unsafe object name in storage listing')
		if not isinstance(entry['IsDirectory'], bool):
			raise ValueError('Invalid storage object type')
		paths.append(quote(name, safe='') + ('/' if entry['IsDirectory'] else ''))
	return paths


def deploy(root, env, send=request):
	base, storage_key, pull_zone, api_key = configuration(env)
	if not (root / 'index.html').is_file() or not (root / 'index.html').stat().st_size:
		raise ValueError('Missing or empty built docs index.html; refusing to clear storage')
	prefix = env.get('BUNNY_STORAGE_PATH', '').strip('/')
	if any(part in ('.', '..') for part in prefix.split('/')) or '\\' in prefix:
		raise ValueError('Invalid Bunny storage path')
	files = sorted(path for path in root.rglob('*') if path.is_file())
	# Read every file before deletion so local permission/read failures are harmless.
	payloads = []
	for path in files:
		if path.is_symlink() or any(parent.is_symlink() for parent in path.parents):
			raise ValueError('Symlinks are not allowed in the built docs')
		payloads.append((quote(path.relative_to(root).as_posix(), safe='/'), path.read_bytes()))
	# Verify the account key and that the selected pull zone serves this storage zone.
	zone_info = json.loads(send('GET', f'https://api.bunny.net/pullzone/{pull_zone}', api_key))
	storage_info = json.loads(send('GET', f'https://api.bunny.net/storagezone/{zone_info["StorageZoneId"]}', api_key))
	if storage_info.get('Name') != env['BUNNY_STORAGE_ZONE']:
		raise ValueError('Pull zone does not serve the configured docs storage zone')
	paths = listing(send('GET', base, storage_key))
	print(f'Clearing {len(paths)} root entries from the dedicated docs storage zone', flush=True)
	for path in paths:
		# Bunny recursively deletes directory contents. Never DELETE the zone root.
		send('DELETE', base + path, storage_key)
	if listing(send('GET', base, storage_key)):
		raise RuntimeError('Storage is not empty after deletion; refusing to upload')
	for path, data in payloads:
		remote = quote(prefix, safe='/') + '/' + path if prefix else path
		send('PUT', base + remote, storage_key, data)
	print(f'Uploaded {len(payloads)} files; purging the docs pull zone', flush=True)
	send('POST', f'https://api.bunny.net/pullzone/{pull_zone}/purgeCache', api_key, b'')
	print('Docs upload and cache purge completed', flush=True)


if __name__ == '__main__':
	try:
		deploy(Path('docs/_build/html'), os.environ)
	except (ValueError, KeyError, OSError, RuntimeError) as error:
		print(f'Docs deployment failed: {error}', file=sys.stderr)
		sys.exit(1)
