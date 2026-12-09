import { FLORIN_GRAPH_URL, MARKET_QUERY } from './florin-market-query';

const DISPLAY_FIELDS = ['spyPrice', 'mcr'];
type GraphError = { path?: unknown[]; message?: string };
function failedDisplayField(error: GraphError) {
	return DISPLAY_FIELDS.find(field => error.path?.[0] === field
		|| error.message?.includes(`Cannot query field "${field}" on type "Query"`));
}

// Non-null display fields can null the response. Remove only failing display
// fields during rollout or RPC outages, never mask unrelated GraphQL errors.
export async function fetchMarketResponse(options: RequestInit & { next?: { revalidate: number } }) {
	let query = MARKET_QUERY;
	for (;;) {
		const response = await fetch(FLORIN_GRAPH_URL, { ...options, body: JSON.stringify({ query }) });
		// gqlgen also returns HTTP 422 for unknown fields.
		const payload = await response.clone().json().catch(() => null);
		const errors: GraphError[] = payload?.errors;
		if (!Array.isArray(errors) || !errors.length) return response;
		const fields = errors.map(failedDisplayField);
		if (fields.some(field => !field)) return response;
		let nextQuery = query;
		for (const field of fields) nextQuery = nextQuery.replace(`\t\t${field}\n`, '');
		if (nextQuery === query) return response;
		query = nextQuery;
	}
}
