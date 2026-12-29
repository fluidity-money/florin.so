'use client';
// This module is only imported after idle time or explicit wallet intent.
import { memo, useEffect, useMemo } from 'react';
import {
  AppKitProvider, useAppKitAccount, useAppKit, useAppKitProvider,
  useAppKitTheme, useDisconnect, useAppKitNetworkCore,
} from '@reown/appkit/react';
import { WagmiAdapter } from '@reown/appkit-adapter-wagmi';
import { robinhoodTestnet } from '@reown/appkit/networks';
import type { EIP1193Provider } from 'viem';
import type { Wallet } from './wallet';
import { useThemeMode } from '../../lib/theme-mode';

export interface WalletBackendProps {
  projectId: string;
  publish(wallet: Wallet): void;
}

function WalletBridge({ publish }: Pick<WalletBackendProps, 'publish'>) {
  const { setThemeMode } = useAppKitTheme();
  const themeMode = useThemeMode();
  useEffect(() => { setThemeMode(themeMode); }, [themeMode, setThemeMode]);
  const account = useAppKitAccount();
  const { open } = useAppKit();
  const { disconnect } = useDisconnect();
  const { walletProvider } = useAppKitProvider<EIP1193Provider>('eip155');
  const { caipNetwork } = useAppKitNetworkCore();
  useEffect(() => {
    const address = account.address ?? null;
    publish({
      connected: account.isConnected,
      address,
      short: address ? `${address.slice(0, 6)}…${address.slice(-4)}` : null,
      kind: 'reown',
      mock: false,
      provider: walletProvider ?? null,
      chainId: caipNetwork?.id,
      chainName: caipNetwork?.name,
      onExpectedChain: caipNetwork?.id === robinhoodTestnet.id,
      connect: async () => { await open({ view: 'Connect' }); },
      openAccount: async () => { await open({ view: 'Account' }); },
      disconnect: () => disconnect(),
    });
  }, [account.address, account.isConnected, walletProvider, caipNetwork?.id, caipNetwork?.name, open, disconnect, publish]);
  return null;
}

function WalletBackend({ projectId, publish }: WalletBackendProps) {
  const adapter = useMemo(
    () => new WagmiAdapter({ projectId, networks: [robinhoodTestnet] }),
    [projectId],
  );
  return (
    <AppKitProvider
      projectId={projectId}
      adapters={[adapter]}
      networks={[robinhoodTestnet]}
      defaultNetwork={robinhoodTestnet}
      features={{ socials: false, email: false }}
      // A restored wrong chain must not trap readers in Reown's non-dismissable
      // network sheet. Transaction guards still require the expected chain.
      allowUnsupportedChain
      metadata={{
        name: 'Florin',
        description: 'Mint FUSD by borrowing against SPY',
        url: process.env.NEXT_PUBLIC_SITE_URL ?? 'http://localhost:3000',
        icons: [],
      }}
    >
      <WalletBridge publish={publish} />
    </AppKitProvider>
  );
}

// AppKit returns fresh action functions each render. Parent snapshot updates
// must not rerender the backend and trigger an endless publish/render cycle.
export default memo(WalletBackend);
