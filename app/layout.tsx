import type { Metadata } from 'next';
import type { ReactNode } from 'react';
import { SpeedInsights } from '@vercel/speed-insights/next';
import './globals.css';
import { Providers } from '../components/Providers';
import { fetchFlorinMarkets } from '../lib/florin-graph';
import { Header } from '../components/Header';
import { SafetyModeBanner } from '../components/safety-mode-banner';
import { Footer } from '../components/Footer';
import { CookieConsent } from '../components/CookieConsent';
import { themeVars } from '../lib/theme';
import { THEME_INIT_SCRIPT } from '../lib/theme-init';

export const metadata: Metadata = {
  metadataBase: new URL('https://florin.so'),
  title: 'Florin',
  description: 'Borrow USD using SPY on Robinhood',
  alternates: {
    canonical: '/',
  },
  openGraph: {
    type: 'website',
    url: '/',
    siteName: 'Florin',
    title: 'Florin | Never sell a share.',
    description: 'Deposit S&P 500 ETF (SPY) tokens on Robinhood, mint FUSD, and borrow dollars without giving up your position.',
    images: [
      {
        url: '/og-image-v3.jpg',
        width: 1200,
        height: 630,
        alt: 'Put your stocks to work on Florin.',
      },
    ],
  },
  twitter: {
    card: 'summary_large_image',
    site: '@florinprotocol',
    creator: '@florinprotocol',
    title: 'Florin | Never sell a share.',
    description: 'Deposit S&P 500 ETF (SPY) tokens on Robinhood, mint FUSD, and borrow dollars without giving up your position.',
    images: ['/og-image-v3.jpg'],
  },
};

// Light defaults and fonts on <html>; CSS owns the adaptive semantic tokens.
const style = themeVars() as React.CSSProperties;

export default async function RootLayout({
  children,
}: {
  children: ReactNode;
}) {
	const initialMarkets = await fetchFlorinMarkets();
  return (
    <html lang="en" style={style} suppressHydrationWarning>
      <head>
        {/* Sets data-theme before first paint: saved choice, else the device. */}
        <script dangerouslySetInnerHTML={{ __html: THEME_INIT_SCRIPT }} />
      </head>
      <body>
        <Providers initialMarkets={initialMarkets}>
          <Header />
			<SafetyModeBanner />
          <main className="main">{children}</main>
          <Footer />
        </Providers>
        <CookieConsent />
		<SpeedInsights />
      </body>
    </html>
  );
}