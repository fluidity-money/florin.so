'use client';

import { useQuery } from '@tanstack/react-query';
import { CONTRACTS } from './borrow-contract';
import { readBranchState } from './opening-capacity';
import { robinhoodPublicClient } from './robinhood-client';

// One validated, block-consistent snapshot for safety, price labels and opening.
// Never seed this cache from GraphQL or use it for signing-time validation.
export const branchStateOptions = {
	queryKey: ['branch-state', robinhoodPublicClient.chain.id, CONTRACTS.borrowerOperations, CONTRACTS.spyPriceFeed],
	queryFn: () => readBranchState(robinhoodPublicClient),
	staleTime: 15_000,
	refetchInterval: 15_000,
	retry: false,
};

export function useBranchState() {
	return useQuery(branchStateOptions);
}
