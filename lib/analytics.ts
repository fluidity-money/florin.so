'use client';

import posthog from 'posthog-js';
import { captureSnitchEvent, startSnitch } from './snitch';
import { listenForUiEvents } from './ui-analytics';

let analyticsStarted = false;

export function startAnalytics() {
	if (analyticsStarted) return;
	analyticsStarted = true;
	startSnitch();
	startPostHog();
	listenForUiEvents(captureEvent);
	captureEvent('page_viewed', { path: window.location.pathname });
}

type EventProperties = Record<string, string | number | boolean | null | undefined>;

let posthogStarted = false;
let posthogReady = false;
let walletAddress: string | null = null;
let appliedWallet: string | null | undefined;

// Wallet hydration can precede consent/startup. Remember only the latest state;
// do not initialize analytics or load the wallet backend here.
export function setAnalyticsWallet(address: string | null) {
  walletAddress = address?.trim().toLowerCase() || null;
  syncPostHogWallet();
}

function syncPostHogWallet() {
  if (!posthogReady || appliedWallet === walletAddress) return;
  const distinctId = walletAddress ? `wallet:${walletAddress}` : null;
  const previousId = posthog.get_distinct_id();
  // Includes identities restored from persistence, not just this module's state.
  // Never identify B on A's session; reset also clears cached flag properties.
  if (previousId !== distinctId && (posthog.get_property('$user_id') || previousId?.startsWith('wallet:'))) {
    posthog.reset();
  }
  const properties = { wallet_address: walletAddress };
  if (distinctId) posthog.identify(distinctId, properties);
  // Supply an explicit null when anonymous, so no old address can target flags.
  // Reload even for a persisted same-ID identify (SDK deduplication may skip it).
  posthog.setPersonPropertiesForFlags(properties, false);
  posthog.reloadFeatureFlags();
  appliedWallet = walletAddress;
}

export function startPostHog() {
  const posthogKey = process.env.NEXT_PUBLIC_POSTHOG_KEY;

  if (!posthogKey || posthogStarted) return;

  posthog.init(posthogKey, {
    api_host: process.env.NEXT_PUBLIC_POSTHOG_HOST ?? 'https://us.i.posthog.com',
    autocapture: true,
    capture_exceptions: true,
    capture_pageview: 'history_change',
    capture_pageleave: true,
    person_profiles: 'identified_only',
    loaded: () => {
      posthogReady = true;
      syncPostHogWallet();
    },
  });
  posthogStarted = true;
}

export function isPostHogStarted() {
  return posthogStarted;
}

export function captureEvent(event: string, properties: EventProperties = {}) {
	if (!analyticsStarted) return;
	captureSnitchEvent(event, properties);
	if (isPostHogStarted()) posthog.capture(event, properties);
}
