'use client';

import { ErrorSupport } from './error-support';

import { captureEvent } from '../lib/analytics';

import { useMemo, useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import {
  createWalletClient,
  custom,
  formatUnits,
  isAddress,
  parseUnits,
  zeroAddress,
  type Address,
  type Hash,
} from 'viem';
import { robinhoodTestnet } from '@reown/appkit/networks';
import { Button } from './ui';
import { Token, TokenIcon } from './token-icon';
import { LeverageField, MAX_LTV } from './leverage-field';
import { useWallet } from './wallet/wallet';
import { MarketClosedNotice } from './market-closed-notice';
import { useMarketClosed } from '../lib/use-market-hours';
import {
  describeTransactionError,
  isMarketClosedError,
  MARKET_CLOSED_EXPLANATION,
  MARKET_CLOSED_TITLE,
  type TransactionFailureStage,
} from '../lib/transaction-error';
import Link from 'next/link';
import { getFormOpeningHints } from '../lib/form-opening-hints';
import { pendingPositions, positionsFromReceipt } from '../lib/pending-positions';
import { managePositionHref } from '../lib/position-navigation';
import type { FlorinPosition } from '../lib/florin-positions';
import { money, pct, xnum } from '../lib/format';
import { DEFAULT_RATE, MAX_RATE, MIN_COLLATERAL_RATIO, MIN_RATE } from '../lib/protocol-constants';
import {
  CONTRACTS as BORROW_CONTRACTS,
  erc20Abi,
  hintHelpersAbi,
  LIQUIDATOR_COMPENSATION_WETH,
  maxUpfrontFee,
  MIN_DEBT,
  priceFeedAbi,
  randomOwnerIndex,
  ROBINHOOD_TESTNET_CHAIN_ID,
  sortedTrovesAbi,
  validatedOraclePrice,
} from '../lib/borrow-contract';
import {
  quoteMultiply,
  verifyMultiplyDeployment,
  isMultiplyCollateralSafe,
  CONTRACTS,
  leverageZapperAbi,
  multiplyAmountsBps,
} from '../lib/multiply-contract';
import { liquidationRisk, redemptionRisk as redemptionRiskFor, type RiskLevel } from '../lib/protocol-math';
import { parseDisplayPercent, spyMarket, type FlorinMarkets } from '../lib/florin-markets';
import { useFlorinMarkets } from '../lib/use-florin-markets';
import { graphSpyDisplayPrice } from '../lib/spy-display-price';

import { robinhoodPublicClient as publicClient } from '../lib/robinhood-client';
import { RateValue, RATE_SLIDER_STEP, clampRate } from './rate-value';
const RISK_LABEL: Record<RiskLevel, string> = { low: 'Low', medium: 'Medium', high: 'High' };

type Stage = 'idle' | 'switching' | 'preparing' | 'approving' | 'opening' | 'confirming';

function parseToken(value: string): bigint {
  try {
    return value.trim() ? parseUnits(value, 18) : 0n;
  } catch {
    return 0n;
  }
}

async function ensureRobinhoodTestnet(provider: NonNullable<ReturnType<typeof useWallet>['provider']>) {
  const current = await provider.request({ method: 'eth_chainId' });
  if (Number(current) === ROBINHOOD_TESTNET_CHAIN_ID) return;

  const chainId = `0x${ROBINHOOD_TESTNET_CHAIN_ID.toString(16)}`;
  try {
    await provider.request({ method: 'wallet_switchEthereumChain', params: [{ chainId }] });
  } catch (error) {
    if ((error as { code?: number }).code !== 4902) throw error;
    await provider.request({
      method: 'wallet_addEthereumChain',
      params: [{
        chainId,
        chainName: robinhoodTestnet.name,
        nativeCurrency: robinhoodTestnet.nativeCurrency,
        rpcUrls: [...robinhoodTestnet.rpcUrls.default.http],
        blockExplorerUrls: [robinhoodTestnet.blockExplorers.default.url],
      }],
    });
  }
}

function errorMessage(error: unknown): string {
  if (isMarketClosedError(error)) return `${MARKET_CLOSED_TITLE} ${MARKET_CLOSED_EXPLANATION}`;
  if (error instanceof Error) {
    return (error as Error & { shortMessage?: string }).shortMessage ?? error.message;
  }
  return String(error);
}

function isMultiplyDeploymentConfigured(zapperAddress: string, exchangeAddress: string) {
  return Boolean(
    zapperAddress
    && exchangeAddress
    && isAddress(zapperAddress)
    && isAddress(exchangeAddress)
    && zapperAddress !== zeroAddress
    && exchangeAddress !== zeroAddress,
  );
}

export function MultiplyForm({ initialMarkets }: { initialMarkets: FlorinMarkets }) {
  const markets = useFlorinMarkets(initialMarkets);
  const marketAverageRate = parseDisplayPercent(spyMarket(markets).borrow?.avgRatePa);
  const wallet = useWallet();
  const marketClosed = useMarketClosed();
  const account = wallet.address as Address | null;
  const zapperAddress = CONTRACTS.leverageZapper;
  const exchangeAddress = CONTRACTS.exchange;
  const zapperConfigured = isMultiplyDeploymentConfigured(zapperAddress, exchangeAddress);
  const [depositStr, setDepositStr] = useState('');
  const [multiplierBps, setMultiplierBps] = useState(20_000);
  const [rate, setRate] = useState(DEFAULT_RATE);
  const [stage, setStage] = useState<Stage>('idle');
  const [error, setError] = useState<string | null>(null);
  const [txHash, setTxHash] = useState<Hash | null>(null);
  const [complete, setComplete] = useState(false);
  const [openedPosition, setOpenedPosition] = useState<FlorinPosition | null>(null);

  const depositWei = useMemo(() => parseToken(depositStr), [depositStr]);
  const rateWei = BigInt(Math.round(rate * 1e18));

  const oraclePrice = useQuery({
    queryKey: ['spy-oracle-price'],
    refetchInterval: 15_000,
    retry: false,
    queryFn: async () => {
      const simulation = await publicClient.simulateContract({
        address: BORROW_CONTRACTS.spyPriceFeed,
        abi: priceFeedAbi,
        functionName: 'fetchPrice',
      });
      return validatedOraclePrice(simulation.result);
    },
  });

  const amounts = multiplyAmountsBps(depositWei, multiplierBps);

  const swapQuote = useQuery({
    queryKey: ['multiply-swap-quote', exchangeAddress, amounts.flashLoanAmount.toString()],
    enabled: Boolean(zapperConfigured && exchangeAddress && amounts.flashLoanAmount > 0n),
    retry: false,
    refetchInterval: 15_000,
    queryFn: async () => (await quoteMultiply(publicClient, exchangeAddress, BORROW_CONTRACTS, amounts.flashLoanAmount)).boldAmount,
  });
  const boldAmount = swapQuote.isError ? 0n : swapQuote.data ?? 0n;

  async function readWalletState() {
    if (!account) throw new Error('Connect a wallet first.');
    const [balance, allowance, nativeBalance] = await Promise.all([
      publicClient.readContract({ address: BORROW_CONTRACTS.spyToken, abi: erc20Abi, functionName: 'balanceOf', args: [account] }),
      publicClient.readContract({ address: BORROW_CONTRACTS.spyToken, abi: erc20Abi, functionName: 'allowance', args: [account, zapperAddress] }),
      publicClient.getBalance({ address: account }),
      verifyMultiplyDeployment(publicClient, zapperAddress, exchangeAddress, BORROW_CONTRACTS),
    ]);
    return { balance, allowance, nativeBalance };
  }
  const chainState = useQuery({
    queryKey: ['multiply-state', account, zapperAddress, exchangeAddress],
    enabled: Boolean(account && zapperConfigured),
    refetchInterval: 15_000,
    queryFn: readWalletState,
  });

  const upfrontFee = useQuery({
    queryKey: ['multiply-upfront-fee', boldAmount.toString(), rateWei.toString()],
    enabled: boldAmount > 0n,
    queryFn: () => publicClient.readContract({
      address: BORROW_CONTRACTS.hintHelpers,
      abi: hintHelpersAbi,
      functionName: 'predictOpenTroveUpfrontFee',
      args: [0n, boldAmount, rateWei],
    }),
  });

  const { deposit, spyPrice, exposure, totalDebt, walletBalance, insufficientSpy, insufficientEth, unsafe, invalidData, belowMinimumDebt, pending, active, shownLtv, shownLiquidationPrice, riskLevel, redemptionRisk } = calculateMultiplyPreview();
  // Never feed the optimistic label into leverage, LTV, or submission guards.
  const displayPrice = oraclePrice.data ? Number(formatUnits(oraclePrice.data, 18)) : graphSpyDisplayPrice(markets.spyPrice);

  function calculateMultiplyPreview() {
    const deposit = Math.max(0, xnum(depositStr));
    const multiplier = multiplierBps / 10_000;
    const spyPrice = !oraclePrice.isError && oraclePrice.data ? Number(formatUnits(oraclePrice.data, 18)) : 0;
    const exposure = Number(formatUnits(amounts.totalCollateral, 18));
    const principalDebt = Number(formatUnits(boldAmount, 18));
    const fee = Number(formatUnits(upfrontFee.data ?? 0n, 18));
    const totalDebt = principalDebt + fee;
    const exposureUsd = exposure * spyPrice;
    const ltv = exposureUsd > 0 ? totalDebt / exposureUsd : 0;
    const liquidationPrice = exposure > 0 ? MIN_COLLATERAL_RATIO * totalDebt / exposure : 0;
    const walletBalance = chainState.data ? Number(formatUnits(chainState.data.balance, 18)) : 0;
    const insufficientSpy = Boolean(chainState.data && chainState.data.balance < depositWei);
    const insufficientEth = Boolean(chainState.data && chainState.data.nativeBalance < LIQUIDATOR_COMPENSATION_WETH);
    const unsafe = boldAmount > 0n && !isMultiplyCollateralSafe(
      amounts.totalCollateral, oraclePrice.data ?? 0n, boldAmount, maxUpfrontFee(upfrontFee.data ?? 0n),
    );
    const invalidData = oraclePrice.isError || swapQuote.isError || chainState.isError || upfrontFee.isError
      || !oraclePrice.data || !swapQuote.data || !chainState.data || upfrontFee.data === undefined;
    const belowMinimumDebt = boldAmount > 0n && boldAmount < MIN_DEBT;
    const pending = stage !== 'idle';
    const active = depositWei > 0n && boldAmount > 0n;
    // Before a deposit is entered there is no quote, so the risk and the
    // liquidation price come from the multiple alone: the debt is the
    // flash-loaned share of the exposure.
    const plannedLtv = (multiplier - 1) / multiplier;
    const shownLtv = active ? ltv : plannedLtv;
    const shownLiquidationPrice = active ? liquidationPrice : spyPrice * MIN_COLLATERAL_RATIO * plannedLtv;
    const riskLevel = liquidationRisk(shownLtv, MAX_LTV);
    const redemptionRisk = redemptionRiskFor(rate, marketAverageRate);
    return { deposit, spyPrice, exposure, totalDebt, walletBalance, insufficientSpy, insufficientEth, unsafe, invalidData, belowMinimumDebt, pending, active, shownLtv, shownLiquidationPrice, riskLevel, redemptionRisk };
  }

  async function openMultiplyPosition() {
    if (!wallet.connected || !account || !wallet.provider) {
      try {
        await wallet.connect();
      } catch (cause) {
        setError(errorMessage(cause));
      }
      return;
    }
    if (!zapperAddress || !exchangeAddress || !zapperConfigured) {
      setError('Leverage is not configured for this deployment.');
      return;
    }
    if (!active || invalidData || pending || unsafe || belowMinimumDebt || insufficientSpy || insufficientEth) return;

    captureEvent('multiply_open_requested', { chain_id: ROBINHOOD_TESTNET_CHAIN_ID, wallet_kind: wallet.kind });
    setError(null);
    setTxHash(null);
    setOpenedPosition(null);
    let failureStage: TransactionFailureStage = 'switching';
    let openingTransactionHash: Hash | null = null;
    function enterStage(next: Exclude<Stage, 'idle'>) {
      failureStage = next;
      setStage(next);
    }
    try {
      enterStage('switching');
      await ensureRobinhoodTestnet(wallet.provider);
      enterStage('preparing');

      // Verify the spender and exchange identities before asking for any approval.
      const [{ balance, allowance, nativeBalance }, initialQuote, troveCount] = await Promise.all([
        readWalletState(),
        quoteMultiply(publicClient, exchangeAddress, BORROW_CONTRACTS, amounts.flashLoanAmount),
        publicClient.readContract({ address: BORROW_CONTRACTS.sortedTroves, abi: sortedTrovesAbi, functionName: 'size' }),
      ]);
      if (initialQuote.boldAmount < MIN_DEBT) throw new Error('The loop must borrow at least 1,000 FUSD.');
      if (balance < depositWei) throw new Error('Your wallet does not have enough SPY.');
      if (nativeBalance < LIQUIDATOR_COMPENSATION_WETH) {
        throw new Error('You need 0.001 ETH plus network fees for liquidator compensation.');
      }

      const { upperHint, lowerHint } = await getFormOpeningHints(publicClient, rateWei, troveCount);

      const walletClient = createWalletClient({
        account,
        chain: robinhoodTestnet,
        transport: custom(wallet.provider),
      });

      await approveMultiplyDeposit();

      async function approveMultiplyDeposit() {
        if (allowance < depositWei) {
          enterStage('approving');
          const approval = await publicClient.simulateContract({
            account,
            address: BORROW_CONTRACTS.spyToken,
            abi: erc20Abi,
            functionName: 'approve',
            args: [zapperAddress, depositWei],
          });
          const approvalHash = await walletClient.writeContract(approval.request);
          setTxHash(approvalHash);
          // Confirming approval is still an approval failure, not an opening failure.
          setStage('confirming');
          const receipt = await publicClient.waitForTransactionReceipt({ hash: approvalHash });
          if (receipt.status !== 'success') throw new Error('The SPY approval transaction reverted.');
        }
      }

      const { submittedBoldAmount, feeCeiling } = await refreshMultiplyTerms();

      async function refreshMultiplyTerms() {
        failureStage = 'preparing';
        // Hints and wallet approval can take minutes: do not submit their old quote/fee/oracle.
        const [freshQuote, oracleSimulation, freshWallet] = await Promise.all([
          quoteMultiply(publicClient, exchangeAddress, BORROW_CONTRACTS, amounts.flashLoanAmount),
          publicClient.simulateContract({ address: BORROW_CONTRACTS.spyPriceFeed, abi: priceFeedAbi, functionName: 'fetchPrice' }),
          readWalletState(),
        ]);
        if (freshWallet.balance < depositWei || freshWallet.allowance < depositWei
          || freshWallet.nativeBalance < LIQUIDATOR_COMPENSATION_WETH) {
          throw new Error('Wallet balance or SPY allowance changed. Please retry.');
        }
        const submittedBoldAmount = freshQuote.boldAmount;
        const freshPrice = validatedOraclePrice(oracleSimulation.result);
        const predictedFee = await publicClient.readContract({
          address: BORROW_CONTRACTS.hintHelpers, abi: hintHelpersAbi,
          functionName: 'predictOpenTroveUpfrontFee', args: [0n, submittedBoldAmount, rateWei],
        });
        const feeCeiling = maxUpfrontFee(predictedFee);
        if (submittedBoldAmount < MIN_DEBT) throw new Error('The loop must borrow at least 1,000 FUSD.');
        if (!isMultiplyCollateralSafe(amounts.totalCollateral, freshPrice, submittedBoldAmount, feeCeiling)) {
          throw new Error('The refreshed position is below the 110% minimum collateral ratio at the fee ceiling.');
        }

        return { submittedBoldAmount, feeCeiling };
      }

      const params = {
        owner: account,
        ownerIndex: randomOwnerIndex(),
        collAmount: depositWei,
        flashLoanAmount: amounts.flashLoanAmount,
        boldAmount: submittedBoldAmount,
        upperHint,
        lowerHint,
        annualInterestRate: rateWei,
        batchManager: zeroAddress,
        maxUpfrontFee: feeCeiling,
        addManager: zeroAddress,
        removeManager: zeroAddress,
        receiver: zeroAddress,
      } as const;

      enterStage('opening');
      const simulation = await publicClient.simulateContract({
        account,
        address: zapperAddress,
        abi: leverageZapperAbi,
        functionName: 'openLeveragedTroveWithSPY',
        args: [params],
        value: LIQUIDATOR_COMPENSATION_WETH,
      });
      // Another open at the same rate can outdate the hints before inclusion and
      // add a few reads, which runs out of gas at the wallet's own estimate.
      // Same 30% margin as Borrow; unused gas is refunded.
      const gasEstimate = await publicClient.estimateContractGas(simulation.request);
      const hash = await walletClient.writeContract({ ...simulation.request, gas: (gasEstimate * 13n) / 10n });
      openingTransactionHash = hash;
      setTxHash(hash);
      enterStage('confirming');
      let replacementInvalid = false;
      const receipt = await publicClient.waitForTransactionReceipt({
        hash,
        onReplaced: replacement => {
          if (replacement.reason !== 'repriced') replacementInvalid = true;
          setTxHash(replacement.transaction.hash);
        },
      });
      if (replacementInvalid) throw new Error('The transaction was cancelled or replaced.');
      if (receipt.status !== 'success') throw new Error('The leverage transaction reverted.');
      pendingPositions.confirm(account, BORROW_CONTRACTS.troveManager, receipt);
      setOpenedPosition(positionsFromReceipt(account, BORROW_CONTRACTS.troveManager, receipt)[0] ?? null);
      await chainState.refetch();
      setComplete(true);
      captureEvent('multiply_open_succeeded', { chain_id: ROBINHOOD_TESTNET_CHAIN_ID, wallet_kind: wallet.kind });
    } catch (cause) {
      const description = describeTransactionError(cause, failureStage);
      captureEvent('multiply_open_failed', {
        failure_stage: description.stage,
        error_title: description.title,
        error_code: description.code,
        chain_id: ROBINHOOD_TESTNET_CHAIN_ID,
        wallet_kind: wallet.kind,
        had_transaction: openingTransactionHash !== null,
      });
      setError(errorMessage(cause));
    } finally {
      setStage('idle');
    }
  }

  function renderMultiplyDeposit() {
    return (<>
      <div className="swap__field">
        <span className="swap__label">Your SPY deposit</span>
        <div className="swap__row">
          <input className="swap__amount" inputMode="decimal" placeholder="0.00" value={depositStr}
            onChange={(event) => setDepositStr(event.target.value)} aria-label="SPY deposit" />
          <button
            type="button"
            className="swap__max"
            aria-label="Use maximum SPY deposit"
            disabled={pending || !wallet.connected || !account || !chainState.data || chainState.isError || chainState.data.balance <= 0n}
            onClick={() => {
              if (pending || !wallet.connected || !account || !chainState.data || chainState.isError || chainState.data.balance <= 0n) return;
              setDepositStr(formatUnits(chainState.data.balance, 18));
            }}
          >
            Max
          </button>
          <span className="swap__pill"><Token symbol="SPY" size={18} /></span>
        </div>
        <span className="swap__usd">
          ${money(deposit * spyPrice)} {wallet.connected && <>· wallet {money(walletBalance, 4)} SPY</>}
        </span>
      </div>
      <div className="swap__meta">
        <span>
          Oracle price <b>{displayPrice ? `$${money(displayPrice)}` : oraclePrice.isError ? 'unavailable' : 'loading…'}</b>{' '}
        </span>
        <span>Max LTV <b>{pct(MAX_LTV * 100, 1)}</b></span>
      </div>
    </>);
  }

  function renderMultiplyExposure() {
    return (<>
      <LeverageField
        multiplierBps={multiplierBps}
        onChange={setMultiplierBps}
        spyPrice={spyPrice}
        liquidationPrice={shownLiquidationPrice}
        disabled={pending}
      />
      <div className="swap__meta">
        <span className={`risk-tag risk-tag--${unsafe ? 'high' : riskLevel}`}>
          <i className={`swap__dot swap__dot--${unsafe ? 'high' : riskLevel}`} />
          {RISK_LABEL[unsafe ? 'high' : riskLevel]} liquidation risk
        </span>
        <span>LTV <b>{pct(shownLtv * 100, 1)}</b></span>
      </div>
      <div className="swap__meta swap__meta--right">
        <span>Exposure <b>{active ? `${money(exposure, 4)} SPY` : '−'}</b></span>
      </div>
    </>);
  }

  function renderMultiplyInterest() {
    return (<>
      <div className="swap__field swap__field--rate">
        <div className="swap__row">
          <span className="swap__label">
            Set interest rate
            {marketAverageRate !== null && <em className="swap__market-average"> (avg. {pct(marketAverageRate * 100, 2)})</em>}
          </span>
        </div>
        <div className="swap__row">
          <RateValue rate={rate} disabled={pending} onChange={setRate} />
          <input disabled={pending} className="slider swap__slider" type="range" min={MIN_RATE} max={MAX_RATE} step={RATE_SLIDER_STEP}
            value={rate} onChange={(event) => setRate(clampRate(Number(event.target.value)))} aria-label="Interest rate" />
        </div>
        <span className="swap__usd">${money(totalDebt * rate)} FUSD / year</span>
      </div>
      <div className="swap__meta">
        {redemptionRisk ? (
          <span className={`risk-tag risk-tag--${redemptionRisk}`}>
            <i className={`swap__dot swap__dot--${redemptionRisk}`} />
            {RISK_LABEL[redemptionRisk]} redemption risk
          </span>
        ) : (
          <span>Market average rate unavailable</span>
        )}
      </div>
    </>);
  }

  function renderMultiplyWarnings() {
    return (<>
      {!zapperConfigured && <p className="warn">Leverage is disabled. Configure the SPY leverage zapper and mock exchange addresses.</p>}
      {unsafe && <p className="warn">This position is below the protocol&apos;s 110% minimum collateral ratio.</p>}
      {belowMinimumDebt && <p className="warn">The loop must borrow at least 1,000 FUSD.</p>}
      {insufficientSpy && <p className="warn">Your wallet does not have enough SPY for this deposit.</p>}
      {insufficientEth && <p className="warn">You need 0.001 ETH plus network fees for liquidator compensation.</p>}
      {oraclePrice.isError && <p className="warn">The SPY oracle is unavailable. Leverage is disabled.<ErrorSupport /></p>}
      {swapQuote.isError && <p className="warn">Could not quote the FUSD → SPY loop: {errorMessage(swapQuote.error)}<ErrorSupport /></p>}
      {chainState.isError && <p className="warn">Could not verify the Leverage deployment or wallet state.<ErrorSupport /></p>}
      {upfrontFee.isError && <p className="warn">Could not quote the upfront fee. Refresh the page.<ErrorSupport /></p>}
      {error && <p className="warn" role="alert">{error}<ErrorSupport /></p>}
      {txHash && pending && (
        <p className="swap__usd"><a href={`${robinhoodTestnet.blockExplorers.default.url}/tx/${txHash}`} target="_blank" rel="noreferrer">View pending transaction ↗</a></p>
      )}
    </>);
  }

  function renderMultiplySubmit() {
    const stageLabels: Record<Stage, string> = {
      idle: 'Leverage SPY →',
      switching: 'Switching network…',
      preparing: 'Preparing position…',
      approving: 'Approve SPY in wallet…',
      opening: 'Confirm leverage in wallet…',
      confirming: 'Waiting for confirmation…',
    };
    const buttonLabel = wallet.connected ? stageLabels[stage] : 'Connect wallet to continue';
    return (<>
      {marketClosed && <MarketClosedNotice paused="Opening leveraged positions is" />}
      <Button
        variant="primary"
        disabled={wallet.connected && (marketClosed || !zapperConfigured || !active || unsafe || belowMinimumDebt || insufficientSpy || insufficientEth || pending || invalidData)}
        onClick={() => void openMultiplyPosition()}
      >
        {buttonLabel}
      </Button>
    </>);
  }

  if (complete && txHash) {
    return (
      <div className="swap">
        <div className="swap__done">
          <span className="swap__done-mark" aria-hidden="true">✓</span>
          <h2>Leverage position opened</h2>
          <p>{money(deposit, 4)} SPY was leveraged to approximately {money(exposure, 4)} SPY of exposure.</p>
          <Link className="btn btn--primary" href="/stability">Earn with position →</Link>
          {openedPosition && openedPosition.owner.toLowerCase() === wallet.address?.toLowerCase() && (
            <Link className="btn btn--primary" href={managePositionHref(openedPosition)}>Manage position →</Link>
          )}
          <a
            className="btn btn--transaction"
            href={`${robinhoodTestnet.blockExplorers.default.url}/tx/${txHash}`}
            target="_blank"
            rel="noreferrer"
          >
            View transaction ↗
          </a>
        </div>
      </div>
    );
  }

  return (
    <div className="swap">
      <h1 className="swap__title">
        <span>Leverage</span>
        <span className="swap__pair"><TokenIcon symbol="SPY" size={30} /><span className="swap__tok">SPY</span></span>
        <span className="swap__pair"><span>with</span><TokenIcon symbol="FUSD" size={30} /><span className="swap__tok">FUSD</span></span>
      </h1>

      {renderMultiplyDeposit()}
      {renderMultiplyExposure()}
      {renderMultiplyInterest()}
      <details className="swap__note">
        <summary>How does leverage work?</summary>
        <p>
          Leverage borrows FUSD against your SPY and uses it to buy more SPY, all in one transaction.
          At 2x, a deposit of 10 SPY gives you exposure to 20 SPY.
        </p>
        <p>
          More exposure means bigger gains and losses, and a liquidation price closer to today&apos;s
          price.
        </p>
      </details>

      {renderMultiplyWarnings()}
      {renderMultiplySubmit()}
    </div>
  );
}
