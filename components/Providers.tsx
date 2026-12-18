'use client';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import posthog from 'posthog-js';
import { PostHogProvider } from 'posthog-js/react';
import { useState, type ReactNode } from 'react';
import { WalletProvider } from './wallet/wallet-provider';
import { UiAnalytics } from './ui-analytics';
import type { FlorinMarkets } from '../lib/florin-markets';
import { QUERY_KEY } from '../lib/use-florin-markets';

// Top-level client provider stack: PostHog + react-query + the wallet bridge
// (Reown or an injected browser provider).
export function Providers({ children, initialMarkets }: { children: ReactNode; initialMarkets: FlorinMarkets }) {
  const [queryClient] = useState(() => {
    const client = new QueryClient({
      defaultOptions: { queries: { staleTime: 30_000 } },
    });
    // Seed before any child can initialize this shared query with empty data.
    // The browser starts with the same snapshot, then refreshes on mount.
    client.setQueryData(QUERY_KEY, initialMarkets);
    return client;
  });
  return (
    <PostHogProvider client={posthog}>
      <QueryClientProvider client={queryClient}>
        <WalletProvider><UiAnalytics />{children}</WalletProvider>
      </QueryClientProvider>
    </PostHogProvider>
  );
}
