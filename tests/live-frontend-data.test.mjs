import assert from 'node:assert/strict';
import { existsSync, readFileSync } from 'node:fs';
import test from 'node:test';

const read = (path) => readFileSync(new URL(`../${path}`, import.meta.url), 'utf8');

test('home and stability pages use the existing event-backed market query', () => {
  const home = read('app/page.tsx');
  // The home page is the borrow-first landing; its client half reads the live data.
  const hero = read('components/landing/landing.tsx');
  const stabilityPage = read('app/stability/page.tsx');
  const stability = read('components/stability-pool.tsx');

  assert.match(home, /await fetchFlorinMarkets\(\)/);
  assert.match(home, /graphSpyDisplayPrice\(markets.spyPrice\)/);
  assert.doesNotMatch(home, /fetchSpyDisplayPrice/);
  assert.match(home, /initialSpyPrice=\{initialSpyPrice\}/);
  assert.match(hero, /useSpyPrice\(initialSpyPrice\)/);
  assert.doesNotMatch(hero, /priceLive/);
  const serverPrice = read('lib/spy-price-server.ts');
  assert.match(serverPrice, /unstable_cache/);
  assert.match(serverPrice, /revalidate: 30/);
  assert.match(serverPrice, /validatedOraclePrice\(simulation.result\)/);
  const priceHook = read('lib/use-spy-price.ts');
  assert.match(priceHook, /Number\.isFinite\(initialPrice\)/);
  assert.match(priceHook, /live: !query.isError/);
  assert.match(home, /<Landing markets=\{markets\}/);
  assert.doesNotMatch(hero, /mockData|PROTOCOL_STATS/);
  assert.match(hero, /useFlorinMarkets\(markets\)/);
  assert.match(hero, /spyMarket\(live\)/);

  assert.match(stabilityPage, /await fetchFlorinMarkets\(\)/);
  assert.match(stabilityPage, /<StabilityPool initialMarkets=\{/);
  assert.doesNotMatch(stability, /mockData|PROTOCOL_STATS|stabilityPoolApr|ANNUAL_INTEREST_FUSD/);
  assert.match(stability, /rewards\?\.poolSize/);
  // The Earn page shows the graph's Liquity-style 24h and 7 day APRs.
  assert.match(stability, /formatApr\(rewards\?\.apr24hAvg\)/);
  assert.match(stability, /formatApr\(rewards\?\.apr7dAvg\)/);
  assert.doesNotMatch(stability, /usePoolApr/);
  assert.match(stability, /rewards\?\.coverage/);
});

test('collateral balance loads before form engagement whenever a wallet is available', () => {
  const source = read('components/open-position-form.tsx');
  const query = source.match(/const chainState = useQuery\(\{([\s\S]*?)\n[\t ]*\}\);/)?.[1];
  assert.ok(query);
  assert.match(query, /queryKey: \['open-trove-state', account\]/);
  const enabled = query.match(/enabled: (.*),/)?.[1];
  assert.ok(enabled);
  const isEnabled = new Function('account', 'engaged', `return ${enabled};`);
  assert.equal(isEnabled('0x123', false), true);
  assert.equal(isEnabled(null, false), false);
  assert.equal(isEnabled(null, true), false);
  assert.match(query, /refetchInterval: 15_000/);
  assert.match(query, /functionName: 'balanceOf'/);
  assert.doesNotMatch(query, /setSpyStr/);
});

test('collateral Max uses the exact wallet balance and guards unavailable balances', () => {
  const source = read('components/open-position-form.tsx');
  const button = source.match(/<button\s+type="button"\s+className="swap__max"\s+aria-label="Use maximum SPY collateral"[\s\S]*?<\/button>/)?.[0];
  assert.ok(button);
  assert.match(button, /disabled=\{pending \|\| !wallet.connected \|\| !chainState.data \|\| chainState.isError \|\| chainState.data.balance <= 0n\}/);
  assert.match(button, /setSpyStr\(formatUnits\(chainState.data.balance, 18\)\)/);
  assert.match(button, /markFormStarted\('collateral'\)/);
  assert.match(source, /Use maximum SPY collateral[\s\S]*?<\/button>\s*<span className="swap__pill"><Token symbol="SPY"/);
});

test('SPY price and wallet balances come from Robinhood contracts without constants', () => {
  const price = read('lib/use-spy-price.ts') + read('lib/use-branch-state.ts') + read('lib/opening-capacity.ts');
  const balances = read('lib/use-wallet-balances.ts');
  const footer = read('components/Footer.tsx');

  assert.match(price, /CONTRACTS\.spyPriceFeed/);
  assert.match(price, /simulateContract/);
  assert.match(price, /functionName:\s*'fetchPrice'/);
  assert.match(price, /validatedOraclePrice/);
  assert.doesNotMatch(price, /functionName:\s*'lastGoodPrice'/);
  assert.doesNotMatch(price, /SPY_PRICE_USD|mockData|CoinGecko/);
  assert.match(balances, /CONTRACTS\.spyToken/);
  assert.match(balances, /CONTRACTS\.boldToken/);
  assert.match(balances, /functionName:\s*'balanceOf'/);
  assert.match(balances, /setBalances\(\{ \.\.\.EMPTY_BALANCES, loading: true \}\)/);
  assert.match(balances, /setBalances\(\{ \.\.\.EMPTY_BALANCES, error: true \}\)/);
  assert.match(balances, /setInterval\(refresh, 15_000\)/);
  assert.match(footer, /ONCHAIN/);
  assert.doesNotMatch(footer, /COINGECKO|FALLBACK/);
  assert.equal(existsSync(new URL('../lib/mockData.ts', import.meta.url)), false);
  assert.equal(existsSync(new URL('../app/api/spy-price/route.ts', import.meta.url)), false);
});

test('position screen submits every supported borrower operation onchain', () => {
  const manage = read('components/manage-position.tsx');
  const stability = read('components/stability-pool.tsx');

  assert.match(manage, /queryKey:\s*\['manage-position-state', account\]/);
  assert.match(manage, /functionName:\s*'fetchPrice'/);
  assert.match(manage, /validatedOraclePrice/);
  assert.doesNotMatch(manage, /functionName:\s*'lastGoodPrice'/);
  assert.doesNotMatch(manage, /MOCK_WALLET|queueAhead|RATE_BOOK_TOTAL|AVG_RATE/);
  assert.doesNotMatch(manage, /setCollateral\(nextCollateral\)|setDebt\(nextDebt\)|setHasClosed\(true\)/);
  assert.doesNotMatch(manage, /Position transactions coming soon/);
  // Deposit, withdraw, borrow and repay all go through one adjustTrove, like Liquity.
  assert.match(manage, /functionName:\s*'adjustTrove'/);
  assert.match(manage, /functionName:\s*'adjustTroveInterestRate'/);
  assert.match(manage, /functionName:\s*'closeTrove'/);
  assert.match(manage, /functionName:\s*'approve'/);
  assert.match(manage, /predictAdjustTroveUpfrontFee/);
  assert.match(manage, /predictAdjustInterestRateUpfrontFee/);
  assert.match(manage, /waitForTransactionReceipt/);
  assert.match(manage, /replacement\.reason !== 'repriced'/);
  assert.match(manage, /formatUnits\(collMaxWei, 18\)/);
  assert.match(manage, /formatUnits\(debtMaxWei, 18\)/);
  assert.match(manage, /View (pending )?transaction/);
  assert.match(manage, /priceReady/);
  assert.match(manage, /oracle unavailable/);

  assert.match(stability, /const wallet = useWallet\(\)/);
  assert.doesNotMatch(stability, /setDeposited/);
  assert.match(stability, /provideToSP/);
  assert.match(stability, /withdrawFromSP/);
});

test('open-position risk calculations use the validated price returned by fetchPrice', () => {
  const open = read('components/open-position-form.tsx');

  assert.match(open, /simulateContract/);
  const opening = read('lib/opening-capacity.ts');
  assert.match(opening, /functionName:\s*'fetchPrice'/);
  assert.match(opening, /validatedOraclePrice\(oracle.result\)/);
	assert.match(open, /openingState\.isError \|\| openingState\.data\s*\?\s*'unavailable'\s*:\s*'loading…'/);
	assert.match(open, /const priceReady = stateReady/);
  assert.doesNotMatch(open, /Live opening limits or the oracle are unavailable/);
  assert.doesNotMatch(open, /functionName:\s*'lastGoodPrice'/);
});

test('all borrower screens use one 110 percent collateral ratio', () => {
  const constants = read('lib/protocol-constants.ts');
  const open = read('components/open-position-form.tsx');
  const manage = read('components/manage-position.tsx');
  const risks = read('components/risk-list.tsx');

  assert.match(constants, /MIN_COLLATERAL_RATIO\s*=\s*1\.1/);
  assert.match(open, /MIN_COLLATERAL_RATIO/);
  assert.match(manage, /MIN_COLLATERAL_RATIO/);
  assert.match(risks, /MIN_COLLATERAL_RATIO/);
  assert.doesNotMatch(open, /const MCR\s*=/);
});

test('fake redemption queue amounts are removed until the graph exposes them', () => {
  const open = read('components/open-position-form.tsx');
  const manage = read('components/manage-position.tsx');

  assert.doesNotMatch(open, /queueAhead|RATE_BOOK_TOTAL|Redeemable before you/);
  assert.doesNotMatch(manage, /queueAhead|RATE_BOOK_TOTAL|Redeemable before you/);
  assert.match(open, /marketAverageRate/);
  assert.match(manage, /marketAverageRate/);
});

test('SPY rows are selected by collateral name and Max includes the upfront fee', () => {
  const markets = read('lib/florin-markets.ts');
  const open = read('components/open-position-form.tsx');

  assert.match(markets, /collateral\.name === 'SPY'/);
  assert.match(open, /quoteOpening\(publicClient, collateralWei, borrowedWei, rateWei, true, manager\)/);
  assert.match(read('lib/opening-capacity.ts'), /solveOpeningMax\(capacity, feeDebt, weightedDebt, rate, predict\)/);
  assert.doesNotMatch(open, /const maxBorrow = collateralUsd \/ MIN_COLLATERAL_RATIO/);
});
