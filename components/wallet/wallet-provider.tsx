'use client';
import { Component, useCallback, useEffect, useRef, useState } from 'react';
import type { ComponentType, ReactNode } from 'react';
import type { EIP1193Provider } from 'viem';
import { NULL_WALLET, WalletContext } from './wallet';
import type { Wallet } from './wallet';
import type { WalletBackendProps } from './wallet-backend';
import { setSnitchWallet } from '../../lib/snitch';

const PROJECT_ID = (process.env.NEXT_PUBLIC_REOWN_PROJECT_ID ?? '').trim();
const HAS_REOWN = PROJECT_ID.length > 0 && ![
  'YOUR_REOWN_PROJECT_ID', 'REPLACE_ME', 'xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx',
].includes(PROJECT_ID);

type InjectedWindow = Window & { ethereum?: EIP1193Provider };

// Keep local builds functional without a project id; never invent an account.
function InjectedWalletProvider({ children }: { children: ReactNode }) {
  const [address, setAddress] = useState<string | null>(null);
  const [provider, setProvider] = useState<EIP1193Provider | null>(null);
  useEffect(() => {
    const injected = (window as InjectedWindow).ethereum ?? null;
    setProvider(injected);
    if (!injected) return;
    let active = true;
    const setFirstAccount = (accounts: unknown) => {
      if (active) setAddress(Array.isArray(accounts) && typeof accounts[0] === 'string' ? accounts[0] : null);
    };
    void injected.request({ method: 'eth_accounts' }).then(setFirstAccount).catch(() => setFirstAccount([]));
    injected.on?.('accountsChanged', setFirstAccount);
    return () => {
      active = false;
      injected.removeListener?.('accountsChanged', setFirstAccount);
    };
  }, []);
  const wallet: Wallet = {
    connected: address !== null,
    address,
    short: address ? `${address.slice(0, 6)}…${address.slice(-4)}` : null,
    kind: provider ? 'injected' : 'none',
    mock: false,
    provider,
    async connect() {
      if (!provider) throw new Error('No browser wallet found. Install an injected wallet or configure Reown.');
      const accounts = await provider.request({ method: 'eth_requestAccounts' });
      setAddress(Array.isArray(accounts) && typeof accounts[0] === 'string' ? accounts[0] : null);
    },
    async disconnect() {
      try {
        await provider?.request({ method: 'wallet_revokePermissions', params: [{ eth_accounts: {} }] });
      } catch {
        // EIP-2255 is optional; still disconnect local state for this session.
      }
      setAddress(null);
    },
  };
  useEffect(() => { setSnitchWallet(address); }, [address]);
  return <WalletContext.Provider value={wallet}>{children}</WalletContext.Provider>;
}

// SDK failures must not unmount the application (including unsaved form edits).
class BackendBoundary extends Component<{
  children: ReactNode;
  onError(error: Error): void;
}, { failed: boolean }> {
  state = { failed: false };
  static getDerivedStateFromError() { return { failed: true }; }
  componentDidCatch(error: Error) { this.props.onError(error); }
  render() { return this.state.failed ? null : this.props.children; }
}

function LazyWalletProvider({ children }: { children: ReactNode }) {
  const [wallet, setWallet] = useState<Wallet>(NULL_WALLET);
  const [Backend, setBackend] = useState<ComponentType<WalletBackendProps> | null>(null);
  const [connecting, setConnecting] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [attempt, setAttempt] = useState(0);
  const current = useRef<Wallet | null>(null);
  const pending = useRef<{
    promise: Promise<Wallet>;
    resolve(wallet: Wallet): void;
    reject(error: Error): void;
  } | null>(null);
  const connection = useRef<Promise<void> | null>(null);
  const mounted = useRef(true);

  const publish = useCallback((value: Wallet) => {
    if (!mounted.current) return;
    current.current = value;
    setWallet(value);
    pending.current?.resolve(value);
    pending.current = null;
  }, []);
  const failed = useCallback((reason: Error) => {
    current.current = null;
    pending.current?.reject(reason);
    pending.current = null;
    if (mounted.current) {
      setBackend(null);
      setWallet(NULL_WALLET);
      setError('Wallet unavailable. Please try again.');
    }
  }, []);
  const initialize = useCallback((): Promise<Wallet> => {
    if (current.current) return Promise.resolve(current.current);
    if (pending.current) return pending.current.promise;
    let resolve!: (wallet: Wallet) => void;
    let reject!: (error: Error) => void;
    const promise = new Promise<Wallet>((ok, no) => { resolve = ok; reject = no; });
    pending.current = { promise, resolve, reject };
    // A task boundary lets the connection feedback paint before SDK evaluation.
    void new Promise<void>(done => setTimeout(done, 0))
      .then(() => import('./wallet-backend'))
      .then(module => {
        if (!mounted.current) return;
        setAttempt(value => value + 1);
        setBackend(() => module.default);
      }).catch(failed);
    return promise;
  }, [failed]);
  const preload = useCallback(() => { void initialize().catch(() => {}); }, [initialize]);
  const connect = useCallback(() => {
    if (connection.current) return connection.current;
    setConnecting(true);
    setError(null);
    const request = initialize().then(ready => ready.connect()).catch(reason => {
      if (mounted.current) setError('Wallet unavailable. Please try again.');
      throw reason;
    }).finally(() => {
      connection.current = null;
      if (mounted.current) setConnecting(false);
    });
    connection.current = request;
    return request;
  }, [initialize]);

  useEffect(() => {
    mounted.current = true;
    // Give initial controls a head start, then restore existing wallet sessions
    // without requiring a click. Never open a modal as part of idle preload.
    let idle: number | undefined;
    const timer = window.setTimeout(() => {
      if ('requestIdleCallback' in window) idle = window.requestIdleCallback(preload, { timeout: 4000 });
      else preload();
    }, 1500);
    const intent = (event: Event) => {
      if (event.target instanceof Element && event.target.closest('[data-connect-wallet]')) preload();
    };
    document.addEventListener('pointerover', intent, { passive: true });
    document.addEventListener('focusin', intent);
    return () => {
      mounted.current = false;
      window.clearTimeout(timer);
      if (idle !== undefined) window.cancelIdleCallback(idle);
      document.removeEventListener('pointerover', intent);
      document.removeEventListener('focusin', intent);
      pending.current?.reject(new Error('Wallet provider unmounted'));
      pending.current = null;
    };
  }, [preload]);
  useEffect(() => { setSnitchWallet(wallet.connected ? wallet.address : null); }, [wallet.connected, wallet.address]);

  return (
    <WalletContext.Provider value={{ ...wallet, kind: 'reown', connecting, preload, connect }}>
      {children}
      {connecting && <div role="status" aria-live="polite" style={{ position: 'fixed', bottom: 20, right: 20, zIndex: 1000, padding: '12px 16px', background: 'var(--surface, #fff)', color: 'var(--text, #111)', border: '1px solid currentColor', borderRadius: 8 }}>Opening wallet…</div>}
      {error && <div role="alert">{error}</div>}
      <BackendBoundary key={attempt} onError={failed}>
        {Backend && <Backend projectId={PROJECT_ID} publish={publish} />}
      </BackendBoundary>
    </WalletContext.Provider>
  );
}

export function WalletProvider({ children }: { children: ReactNode }) {
  return HAS_REOWN
    ? <LazyWalletProvider>{children}</LazyWalletProvider>
    : <InjectedWalletProvider>{children}</InjectedWalletProvider>;
}
