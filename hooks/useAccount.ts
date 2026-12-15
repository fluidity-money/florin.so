'use client';

import { useCallback } from 'react';
import { robinhoodTestnet } from 'viem/chains';
import type { Address } from 'viem';
import type { CreateFlorinPositionInput, SignMessage } from '../lib/account-actions';
export type { CreateFlorinPositionInput } from '../lib/account-actions';
import { useWallet } from '../components/wallet/wallet';

export async function isCreated(address: string) {
  const { isCreated } = await import('../lib/account-actions');
  return isCreated(address);
}

export async function getSecret(address: string, signMessage: SignMessage) {
  const { getSecret } = await import('../lib/account-actions');
  return getSecret(address, signMessage);
}

export async function checkAndSetSecret(address: string, signMessage: SignMessage) {
  const { checkAndSetSecret } = await import('../lib/account-actions');
  return checkAndSetSecret(address, signMessage);
}

export default function useAccount() {
  const wallet = useWallet();

  const signMessage = useCallback<SignMessage>(async (message) => {
    if (!wallet.address || !wallet.provider) throw new Error('No wallet is connected');
    const { createWalletClient, custom } = await import('viem');
    const client = createWalletClient({
      account: wallet.address as Address,
      chain: robinhoodTestnet,
      transport: custom(wallet.provider),
    });
    return client.signMessage({
      account: wallet.address as Address,
      message,
    });
  }, [wallet.address, wallet.provider]);

  const getSecretForWallet = useCallback(async () => {
    if (!wallet.address) throw new Error('No wallet is connected');
    return getSecret(wallet.address, signMessage);
  }, [signMessage, wallet.address]);

  const requireAccount = useCallback(async () => {
    if (!wallet.address) throw new Error('No wallet is connected');
    const secret = await checkAndSetSecret(wallet.address, signMessage);
    if (!secret) throw new Error('This wallet does not have a Superposition account');
    return { address: wallet.address, secret };
  }, [signMessage, wallet.address]);

  const createAccountFlorinOpenPosition = useCallback(async (input: CreateFlorinPositionInput) => {
    if (!wallet.address) throw new Error('No wallet is connected');
    const actions = await import('../lib/account-actions');
    return actions.createAccountFlorinOpenPosition(wallet.address, signMessage, input);
  }, [signMessage, wallet.address]);

  return {
    address: wallet.address,
    isCreated: wallet.address ? () => isCreated(wallet.address!) : async () => false,
    getSecret: getSecretForWallet,
    requireAccount,
    createAccountFlorinOpenPosition,
  };
}
