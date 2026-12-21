import type { AnchorHTMLAttributes } from 'react';
import type { FlorinMarkets } from '../../lib/florin-markets';
import { owner, provider } from './fixture';

const wallet = { address: owner, connected: true, connecting: false, kind: 'fixture', provider,
	connect: async () => {}, disconnect: async () => {} };
export const useWallet = () => wallet;
export const useMarketClosed = () => false;
export const useFlorinMarkets = (initial: FlorinMarkets) => initial;
export const useMarketAction = () => () => () => {};
export const captureEvent = () => {};
export const useFeature = () => false;
export const useAccount = () => ({ createAccountFlorinOpenPosition: () => { throw new Error('Account path not enabled in direct-wallet fixture'); } });
export const Link = (props: AnchorHTMLAttributes<HTMLAnchorElement>) => <a {...props} />;
