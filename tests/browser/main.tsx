import React from 'react';
import { createRoot } from 'react-dom/client';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { OpenPositionForm } from '../../components/open-position-form';
import { fixture } from './fixture';
import '../../app/globals.css';

const client = new QueryClient({ defaultOptions: { queries: { retry: false, refetchOnWindowFocus: false } } });
client.getQueryCache().subscribe(() => { fixture.queries = client.isFetching(); });
createRoot(document.getElementById('root')!).render(
	<React.StrictMode>
		<QueryClientProvider client={client}>
			<OpenPositionForm animateLoanToken={false} showNotes={false} initialMarkets={{
				borrowDetails: [{ collateral: { name: 'SPY' }, avgRatePa: '5%', deposited: '10000', debtIssued: '100000' }], earnRewards: [],
			}} />
		</QueryClientProvider>
	</React.StrictMode>,
);
