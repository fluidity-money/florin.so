'use client';

import { ErrorSupport } from './error-support';

import { useMemo, useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import Link from 'next/link';
import { robinhoodTestnet } from '@reown/appkit/networks';
import {
  createWalletClient,
  custom,
  formatUnits,
  parseUnits,
  type Address,
  type Hash,
} from 'viem';
import { Button } from './ui';
import { Token, TokenIcon } from './token-icon';
import { formatApr, parseDisplayPercent, spyMarket, type FlorinMarkets } from '../lib/florin-markets';
import { money, pct } from '../lib/format';
import { useWallet } from './wallet/wallet';
import { useFlorinMarkets, useMarketAction } from '../lib/use-florin-markets';
import { robinhoodPublicClient } from '../lib/robinhood-client';
import { captureEvent } from '../lib/analytics';
import { safeErrorDetails, type TransactionFailureContext } from '../lib/error-telemetry';
import {
  CONTRACTS,
  erc20Abi,
  MIN_FUSD_IN_STABILITY_POOL,
  ROBINHOOD_TESTNET_CHAIN_ID,
  stabilityPoolAbi,
  validateStabilityPoolAmount,
} from '../lib/borrow-contract';

// Deposit and withdraw move an amount. Claim and compound act on rewards
// already earned, so they take no amount.
type Mode = 'deposit' | 'withdraw' | 'claim' | 'compound';

const MODE_LABEL: Record<Mode, string> = {
  deposit: 'Deposit',
  withdraw: 'Withdraw',
  claim: 'Claim',
  compound: 'Compound',
};
type TxStage = 'idle' | 'switching' | 'submitting' | 'confirming';

function parseToken(value: string): bigint {
  if (!value.trim()) return 0n;
  try {
    return parseUnits(value, 18);
  } catch {
    return 0n;
  }
}

function errorMessage(error: unknown): string {
  if (!error || typeof error !== 'object') return String(error || 'Unknown wallet or network error.');
  const candidate = error as { shortMessage?: unknown; details?: unknown; message?: unknown; cause?: unknown };
  for (const value of [candidate.shortMessage, candidate.details, candidate.message]) {
    if (typeof value === 'string' && value.trim()) return value.replace(/\s+/g, ' ').trim();
  }
  return candidate.cause ? errorMessage(candidate.cause) : 'Unknown wallet or network error.';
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

// Three jobs, as tabs above the field: change the deposit, claim rewards, or
// roll them back in. Only the first takes an amount.
type Tab = 'update' | 'claim' | 'compound';

const TAB_LABEL: Record<Tab, string> = {
  update: 'Update',
  claim: 'Claim rewards',
  compound: 'Compound',
};

function Tabs({ tab, onChange }: { tab: Tab; onChange: (tab: Tab) => void }) {
  return (
    <div className="pool-tabs" role="tablist" aria-label="Stability Pool action">
      {(['update', 'compound', 'claim'] as const).map((option) => (
        <button
          key={option}
          type="button"
          role="tab"
          className={tab === option ? 'pool-tabs__tab pool-tabs__tab--on' : 'pool-tabs__tab'}
          aria-selected={tab === option}
          onClick={() => onChange(option)}
        >
          {TAB_LABEL[option]}
        </button>
      ))}
    </div>
  );
}

// Inside Update: which way the amount goes.
function Seg({ mode, onChange }: { mode: Mode; onChange: (mode: Mode) => void }) {
  return (
    <span className="seg" role="group" aria-label="Deposit or withdraw">
      {(['deposit', 'withdraw'] as const).map((option) => (
        <button
          key={option}
          type="button"
          className={mode === option ? 'seg__opt seg__opt--on' : 'seg__opt'}
          aria-pressed={mode === option}
          onClick={() => onChange(option)}
        >
          {MODE_LABEL[option]}
        </button>
      ))}
    </span>
  );
}

type StabilityPoolPosition = {
  walletBalance: bigint;
  deposit: bigint;
  totalDeposits: bigint;
  collGain: bigint;
  yieldGain: bigint;
  stashedColl: bigint;
};

const EMPTY_STABILITY_POOL_POSITION: StabilityPoolPosition = {
  walletBalance: 0n,
  deposit: 0n,
  totalDeposits: 0n,
  collGain: 0n,
  yieldGain: 0n,
  stashedColl: 0n,
};

// Derive amount limits and reward eligibility from the same position snapshot.
function stabilityPoolActionState(mode: Mode, amount: bigint, position = EMPTY_STABILITY_POOL_POSITION) {
  const rewardsMode = mode === 'claim' || mode === 'compound';
  const amountMode = mode === 'withdraw' ? 'withdraw' : 'deposit';
  const available = amountMode === 'deposit' ? position.walletBalance : position.deposit;
  const totalDeposits = position.totalDeposits;
  const withdrawableFromPool = totalDeposits > MIN_FUSD_IN_STABILITY_POOL
    ? totalDeposits - MIN_FUSD_IN_STABILITY_POOL
    : 0n;
  const maxAmount = amountMode === 'deposit'
    ? available
    : available < withdrawableFromPool ? available : withdrawableFromPool;
  const deposit = position.deposit;
  const fusdReward = position.yieldGain;
  const spyReward = position.collGain + position.stashedColl;
  const hasRewards = fusdReward > 0n || spyReward > 0n;
  // Compounding rolls FUSD rewards into an existing deposit, so it needs both.
  const canCompound = fusdReward > 0n && deposit > 0n;
  const validationError = rewardsMode
    ? null
    : validateStabilityPoolAmount(amountMode, amount, available, totalDeposits);
  const rewardsBlocked = mode === 'claim' ? !hasRewards : mode === 'compound' ? !canCompound : false;
  return {
    rewardsMode, amountMode, available, maxAmount, deposit,
    fusdReward, spyReward, validationError, rewardsBlocked,
  };
}

function stabilityPoolCoverageRisk(value: string | undefined) {
  const coverage = parseDisplayPercent(value);
  if (coverage === null) return 'high';
  if (coverage >= 0.5) return 'ok';
  if (coverage >= 0.25) return 'medium';
  return 'high';
}

function stabilityPoolButtonLabel(connected: boolean, stage: TxStage, mode: Mode) {
  if (!connected) return 'Connect wallet to continue';
  if (stage === 'switching') return 'Switching network…';
  if (stage === 'submitting') return 'Confirm in wallet…';
  if (stage === 'confirming') return 'Waiting for confirmation…';
  const labels: Record<Mode, string> = {
    deposit: 'Deposit FUSD →',
    withdraw: 'Withdraw FUSD →',
    claim: 'Claim rewards →',
    compound: 'Compound rewards →',
  };
  return labels[mode];
}

function stabilityPoolRewardsHint(connected: boolean, blocked: boolean, mode: Mode) {
  if (!connected) return 'Connect a wallet to view your rewards';
  if (blocked) {
    return mode === 'claim' ? 'No rewards to claim yet' : 'No FUSD rewards to compound yet';
  }
  return mode === 'claim'
    ? 'Your deposit stays in the pool'
    : 'Compounded FUSD starts earning straight away';
}

type StabilityPoolActionFieldProps = {
  mode: Mode;
  connected: boolean;
  state: ReturnType<typeof stabilityPoolActionState>;
  amountStr: string;
  setAmountStr: (amount: string) => void;
  onModeChange: (mode: Mode) => void;
};

function StabilityPoolActionField({
  mode, connected, state, amountStr, setAmountStr, onModeChange,
}: StabilityPoolActionFieldProps) {
  const { rewardsMode, amountMode, available, maxAmount, fusdReward, spyReward, rewardsBlocked } = state;
  const availableDisplay = Number(formatUnits(available, 18));
  return (
    <div className="swap__field">
      <div className="swap__row">
        <span className="swap__label">
          {rewardsMode ? 'Rewards' : mode === 'deposit' ? 'Increase deposit' : 'Decrease deposit'}
        </span>
        {!rewardsMode && <Seg mode={mode} onChange={onModeChange} />}
      </div>
      {rewardsMode ? (
        <>
          {/* What each reward is, and where this action sends it. */}
          <div className="rewards">
            <div className="rewards__row">
              <span className="rewards__what">
                <TokenIcon symbol="FUSD" size={22} />
                <span>
                  <b>FUSD rewards</b>
                  <em>{mode === 'claim' ? 'Sent to your wallet' : 'Added to your deposit'}</em>
                </span>
              </span>
              <span className="rewards__amount">
                {connected ? money(Number(formatUnits(fusdReward, 18)), 4) : '—'}
              </span>
            </div>
            <div className="rewards__row">
              <span className="rewards__what">
                <TokenIcon symbol="SPY" size={22} />
                <span>
                  <b>SPY rewards</b>
                  <em>{mode === 'claim' ? 'Sent to your wallet' : 'Kept in the pool until you claim'}</em>
                </span>
              </span>
              <span className="rewards__amount">
                {connected ? money(Number(formatUnits(spyReward, 18)), 6) : '—'}
              </span>
            </div>
          </div>
          <span className="swap__usd">
            {stabilityPoolRewardsHint(connected, rewardsBlocked, mode)}
          </span>
        </>
      ) : (
        <>
          <div className="swap__row">
            <input
              className="swap__amount"
              inputMode="decimal"
              placeholder="0.00"
              value={amountStr}
              onChange={(event) => setAmountStr(event.target.value)}
              aria-label={`FUSD to ${amountMode}`}
            />
            <button
              type="button"
              className="swap__max"
              disabled={maxAmount <= 0n}
              onClick={() => {
                captureEvent('max_amount_selected', { context: 'stability_pool', action: amountMode, asset: 'FUSD' });
                setAmountStr(formatUnits(maxAmount, 18));
              }}
            >
              Max
            </button>
            <span className="swap__pill"><Token symbol="FUSD" size={18} /></span>
          </div>
          <span className="swap__usd">
            {connected
              ? amountMode === 'deposit'
                ? `${money(availableDisplay, 2)} FUSD in wallet`
                : `${money(availableDisplay, 4)} FUSD deposited`
              : 'Connect a wallet to view your balance'}
          </span>
        </>
      )}
    </div>
  );
}

// The connected wallet's deposit and unclaimed rewards. Shown only once there
// is something in it; a failed read still shows, so the error is not hidden.
function PoolPosition({ connected, readFailed, deposit, fusdReward, spyReward }: {
  connected: boolean;
  readFailed: boolean;
  deposit: bigint;
  fusdReward: bigint;
  spyReward: bigint;
}) {
  const hasPosition = deposit > 0n || fusdReward > 0n || spyReward > 0n;
  if (!connected || !(readFailed || hasPosition)) return null;
  return (
    <div className="pool pool--position">
      <div className="pool__head">
        <div className="pool__ident">
          <TokenIcon symbol="FUSD" size={30} />
          <span>
            <span className="pool__name">Your pool position</span>
            <span className="pool__tvl">
              Deposited <b>{money(Number(formatUnits(deposit, 18)), 2)}</b> FUSD
            </span>
          </span>
        </div>
        <div className="pool__aprs">
          <span>FUSD rewards <b>{money(Number(formatUnits(fusdReward, 18)), 4)}</b></span>
          <span className="pool__apr-sub">SPY rewards {money(Number(formatUnits(spyReward, 18)), 6)}</span>
        </div>
      </div>
      {readFailed && <p className="warn">Could not load your onchain pool position.<ErrorSupport /></p>}
    </div>
  );
}

export function StabilityPool({ initialMarkets }: { initialMarkets: FlorinMarkets }) {
  const wallet = useWallet();
  const account = wallet.address as Address | null;
  const markets = useFlorinMarkets(initialMarkets);
  const prepareMarketAction = useMarketAction();
  const { earn: rewards } = spyMarket(markets);
  const [mode, setMode] = useState<Mode>('deposit');
  const [amountStr, setAmountStr] = useState('');
  const [stage, setStage] = useState<TxStage>('idle');
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);
  const [txHash, setTxHash] = useState<Hash | null>(null);

  const position = useQuery({
    queryKey: ['stability-pool-position', account],
    enabled: Boolean(account),
    refetchInterval: 15_000,
    queryFn: async () => {
      const [walletBalance, deposit, totalDeposits, collGain, yieldGain, stashedColl] = await Promise.all([
        robinhoodPublicClient.readContract({
          address: CONTRACTS.boldToken,
          abi: erc20Abi,
          functionName: 'balanceOf',
          args: [account!],
        }),
        robinhoodPublicClient.readContract({
          address: CONTRACTS.stabilityPool,
          abi: stabilityPoolAbi,
          functionName: 'getCompoundedBoldDeposit',
          args: [account!],
        }),
        robinhoodPublicClient.readContract({
          address: CONTRACTS.stabilityPool,
          abi: stabilityPoolAbi,
          functionName: 'getTotalBoldDeposits',
        }),
        robinhoodPublicClient.readContract({
          address: CONTRACTS.stabilityPool,
          abi: stabilityPoolAbi,
          functionName: 'getDepositorCollGain',
          args: [account!],
        }),
        robinhoodPublicClient.readContract({
          address: CONTRACTS.stabilityPool,
          abi: stabilityPoolAbi,
          functionName: 'getDepositorYieldGainWithPending',
          args: [account!],
        }),
        robinhoodPublicClient.readContract({
          address: CONTRACTS.stabilityPool,
          abi: stabilityPoolAbi,
          functionName: 'stashedColl',
          args: [account!],
        }),
      ]);
      return { walletBalance, deposit, totalDeposits, collGain, yieldGain, stashedColl };
    },
  });

  const amount = useMemo(() => parseToken(amountStr), [amountStr]);
  const actionState = stabilityPoolActionState(mode, amount, position.data);
  const {
    rewardsMode, deposit, fusdReward, spyReward, validationError, rewardsBlocked,
  } = actionState;
  const pending = stage !== 'idle';
  const coverageRisk = stabilityPoolCoverageRisk(rewards?.coverage);

  async function waitForReceipt(hash: Hash, context: TransactionFailureContext) {
    context.tx_hash = hash;
    context.failure_stage = 'receipt_waiting';
    let currentHash = hash;
    let replacementInvalid = false;
    setTxHash(hash);
    setStage('confirming');
    const receipt = await robinhoodPublicClient.waitForTransactionReceipt({
      hash,
      onReplaced: (replacement) => {
        if (replacement.reason !== 'repriced') replacementInvalid = true;
        currentHash = replacement.transaction.hash;
        context.tx_hash = currentHash;
        context.replacement_hash = currentHash;
        context.replacement_reason = replacement.reason;
        context.receipt_status = replacement.transactionReceipt.status;
        setTxHash(currentHash);
      },
    });
    context.receipt_status = receipt.status;
    if (replacementInvalid) throw new Error('The transaction was cancelled or replaced.');
    if (receipt.status !== 'success') throw new Error('The transaction reverted.');
    context.failure_stage = 'post_confirm_processing';
    return receipt;
  }

  async function transact(action: Mode) {
    if (!wallet.connected || !account || !wallet.provider) {
      setError(null);
      try {
        await wallet.connect();
      } catch (cause) {
        setError(errorMessage(cause));
      }
      return;
    }
    if (pending) return;

    captureEvent('stability_pool_action_requested', {
      action,
      chain_id: ROBINHOOD_TESTNET_CHAIN_ID,
      wallet_kind: wallet.kind,
      coverage_risk: coverageRisk,
    });
    setError(null);
    setSuccess(null);
    setTxHash(null);
    const context: TransactionFailureContext = { failure_stage: 'switching' };
    try {
      setStage('switching');
      await ensureRobinhoodTestnet(wallet.provider);
      const walletClient = createWalletClient({
        account,
        chain: robinhoodTestnet,
        transport: custom(wallet.provider),
      });

      context.failure_stage = 'fresh_reads';
      if (action === 'deposit') {
        // No FUSD approval: the pool pulls deposits through FUSD's own
        // sendToPool, so an approval would only cost the user a transaction.
        const [walletBalance, currentTotalDeposits] = await Promise.all([
          robinhoodPublicClient.readContract({
            address: CONTRACTS.boldToken,
            abi: erc20Abi,
            functionName: 'balanceOf',
            args: [account],
          }),
          robinhoodPublicClient.readContract({
            address: CONTRACTS.stabilityPool,
            abi: stabilityPoolAbi,
            functionName: 'getTotalBoldDeposits',
          }),
        ]);
        context.failure_stage = 'validation';
        const invalid = validateStabilityPoolAmount(
          'deposit',
          amount,
          walletBalance,
          currentTotalDeposits,
        );
        if (invalid) throw new Error(invalid);

        setTxHash(null);
        setStage('submitting');
        context.failure_stage = 'simulation';
        const simulation = await robinhoodPublicClient.simulateContract({
          account,
          address: CONTRACTS.stabilityPool,
          abi: stabilityPoolAbi,
          functionName: 'provideToSP',
          args: [amount, false],
        });
        const updateMarkets = prepareMarketAction();
        context.failure_stage = 'wallet_submission';
        const receipt = await waitForReceipt(await walletClient.writeContract(simulation.request), context);
        updateMarkets(receipt, { poolSize: Number(formatUnits(amount, 18)) });
        setSuccess(`${money(Number(formatUnits(amount, 18)), 2)} FUSD deposited.`);
      } else if (action === 'withdraw') {
        const [currentDeposit, currentTotalDeposits] = await Promise.all([
          robinhoodPublicClient.readContract({
            address: CONTRACTS.stabilityPool,
            abi: stabilityPoolAbi,
            functionName: 'getCompoundedBoldDeposit',
            args: [account],
          }),
          robinhoodPublicClient.readContract({
            address: CONTRACTS.stabilityPool,
            abi: stabilityPoolAbi,
            functionName: 'getTotalBoldDeposits',
          }),
        ]);
        context.failure_stage = 'validation';
        const invalid = validateStabilityPoolAmount(
          'withdraw',
          amount,
          currentDeposit,
          currentTotalDeposits,
        );
        if (invalid) throw new Error(invalid);

        setStage('submitting');
        context.failure_stage = 'simulation';
        const simulation = await robinhoodPublicClient.simulateContract({
          account,
          address: CONTRACTS.stabilityPool,
          abi: stabilityPoolAbi,
          functionName: 'withdrawFromSP',
          args: [amount, false],
        });
        const updateMarkets = prepareMarketAction();
        context.failure_stage = 'wallet_submission';
        const receipt = await waitForReceipt(await walletClient.writeContract(simulation.request), context);
        updateMarkets(receipt, { poolSize: -Number(formatUnits(amount, 18)) });
        setSuccess(`${money(Number(formatUnits(amount, 18)), 2)} FUSD withdrawn.`);
      } else if (action === 'compound') {
        // A zero withdrawal with claiming off: FUSD rewards are added to the
        // deposit and SPY rewards are set aside in the pool for a later claim.
        setStage('submitting');
        context.failure_stage = 'simulation';
        const simulation = await robinhoodPublicClient.simulateContract({
          account,
          address: CONTRACTS.stabilityPool,
          abi: stabilityPoolAbi,
          functionName: 'withdrawFromSP',
          args: [0n, false],
        });
        const updateMarkets = prepareMarketAction();
        context.failure_stage = 'wallet_submission';
        const receipt = await waitForReceipt(await walletClient.writeContract(simulation.request), context);
        updateMarkets(receipt, { poolSize: Number(formatUnits(fusdReward, 18)) });
        setSuccess('FUSD rewards added to your deposit.');
      } else {
        const initialDeposit = await robinhoodPublicClient.readContract({
          address: CONTRACTS.stabilityPool,
          abi: stabilityPoolAbi,
          functionName: 'deposits',
          args: [account],
        });
        setStage('submitting');
        context.failure_stage = 'simulation';
        if (initialDeposit > 0n) {
          const simulation = await robinhoodPublicClient.simulateContract({
            account,
            address: CONTRACTS.stabilityPool,
            abi: stabilityPoolAbi,
            functionName: 'withdrawFromSP',
            args: [0n, true],
          });
          context.failure_stage = 'wallet_submission';
          await waitForReceipt(await walletClient.writeContract(simulation.request), context);
        } else {
          const simulation = await robinhoodPublicClient.simulateContract({
            account,
            address: CONTRACTS.stabilityPool,
            abi: stabilityPoolAbi,
            functionName: 'claimAllCollGains',
          });
          context.failure_stage = 'wallet_submission';
          await waitForReceipt(await walletClient.writeContract(simulation.request), context);
        }
        setSuccess('Stability Pool rewards claimed.');
      }

      captureEvent('stability_pool_action_succeeded', {
        action,
        chain_id: ROBINHOOD_TESTNET_CHAIN_ID,
        wallet_kind: wallet.kind,
        coverage_risk: coverageRisk,
      });
      setAmountStr('');
      await position.refetch();
    } catch (cause) {
      setError(errorMessage(cause));
      captureEvent('stability_pool_action_failed', {
        ...context,
        ...safeErrorDetails(cause),
        action,
        chain_id: ROBINHOOD_TESTNET_CHAIN_ID,
        wallet_kind: wallet.kind,
        coverage_risk: coverageRisk,
      });
    } finally {
      setStage('idle');
    }
  }

  const buttonLabel = stabilityPoolButtonLabel(wallet.connected, stage, mode);

  return (
    <div className="swap">
      <h1 className="swap__title">
        <span>Deposit</span>
        <span className="swap__pair">
          <TokenIcon symbol="FUSD" size={30} />
          <span className="swap__tok">FUSD</span>
        </span>
        <span>to earn rewards</span>
      </h1>
      <p className="swap__sub">
        A FUSD deposit earns a share of the interest every borrower pays. It
        also settles liquidations: when a position goes under, your FUSD is
        swapped and you are handed the SPY at a discount.
      </p>

      <div className="pool">
        <div className="pool__head">
          <div className="pool__ident">
            <TokenIcon symbol="SPY" size={30} />
            <span>
              <span className="pool__name">SPY Stability Pool</span>
              <span className="pool__tvl">TVL <b>{rewards?.poolSize ?? '—'}</b> FUSD</span>
            </span>
          </div>
          <div className="pool__aprs">
            {/* Liquity's method: borrower interest at current rates plus the
                last 24 hours of upfront fees, and the 7 day average of that. */}
            <span title="Borrower interest at current rates plus the last 24 hours of upfront fees, annualised">
              APR <b>{formatApr(rewards?.apr24hAvg)}</b>
            </span>
            <span className="pool__apr-sub" title="Average of the last 7 daily APRs">
              7d APR <b>{formatApr(rewards?.apr7dAvg)}</b>
            </span>
          </div>
        </div>
        <div className="pool__foot">
          <span className="tok-row">Deposit <Token symbol="FUSD" size={16} /></span>
          <span className="tok-row">Rewards <Token symbol="FUSD" size={16} /> <Token symbol="SPY" size={16} /></span>
        </div>
      </div>

      <PoolPosition
        connected={wallet.connected}
        readFailed={position.isError}
        deposit={deposit}
        fusdReward={fusdReward}
        spyReward={spyReward}
      />

      <Tabs
        tab={rewardsMode ? (mode as Tab) : 'update'}
        onChange={(next) => {
          const nextMode: Mode = next === 'update' ? 'deposit' : next;
          if (nextMode === mode || (next === 'update' && !rewardsMode)) return;
          captureEvent('transaction_mode_changed', { context: 'stability_pool', mode: nextMode });
          setMode(nextMode);
          setAmountStr('');
          setError(null);
          setSuccess(null);
        }}
      />

      <StabilityPoolActionField
        mode={mode}
        connected={wallet.connected}
        state={actionState}
        amountStr={amountStr}
        setAmountStr={setAmountStr}
        onModeChange={(next) => {
          captureEvent('transaction_mode_changed', { context: 'stability_pool', mode: next });
          setMode(next);
          setAmountStr('');
          setError(null);
          setSuccess(null);
        }}
      />

      {/* Many visitors arrive from the landing calculator with no FUSD to deposit. */}
      {mode === 'deposit' && (!wallet.connected || position.data?.walletBalance === 0n) && (
        <p className="pool__need">
          No FUSD yet?{' '}
          <Link href="/#borrow" onClick={() => captureEvent('product_cta_clicked', { product: 'borrow', source: 'earn_no_fusd', destination: '/#borrow' })}>
            Borrow it against your SPY →
          </Link>
        </p>
      )}

      {amountStr.trim() && validationError && <p className="swap__over">{validationError}</p>}
      <details className="swap__note">
        <summary>What the pool actually does</summary>
        <p>The pool earns from two sources.</p>
        <ul>
          <li><b>Borrower interest.</b> A share of the interest borrowers pay goes to depositors as FUSD.</li>
          <li><b>Liquidations.</b> When a position is liquidated, the pool repays its debt and receives its SPY at a discount.</li>
        </ul>
      </details>

      {error && (
        <div className="swap__error" role="alert">
          <p className="warn">Transaction failed.</p>
          <p className="swap__error-explanation">{error}</p>
        <ErrorSupport />
        </div>
      )}
      {success && <p className="swap__success" role="status">{success}</p>}
      {txHash && (
        <p className="swap__usd">
          <a href={`${robinhoodTestnet.blockExplorers.default.url}/tx/${txHash}`} target="_blank" rel="noreferrer">
            {pending ? 'View pending transaction ↗' : 'View transaction ↗'}
          </a>
        </p>
      )}

      <Button
        variant="primary"
        disabled={wallet.connected && (pending || position.isLoading || position.isError || Boolean(validationError) || rewardsBlocked)}
        onClick={() => void transact(mode)}
      >
        {buttonLabel}
      </Button>

    </div>
  );
}
