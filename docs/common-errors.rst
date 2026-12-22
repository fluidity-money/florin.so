:last-updated: 2026-12-22

Common errors and what they mean
================================

The following are potential issues that could happen as you use Florin. If the issues
persist past the suggested fix, then you should reach out to support via the bottom right
button of this screen.

When contacting support, include the page, intended action, exact error, network, and
transaction hash if available. Never share your seed phrase, private key, account secret,
or a full browser-storage export.

Wallet connection, authorization and network
--------------------------------------------

No browser wallet found
~~~~~~~~~~~~~~~~~~~~~~~

Florin cannot find a wallet provider in this browser.

**What to do:** Open Florin in a browser with your wallet extension enabled, or
use your wallet's browser or another connection option offered by Connect.
Unlock the wallet and reconnect.

Wallet unavailable or connection failed
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The wallet connection could not initialize or complete.

**What to do:** Open and unlock your wallet, check for a pending connection
request, and retry Connect. If necessary, reload Florin and reconnect. If the
same failure persists, contact support with the wallet name and browser version.

No wallet is connected
~~~~~~~~~~~~~~~~~~~~~~

An action needs a connected account before Florin can read balances or request
a signature. See ``Connect a wallet first.``

**What to do:** Select Connect, choose the intended wallet, and approve account
access. Verify the displayed address before entering or submitting amounts.

Displayed account is not authorized by the connected wallet (4100)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The wallet has not granted Florin access to the account displayed in the app.

**What to do:** Disconnect and reconnect your wallet. In the wallet's site
permissions, allow Florin to access the intended account, then check that the
addresses in Florin and your wallet match.

Wallet request or permit signature rejected (4001)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Your wallet declined a transaction or request. This may appear as ``Transaction
cancelled.`` or ``Permit signature cancelled.`` A rejected request was not submitted, but
earlier steps in a multi-step action may already have completed.

**What to do:** If the rejection was intentional, no further action is needed. Otherwise,
review the requested action and retry, approving only the request you intended. Rejecting
a permit does not automatically switch to an approval.

Could not switch network or add the unknown network (4902)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The wallet could not switch to the network required by Florin. The current application
uses Robinhood Chain Testnet.

**What to do:** Accept the app's network switch request in your wallet and check its
selected network. Reconnect if switching does not update Florin. Report a persistent
failure rather than using unverified RPC settings.

Wallet balances or live wallet state could not be loaded
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Florin could not read current balances or prepare the wallet state. Missing
figures do not mean your balance is zero.

**What to do:** Check your connection, selected network and account, then reload and wait
for balances to load. Contact support if the reads continue failing.

Insufficient ETH for liquidator compensation and network fees
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Opening a position requires liquidator compensation of 0.001 ETH, funded using ETH as
required by the opening flow, as well as native ETH for network fees.

**What to do:** Make sure the connected account has 0.001 ETH as requested by the form on
the correct network. Leave native ETH available for all steps, not just the compensation.
WETH alone cannot pay network fees.

Transaction preparation, approval and confirmation
--------------------------------------------------

Contract simulation or gas estimation failed
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Florin or your wallet could not establish that the proposed transaction would
succeed. A contract restriction, changed quote or failed RPC read can cause this.

**What to do:** Read the underlying error and use the matching fix below. Refresh
the quote and review balances, collateral limits and market status. Do not bypass
simulation or simply raise the gas limit to force a transaction that reverts.

Transaction cancelled or replaced by a different wallet transaction
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

A different transaction used the same wallet nonce, so Florin cannot treat the
original request as completed. A wallet cancellation is itself a transaction.

**What to do:** Inspect the original and replacement transactions in your wallet
or explorer. Wait for their status to resolve and refresh the position before
retrying. Do not submit a duplicate action while its outcome is uncertain.

Transaction submitted but confirmation could not be obtained
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

A connection problem or timeout interrupted receipt tracking. The transaction
may still be pending or may already have succeeded.

**What to do:** Open the transaction link and check the receipt. If successful,
refresh Florin and allow indexing to catch up. If pending, monitor it in your
wallet. Retry the action only after establishing that it did not succeed.

Position opening, adjustment, rate change or closure reverted
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The contract rejected the action. Prices, debt, fees, permissions or market
conditions may have changed since the form was reviewed.

**What to do:** Confirm the failed receipt, refresh the position and quote, and
apply the fix for any specific reason in the error details. Review all amounts
again before submitting. If no reason is available or the failure repeats,
contact support with the transaction hash rather than repeatedly paying gas.

Wallet balance or SPY allowance changed before submission
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

A fresh read no longer matches the balance or approval used to prepare the form.

**What to do:** Wait for other wallet transactions to finish, refresh, and reduce
the deposit if your balance decreased. If Florin requests a new approval, review
and complete it through the app before continuing.

Contract revert has no decoded reason or only an error selector
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The wallet or app cannot translate the contract's response into a useful
message.

**What to do:** Stop repeated submissions and send support the exact error,
transaction hash if available, and intended action.

Market pauses, safety mode and oracle availability
--------------------------------------------------

Market is paused: StockPaused() or StockMarketPaused()
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The onchain market pause prevents restricted actions such as opening positions,
additional borrowing and collateral withdrawals. Florin markets are 24/5 markets, and
are not active on certain US holidays. You can play with the
:doc:`market-hours-interactive-calendar` to see.

**What to do:** Wait until the onchain pause is lifted before retrying a restricted
action. To reduce risk, check whether adding collateral or repaying debt is
available for your position. If the display says the market is open but the
contract still rejects the action, refresh and report a persistent mismatch.

SPY oracle reports a new failure or returns an invalid price
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Florin cannot safely value collateral with a read on-chain.

**What to do:** Wait for valid price reads and refresh before reviewing a new
transaction. Review connectivity to the Robinhood RPC.

Oracle or display price unavailable
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The price source used by the page did not return usable data.

**What to do:** Check connectivity and reload. Wait for the required live quote
before submitting.

Borrowing branch is shut down
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The branch has stopped accepting some operations. This is different from a normal
market-hours pause.

**What to do:** Contact support for the branch's status and supported ways to manage or
settle an existing position.

Safety mode restricts borrowing and collateral withdrawals
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The SPY branch's total collateral ratio is below its critical threshold.
Operations must satisfy system-wide restrictions as well as your own position's
collateral requirement; technical details may include ``TCRBelowCCR()``.

**What to do:** Reduce the proposed borrowing or withdrawal and review the
updated limits. Adding collateral or repaying debt can improve collateralization
if the app permits the action. Otherwise, wait until the system permits the
operation; a healthy individual position does not bypass branch limits.

Safety-mode inputs are invalid or the snapshot is unavailable or expired
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Florin could not obtain a consistent, recent safety-mode snapshot. Messages can
mention an unavailable or changed block, invalid inputs, or an expired read.

**What to do:** Refresh and wait for a new snapshot before reviewing the action.
If the problem persists, contact support.

Opening a borrowing position
----------------------------

Missing, invalid or nonpositive collateral or borrowing amount
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The form needs valid positive token amounts before it can prepare a position.

**What to do:** Check that the selected loan token matches the amount you intended to
receive, then review the resulting debt.

Insufficient SPY balance for the collateral deposit
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The connected wallet does not hold the SPY needed for the proposed deposit.

**What to do:** Lower the deposit or obtain the correct SPY token on the required
network. Check the connected account and let pending transfers confirm before
refreshing. A similarly named token on another network will not satisfy the check.

Loan does not meet the minimum FUSD debt
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The borrowing flow requires at least 1,000 FUSD of borrowing. For USDG borrowing,
the underlying debt is still denominated in FUSD; the USDG output is not the
minimum-debt test,

**What to do:** Increase the borrowing amount only if the resulting debt and
risk suit you, and supply sufficient collateral.

Interest rate is below the minimum or above the maximum
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The frontend accepts annual interest rates from 0.5% to 250%. The contracts also
enforce interest-rate limits.

**What to do:** Choose a rate within the displayed range, then review the updated
cost and upfront fee.

Position would fall below the minimum collateral ratio including fees
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The collateral must cover the full resulting debt, including fees.

**What to do:** Add collateral or borrow less, then review the refreshed ratio,
liquidation price and fee. If the oracle is unavailable, wait for it to recover
rather than changing amounts against an unknown price.

Borrow amount exceeds the individual or branch borrowing limit
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The requested amount exceeds either your collateral-backed capacity or the
capacity available under the branch's system-wide constraints.

**What to do:** Refresh the form and use its current Max or enter a lower amount.
Adding collateral may help the individual limit, but does not guarantee branch
capacity.

Opening limits are unavailable, stale or based on a changed block
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Florin could not verify current opening capacity against a consistent block.
This includes ``Opening block unavailable`` and ``Opening block changed``.

**What to do:** Refresh and wait for the limits to load. If reads keep failing, contact
support.

No opening amount satisfies the minimum debt and collateral limits
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

With the chosen collateral and fees, no amount at the form's supported precision
fits both the minimum borrowing requirement and the maximum safe borrowing limit.

**What to do:** Increase collateral if you want to proceed and can support the
additional exposure. Otherwise, leave the position unopened. Lowering borrowing
below the minimum will not solve this combination of constraints.

Exact opening maximum could not be resolved
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The exact-Max calculation could not find or verify a valid result. Related
messages can mention invalid opening-capacity or solver inputs.

**What to do:** Refresh the quote. For ``Exact opening Max could not be resolved``,
try a smaller collateral amount as the message suggests and review the new
limits. If ordinary amounts still fail, report the inputs and error to support.

Upfront fee quote is unavailable or the fee model changed
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Florin cannot verify the fee needed to calculate the complete opening debt.

**What to do:** Reload and wait for a fresh fee quote. If ``Opening fee model
changed`` persists, contact support; guessing a fee or accepting an unverified
maximum is not a safe workaround.

Upfront fee increased beyond the reviewed maximum
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The fresh fee exceeds the limit attached to the transaction you reviewed. This
can appear as ``UpfrontFeeTooHigh()``.

**What to do:** Refresh and review the new fee and total debt. Submit a new
transaction only if you accept those amounts. Reduce borrowing or add collateral
if the updated fee would otherwise make the position unsafe.

Opening hint lookup failed
~~~~~~~~~~~~~~~~~~~~~~~~~~

Florin could not find the onchain insertion hints needed to place the position
in the interest-rate ordering. RPC gas limits or failed reads can cause this.

**What to do:** Retry after refreshing. The app handles its lookup fallback; you
do not need to supply hints or raise your transaction gas limit. Contact support
if the lookup continues failing before the wallet submission step.

SPY permits and deployment verification
---------------------------------------

Permit signature is unsupported, invalid or expired
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The permit authorizing SPY use could not be accepted. Technical details may
mention recovery parity, an expired deadline or an invalid signature.

**What to do:** Check the connected account and network, refresh, and sign a
fresh request through Florin. Do not reuse an old signature. If a freshly signed
request still fails, report the wallet type and error without sharing the
signature itself.

Permit domain or deployment verification failed
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Messages such as ``Unsupported SPY permit domain``, ``SPY permit domain separator
mismatch`` or ``Unsupported GasCompZapper deployment`` mean a security check
failed. A wrong permit network or unreadable deployment can also block the flow.

**What to do:** Stop signing, verify that you are using the official Florin app
and expected network, then reload. If it persists, contact support. Do not
change the spender, construct a manual permit, or grant extra approvals to
bypass these checks. A failed RPC-network check may require an operator fix,
not another wallet network switch.

Managing and closing existing positions
---------------------------------------

Position is missing, unavailable or still waiting for indexing
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The app may show ``Unable to load position``, ``No position found`` or
``Position not available``. A recently confirmed position can take time to appear
in the indexer.

**What to do:** Confirm that the owning wallet is connected, use Retry where
offered, and check the opening transaction receipt. If successful, allow indexing
to catch up and refresh. Do not open a duplicate position merely because the
first one is not displayed. Send support the receipt if it remains missing.

Position belongs to an unsupported deployment or is no longer open
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The live read does not identify a position this editor can manage. It may have
been closed, liquidated or changed since the page loaded; an unsupported
TroveManager is a separate deployment-compatibility issue.

**What to do:** Return to your positions list and refresh. Check recent activity
and ownership before trying another action. For an unsupported deployment,
contact support rather than changing the contract address in a wallet request.

Live position data is unavailable or invalid
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Florin cannot safely calculate an adjustment from the current debt, collateral
and oracle price, so actions may be disabled.

**What to do:** Wait for live data, then refresh. Do not rely solely on cached
position figures. Report persistent invalid amounts or oracle errors; entering
a smaller amount cannot repair a broken price or position read.

Deposit, withdrawal, borrowing or repayment amount must be positive
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

No effective change has been entered, or the amount is not valid for the selected
action. The contract may reject an empty adjustment as ``ZeroAdjustment()``.

**What to do:** Select the intended action and enter a positive amount. Check
that you have not left an old value in a different action's form before submitting.

Collateral withdrawal exceeds the position balance or collateralization limit
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

A withdrawal cannot take more SPY than the position holds or leave the remaining
debt insufficiently collateralized. Technical details may include
``CollWithdrawalTooHigh()``.

**What to do:** Reduce the withdrawal to the refreshed allowed amount. Repaying
debt may increase what can be withdrawn, subject to market and branch restrictions.
To withdraw all remaining collateral, use the supported close flow and meet its
repayment requirements instead of trying to empty an open position.

Insufficient FUSD balance to repay or close the position
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The wallet does not have the FUSD required by the selected action. Debt can
increase through accrued interest; USDG is not a substitute for FUSD repayment.

**What to do:** Refresh the live debt and wallet balance. Obtain enough FUSD for
closure, or reduce a partial repayment within the permitted range. For eligible
Multiply positions, review the collateral-funded repayment option if offered.
Keep native ETH available for gas.

Partial repayment would leave debt below the protocol minimum
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

An open position must retain the required minimum debt. A repayment can fail
even when you hold enough FUSD if it would leave less than that minimum.

**What to do:** Reduce the partial repayment to the amount the form permits, or
choose the close-position flow and repay the complete live debt. Do not split
the same disallowed repayment into smaller transactions.

Position update needs review
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Florin's pre-submission check found that the proposed adjustment, including any
upfront fee, would leave the position below 110% collateralization, or that the
SPY oracle price is unavailable. Technical details may say ``This change,
including any upfront fee, would put the position below 110% collateralization,
or the SPY oracle is unavailable.``

This can happen after selecting **Max** for a collateral withdrawal. Max uses
the debt and price loaded at that moment; Florin checks fresh values before
submitting. Accrued interest or a price change can reduce the permitted withdrawal
in the meantime. This validation error does not submit a transaction or disconnect
your wallet.

**What to do:** Refresh the position and wait for a valid oracle price. Select
**Max** again or reduce the withdrawal, then review the updated collateralization
before retrying. For an adjustment that also changes debt, borrow less, add
collateral or repay debt as appropriate. Reconnecting your wallet is not required
for this error.

Rate-change fee is unavailable or would make the position unsafe
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The app cannot verify the rate-change fee, or adding it to the debt would breach
the position's collateral requirement.

**What to do:** Wait for a valid fee quote. If the quoted fee is too large for the
position, add collateral or repay debt before reconsidering the rate change.
Review the new quote rather than forcing the transaction with an old fee limit.

Leverage and collateral-funded repayment
----------------------------------------

Leverage is not configured or deployment verification failed
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The Multiply flow cannot use or verify the configured leverage contracts. An
exchange token or scale mismatch is also a configuration failure, not a balance
problem.

**What to do:** Verify the network and reload the official app. If Multiply
remains unavailable, contact support and wait for a verified deployment. Do not
replace contract addresses or approve another exchange to bypass the check.

FUSD-to-SPY loop quote is unavailable or invalid
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Florin could not calculate the flash loan and swap used to build the leveraged
position. Invalid oracle data, invalid flash-loan amounts and numeric overflows
can appear in the technical details.

**What to do:** Check the entered deposit and leverage for accidental extreme
values, then refresh. If a normal amount still fails or the oracle is invalid,
stop and report the problem.

Loop borrowing is below minimum debt
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The selected deposit and leverage would borrow less than the required 1,000 FUSD.

**What to do:** Increase the deposit or reconsider the leverage only if the
resulting exposure is appropriate for you. Otherwise, do not open that loop.
Increasing leverage increases risk and is not a harmless error workaround.

Refreshed leveraged position is unsafe at the fee ceiling
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The refreshed collateral and debt no longer satisfy the minimum ratio when the
allowed upfront fee is included.

**What to do:** Lower leverage or increase your collateral contribution, then
review the new debt, fee and liquidation price. If no permitted combination fits
your intended risk, cancel the opening rather than bypassing the fee ceiling.

Insufficient SPY liquidity for both flash loan and swap
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The configured exchange cannot supply all the SPY required by the loop. The
current deployment's message may call this ``mock SPY liquidity``.

**What to do:** Try a smaller operation and obtain a fresh quote, or wait for
liquidity to become available. If even small operations fail, contact support.
Adding an approval or paying more gas does not create exchange liquidity.

Position is already at the requested leverage
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The selected target produces no leverage adjustment from the current position.

**What to do:** Leave the position unchanged if that is your intended exposure.
Otherwise, select a different target and review the resulting trade and debt
before submitting.

Collateral sale cannot cover the full debt or meet minimum returned collateral
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The proposed sale cannot repay the required FUSD debt or return the minimum
collateral specified by the transaction.

**What to do:** Refresh the repayment quote and review the expected collateral
returned. If available, use wallet FUSD to repay or close instead. If the
collateral-funded route still cannot cover the debt, contact support about
supported options; do not blindly relax the minimum-output protection.

Collateral-funded repayment is unavailable for this position
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The collateral-funded route is supported only for eligible Multiply positions,
not every borrowed position.

**What to do:** Use the wallet-funded FUSD repayment or close flow offered for
your position. If you believe an eligible Multiply position is misidentified,
contact support with the position and opening transaction details.

Borrowing USDG
--------------

USDG amount has invalid syntax, excessive precision or is too large
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The requested output is not a valid token amount for the exchange's supported
precision or numeric range.

**What to do:** Enter a plain positive decimal amount and use no more decimal
places than the error specifies. Remove currency symbols and accidental extra
digits, then review the resulting FUSD debt.

USDG oracle, snapshot or quote is unavailable
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Florin cannot verify the USDG exchange price or obtain a consistent quote. The
error can also report a changed quote block or changed USDG configuration.

**What to do:** Refresh, wait for a valid quote and review the output and FUSD
debt again.

USDG price changed and the reviewed debt no longer covers the output
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The exchange would now return less USDG than requested for the reviewed FUSD
borrowing amount.

**What to do:** Request a fresh quote and accept the revised debt only if it
suits you, or reduce the requested USDG output.

USDG exchange liquidity is insufficient or empty
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The exchange does not hold enough USDG to deliver the requested output.

**What to do:** Reduce the requested output and refresh the quote if some
liquidity remains. If the exchange is empty, wait for liquidity or select another
supported borrowing route.

No USDG output satisfies minimum debt, collateral limits and liquidity
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

No supported output fits all constraints at once: underlying FUSD minimum debt,
collateral-backed borrowing capacity, fees and available USDG liquidity.

**What to do:** Review which limit is binding. More collateral may help borrowing
capacity, while a smaller output may help liquidity only if the minimum debt is
still met.

Stability Pool deposits, withdrawals and rewards
------------------------------------------------

Onchain Stability Pool position could not be loaded
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The app cannot read your current deposit, rewards or the pool total. Actions may be
disabled until these reads succeed.

**What to do:** Check the account, network and connection, then refresh. Contact support
if live reads continue failing.

Stability Pool amount is invalid or exceeds the available balance
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Deposits require a positive amount within your wallet FUSD balance. Withdrawals
must fit your current compounded deposit, which may differ from your original
deposit after pool activity.

**What to do:** Refresh the balances and enter a positive amount within the
current limit, using Max where offered. Obtain more FUSD before depositing more.

Deposit would leave the Stability Pool below its minimum total
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

When the entire pool holds less than 1 FUSD, a deposit must bring its total to
at least 1 FUSD. This is a pool-wide requirement, not a 1 FUSD minimum for every
individual deposit.

**What to do:** Increase the deposit enough to meet the displayed pool-total
requirement if you want to proceed, or wait until the pool total has changed.
Refresh before submitting because other deposits can change the requirement.

Withdrawal would leave the Stability Pool below its minimum total
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The withdrawal must leave at least 1 FUSD in the entire Stability Pool, even if
your personal deposit is large enough for the request.

**What to do:** Reduce the withdrawal to the currently permitted amount or wait
for the pool total to increase. Refresh the limit before retrying. Splitting the
withdrawal into multiple requests does not remove this pool-wide restriction.

No rewards are available to claim or compound
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Claiming requires claimable rewards. Compounding adds FUSD rewards to the deposit;
SPY rewards alone do not provide FUSD to compound.

**What to do:** Refresh your rewards and choose Claim if claimable SPY is available
but no FUSD can be compounded. If there are no eligible rewards, wait rather
than sending a zero-reward transaction.

Stability Pool deposit, withdrawal, compounding or reward claim reverted
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The pool rejected the action, possibly because the deposit, rewards or pool
total changed between review and execution.

**What to do:** Check the failed receipt, refresh live pool data, and apply the
relevant balance, minimum-total or reward fix above. A pool deposit does not
require a separate FUSD approval in this app. If the failure remains unexplained,
send support the transaction hash.

Market data pages
-----------------

Market figures are unavailable, invalid or out of date
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

A failed HTTP or GraphQL request, incomplete response, or invalid indexed value
can leave market totals, rates or APRs missing or stale. Some failures retain
the last-known figures instead of showing an error popup.

**What to do:** Check connectivity and reload or allow the next refresh.

Market totals remain pending after a confirmed transaction
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The app is waiting for the indexer to reach the transaction's block before
replacing the pending totals with indexed figures.

**What to do:** Verify the transaction receipt, wait for indexing and refresh.
Do not repeat a successful transaction to make the totals update. If they remain
pending, send support the confirmed transaction hash and affected page.
