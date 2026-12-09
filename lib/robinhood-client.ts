import { createPublicClient, http } from 'viem';
import { robinhoodTestnet } from '@reown/appkit/networks';

export const robinhoodPublicClient = createPublicClient({
  chain: robinhoodTestnet,
  // Coalesce same-block reads in one event-loop turn (calldata cap in bytes).
  // viem simulateContract opts out with batch:false: keep fetchPrice and
  // transaction preflights isolated, including simulations without an account.
  // Sender-dependent raw calls must likewise use account and/or batch:false.
  batch: { multicall: { batchSize: 1024, wait: 0 } },
  transport: http(),
});
