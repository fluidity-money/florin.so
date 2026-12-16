import type { Metadata } from 'next';

// Next replaces nested social metadata rather than merging it. Keep each page's
// search and share copy together, including the shared image and account details.
export function pageMetadata(title: string, description: string, canonical?: string): Metadata {
	return {
		title,
		description,
		...(canonical ? { alternates: { canonical } } : {}),
		openGraph: {
			type: 'website',
			siteName: 'Florin',
			title,
			description,
			...(canonical ? { url: canonical } : {}),
			images: [{
				url: '/og-image-v3.jpg',
				width: 1200,
				height: 630,
				alt: 'Put your stocks to work on Florin.',
			}],
		},
		twitter: {
			card: 'summary_large_image',
			site: '@florinprotocol',
			creator: '@florinprotocol',
			title,
			description,
			images: ['/og-image-v3.jpg'],
		},
	};
}
