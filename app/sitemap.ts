import type { MetadataRoute } from 'next';

export default function sitemap(): MetadataRoute.Sitemap {
	// Only indexable, canonical product pages; /open consolidates with home.
	const paths = ['/', '/stability', '/leverage'];

	return paths.map((path) => ({ url: `https://florin.so${path}` }));
}
