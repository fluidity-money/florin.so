import { FLORIN_GRAPH_URL, MARKET_QUERY } from './florin-market-query';

// spyPrice is non-null in the new schema, so an oracle resolver failure can
// null the entire response. Preserve the independent market statistics, also
// during rollout to an endpoint that does not expose spyPrice yet.
export async function fetchMarketResponse(options: RequestInit & { next?: { revalidate: number } }) {
	const request = (query: string) => fetch(FLORIN_GRAPH_URL, {
		...options,
		body: JSON.stringify({ query }),
	});
	const response = await request(MARKET_QUERY);
	// gqlgen returns HTTP 422 for unknown fields, not always HTTP 200.
	const payload = await response.clone().json().catch(() => null);
	const priceFailed = Array.isArray(payload?.errors) && payload.errors.some(
		(error: { path?: unknown[]; message?: string }) => error.path?.[0] === 'spyPrice'
			|| error.message?.includes('Cannot query field "spyPrice" on type "Query"'),
	);
	if (!priceFailed) return response;
	return request(MARKET_QUERY.replace('\t\tspyPrice\n', ''));
}
