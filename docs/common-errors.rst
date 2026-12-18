Common errors and what they mean
================================

Wallet connection, authorization and network
--------------------------------------------

No browser wallet found and Reown is not configured
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Wallet unavailable or connection failed
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

No wallet is connected
~~~~~~~~~~~~~~~~~~~~~~

Displayed account is not authorized by the connected wallet (4100)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Wallet request or permit signature rejected (4001)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Could not switch to Robinhood Testnet or add the unknown network (4902)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Wrong network for collateral permits or USDG borrowing
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Wallet balances or live wallet state could not be loaded
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Insufficient ETH for liquidator compensation and network fees
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Transaction preparation, approval and confirmation
--------------------------------------------------

ETH wrapping transaction reverted
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

WETH approval transaction reverted
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

SPY approval transaction reverted
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Contract simulation or gas estimation failed
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Transaction cancelled or replaced by a different wallet transaction
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Transaction submitted but confirmation could not be obtained
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Position opening, adjustment, rate change or closure reverted
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Wallet balance or SPY allowance changed before submission
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Contract revert has no decoded reason or only an error selector
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Market pauses, safety mode and oracle availability
--------------------------------------------------

Market is paused: StockPaused() or StockMarketPaused()
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Onchain market pause differs from the display-only holiday calendar
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

SPY oracle reports a new failure or returns an invalid price
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Oracle or display price unavailable
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Borrowing branch is shut down
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Safety mode restricts borrowing and collateral withdrawals
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Safety-mode inputs are invalid or the snapshot has expired
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Safety-mode block is unavailable or changed during the read
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Opening a borrowing position
----------------------------

Missing or nonpositive SPY collateral or borrowing amount
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Insufficient SPY balance for the collateral deposit
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Loan does not meet the minimum FUSD debt
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Interest rate is below the minimum or above the maximum
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Position would fall below the minimum collateral ratio including fees
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Borrow amount exceeds the individual or branch borrowing limit
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Opening limits are unavailable or stale
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Opening block is unavailable or changed before submission
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Opening capacity or exact-maximum solver inputs are invalid
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

No opening amount at cent precision satisfies minimum debt and collateral limits
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Exact opening maximum could not be resolved
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Upfront fee quote is unavailable or the fee model changed
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Upfront fee increased beyond the reviewed maximum
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Opening hint lookup exceeds the RPC gas cap
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Opening hint lookup and its paginated fallback both failed
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

SPY permits and deployment verification
---------------------------------------

Unsupported permit signature or recovery parity
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Unsupported SPY permit domain
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

SPY permit domain separator mismatch
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Unsupported GasCompZapper deployment
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Robinhood Testnet contracts could not be read or verified
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Managing and closing existing positions
---------------------------------------

Position belongs to an unsupported TroveManager deployment
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Position is no longer open
~~~~~~~~~~~~~~~~~~~~~~~~~~

Live position data is unavailable and actions are disabled
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Position data contains an invalid oracle price or negative amounts
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Deposit, withdrawal, borrowing or repayment amount must be positive
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Collateral withdrawal exceeds the position balance or collateralization limit
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Insufficient FUSD balance to repay or close the position
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Partial repayment would leave debt below the protocol minimum
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Adjustment including upfront fees would make the position unsafe
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Position is managed by an interest-rate batch
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Interest rate is unchanged
~~~~~~~~~~~~~~~~~~~~~~~~~~

Live interest-rate settings changed before submission
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Rate-change fee is unavailable or would make the position unsafe
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Leverage and collateral-funded repayment
----------------------------------------

Leverage is not configured for this deployment
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Leverage deployment contracts could not be verified
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

FUSD-to-SPY loop quote is unavailable
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Loop borrowing is below minimum debt
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Refreshed leveraged position is unsafe at the fee ceiling
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Flash-loan amount is invalid or outside the uint256 range
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Testnet exchange token or scale mismatch
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Testnet exchange oracle price is invalid or overflows
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Leverage quote overflows
~~~~~~~~~~~~~~~~~~~~~~~~

Insufficient testnet SPY liquidity for both flash loan and swap
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Position is already at the requested leverage
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Collateral sale cannot cover the full debt or meet minimum returned collateral
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Collateral-funded repayment is unavailable for a non-Multiply position
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Borrowing USDG
--------------

USDG borrowing is not configured or the zapper address is invalid
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

USDG zapper or exchange wiring does not match the SPY branch
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Unsupported USDG exchange decimals or scales
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

USDG amount has invalid syntax, excessive precision or exceeds uint256
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

USDG oracle price is invalid
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

USDG configuration changed before submission
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

USDG snapshot or quote is unavailable
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

USDG quote block changed
~~~~~~~~~~~~~~~~~~~~~~~~

USDG price changed and the reviewed FUSD debt no longer covers the output
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

USDG zapper FUSD allowance is insufficient or missing
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

USDG exchange liquidity is insufficient or empty
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

No USDG output satisfies minimum FUSD debt, collateral limits and liquidity
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Stability Pool deposits, withdrawals and rewards
------------------------------------------------

Onchain Stability Pool position could not be loaded
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Stability Pool deposit or withdrawal amount must be positive
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Stability Pool deposit exceeds the wallet FUSD balance
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Stability Pool withdrawal exceeds the compounded deposit
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Deposit would leave the Stability Pool below its minimum total
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Withdrawal would leave the Stability Pool below its minimum total
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

No rewards are available to claim or compound
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Stability Pool deposit, withdrawal, compounding or reward claim reverted
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Market data, position indexing and previews
-------------------------------------------

GraphQL request failed with an HTTP error or GraphQL errors
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

GraphQL returned no data, invalid data or partial market data
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Indexed position data is invalid or contains non-finite numbers
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Confirmed position is still waiting for indexing
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Market totals remain pending until the indexer reaches the transaction block
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Market average interest rate, Stability Pool APR, size or coverage is unavailable
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Swap and liquidity actions are disabled on the preview-only page
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Swap estimates or token balances are unavailable
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Vault figures are fictitious previews rather than live investment balances
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Vault strategy slug was not found
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Account service and authentication
----------------------------------

Account authority address is missing or invalid
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Wallet already has a Superposition account
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Account creation returned no result or no secret
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Account service returned an invalid transaction hash
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Account-based opening is unreleased or not implemented
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Account owner is not a valid EOA address
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Authorization header is malformed or bearer secret is invalid or unknown
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Account permit or authorization signature has invalid v, r or s
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Account opening asset, collateral, owner or owner index is invalid
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Account opening debt, insertion hints, interest rate or maximum upfront fee is invalid
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Account add-manager or remove-manager address is invalid
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Account calldata value is negative, too large or incorrectly encoded
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Account permit, WETH funding, approval or opening calldata could not be prepared
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Account creation transaction failed or account secret could not be stored
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

GraphQL backend, support queries and indexing
---------------------------------------------

Support question text is too long or question submission is rate-limited
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Invalid owner or support address in a GraphQL query
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Support transaction limit is nonpositive or exceeds 100, or offset is negative
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Support transaction block bounds are negative or reversed
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Borrow details, open positions, earn rewards or APR database query failed
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Database numeric value or interest rate could not be formatted
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Price feed lookup failed
~~~~~~~~~~~~~~~~~~~~~~~~

MCR RPC or BorrowerOperations address is not configured
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

MCR lookup failed or returned an invalid response length
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Support borrow details or transaction history could not be queried
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Support event type is unknown or event data could not be decoded
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Support event human-readable value exceeds the GraphQL Float range
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Backend RPC, database connection or contract addresses are misconfigured
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

GraphQL service has no active listener or has stopped
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Indexer cannot retrieve a block header or detects a hash, number or timestamp mismatch
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Indexer cannot decode contract logs or required event topics are missing
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Indexer cannot insert events or update its checkpoint
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Interest updater cannot read ActivePool or StabilityPool state
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

User-tagging request or mutation failed or returned an invalid tag
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

BorrowerOperations custom contract errors
-----------------------------------------

IsShutDown()
~~~~~~~~~~~~

TCRNotBelowSCR()
~~~~~~~~~~~~~~~~

ZeroAdjustment()
~~~~~~~~~~~~~~~~

NotOwnerNorInterestManager()
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

TroveInBatch()
~~~~~~~~~~~~~~

TroveNotInBatch()
~~~~~~~~~~~~~~~~~

InterestNotInRange()
~~~~~~~~~~~~~~~~~~~~

BatchInterestRateChangePeriodNotPassed()
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

DelegateInterestRateChangePeriodNotPassed()
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

TroveExists()
~~~~~~~~~~~~~

TroveNotOpen()
~~~~~~~~~~~~~~

TroveNotActive()
~~~~~~~~~~~~~~~~

TroveNotZombie()
~~~~~~~~~~~~~~~~

TroveWithZeroDebt()
~~~~~~~~~~~~~~~~~~~

UpfrontFeeTooHigh()
~~~~~~~~~~~~~~~~~~~

ICRBelowMCR()
~~~~~~~~~~~~~

ICRBelowMCRPlusBCR()
~~~~~~~~~~~~~~~~~~~~

RepaymentNotMatchingCollWithdrawal()
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

TCRBelowCCR()
~~~~~~~~~~~~~

DebtBelowMin()
~~~~~~~~~~~~~~

CollWithdrawalTooHigh()
~~~~~~~~~~~~~~~~~~~~~~~

NotEnoughBoldBalance() in BorrowerOperations and TroveManager
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

InterestRateTooLow()
~~~~~~~~~~~~~~~~~~~~

InterestRateTooHigh()
~~~~~~~~~~~~~~~~~~~~~

InterestRateNotNew()
~~~~~~~~~~~~~~~~~~~~

InvalidInterestBatchManager()
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

BatchManagerExists()
~~~~~~~~~~~~~~~~~~~~

BatchManagerNotNew()
~~~~~~~~~~~~~~~~~~~~

NewFeeNotLower()
~~~~~~~~~~~~~~~~

CallerNotTroveManager()
~~~~~~~~~~~~~~~~~~~~~~~

CallerNotPriceFeed()
~~~~~~~~~~~~~~~~~~~~

MinGeMax()
~~~~~~~~~~

AnnualManagementFeeTooHigh()
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

MinInterestRateChangePeriodTooLow()
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

NewOracleFailureDetected()
~~~~~~~~~~~~~~~~~~~~~~~~~~

BatchSharesRatioTooLow()
~~~~~~~~~~~~~~~~~~~~~~~~

StockPaused()
~~~~~~~~~~~~~

TroveManager custom errors and redemption failures
--------------------------------------------------

EmptyData()
~~~~~~~~~~~

NothingToLiquidate()
~~~~~~~~~~~~~~~~~~~~

CallerNotBorrowerOperations()
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

CallerNotCollateralRegistry()
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

OnlyOneTroveLeft()
~~~~~~~~~~~~~~~~~~

NotShutDown()
~~~~~~~~~~~~~

ZeroAmount()
~~~~~~~~~~~~

MinCollNotReached(uint256 _coll)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

BatchSharesRatioTooHigh()
~~~~~~~~~~~~~~~~~~~~~~~~~

StockMarketPaused()
~~~~~~~~~~~~~~~~~~~

TroveManager: Unable to redeem any amount
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

CollateralRegistry and RedemptionHelper revert strings
------------------------------------------------------

Token list inequal
~~~~~~~~~~~~~~~~~~

No tokens
~~~~~~~~~

Invalid token
~~~~~~~~~~~~~

Invalid Trove Manager
~~~~~~~~~~~~~~~~~~~~~

CR: Fee exceeded provided maximum
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

CR: Fee would eat up all collateral
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Invalid index
~~~~~~~~~~~~~

Max fee percentage must be between 0.5% and 100%
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

CollateralRegistry: Amount must be greater than zero
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Wrong number of registries
~~~~~~~~~~~~~~~~~~~~~~~~~~

TroveManager mismatch
~~~~~~~~~~~~~~~~~~~~~

Invalid AddressesRegistry
~~~~~~~~~~~~~~~~~~~~~~~~~

Redeemed amount must be non-zero
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Wrong _minCollRedeemed length
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Insufficient collateral redeemed
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Manager authorization and ownership contract errors
---------------------------------------------------

EmptyManager()
~~~~~~~~~~~~~~

NotBorrower()
~~~~~~~~~~~~~

NotOwnerNorAddManager()
~~~~~~~~~~~~~~~~~~~~~~~

NotOwnerNorRemoveManager()
~~~~~~~~~~~~~~~~~~~~~~~~~~

Ownable: caller is not the owner
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Ownership transfer to the zero address reverts without a reason
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

AddressesRegistry configuration errors
--------------------------------------

InvalidCCR()
~~~~~~~~~~~~

InvalidMCR()
~~~~~~~~~~~~

InvalidBCR()
~~~~~~~~~~~~

InvalidSCR()
~~~~~~~~~~~~

SPPenaltyTooLow()
~~~~~~~~~~~~~~~~~

SPPenaltyGtRedist()
~~~~~~~~~~~~~~~~~~~

RedistPenaltyTooHigh()
~~~~~~~~~~~~~~~~~~~~~~

Price feed contract errors and guards
-------------------------------------

Stock-token pause remains active during otherwise open market hours
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Sequencer outage exceeds the oracle grace period
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Oracle or sequencer feed call reverts
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Oracle failure or governance shutdown switches the branch to its last good price
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

InsufficientGasForExternalCall()
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

SPYPriceFeed holiday words are empty and deployment reverts without a reason
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Oracle decimals or price-source state violates a price-feed assertion
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ActivePool, DefaultPool and collateral surplus revert strings
-------------------------------------------------------------

ActivePool: Caller is neither BO nor Default Pool
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ActivePool: Caller is neither BorrowerOperations nor TroveManager nor StabilityPool
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ActivePool: Caller is not BorrowerOperations nor StabilityPool
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ActivePool: Caller is neither BorrowerOperations nor TroveManager
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ActivePool: Caller is not TroveManager
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

DefaultPool: Caller is not the ActivePool
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

DefaultPool: Caller is not the TroveManager
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

CollSurplusPool: No collateral available to claim
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

CollSurplusPool: Caller is not Borrower Operations
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

CollSurplusPool: Caller is not TroveManager
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

StabilityPool contract revert strings
-------------------------------------

Withdrawal must leave totalBoldDeposits >= MIN_BOLD_IN_SP
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

P must never decrease to 0
~~~~~~~~~~~~~~~~~~~~~~~~~~

StabilityPool: Caller is not ActivePool
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

StabilityPool: Caller is not TroveManager
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

StabilityPool: User must have a non-zero deposit
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

StabilityPool: User must have no deposit
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

StabilityPool: Amount must be non-zero
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

SortedTroves and read-helper revert strings
-------------------------------------------

SortedTroves: List already contains the node
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

SortedTroves: _id cannot be the root node's ID
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

SortedTroves: List does not contain the id
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

SortedTroves: Must use removeFromBatch() to remove batched node
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

SortedTroves: Must not reInsert() batched node
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

SortedTroves: _troveId cannot be the root node's ID
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

SortedTroves: _batchId cannot be zero
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

SortedTroves: Must use remove() to remove non-batched node
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

SortedTroves: List does not contain the batch
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

SortedTroves: Caller is not BorrowerOperations nor TroveManager
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

SortedTroves: Caller is not BorrowerOperations
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Invalid collateral index in DebtInFrontHelper or MultiTroveGetter
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

BoldToken and TroveNFT contract revert strings
----------------------------------------------

BoldToken: Cannot transfer tokens directly to the Bold token contract or the zero address
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

BoldToken: Caller is not BO or AP
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

BoldToken: Caller is neither CR nor BorrowerOperations nor TroveManager nor StabilityPool
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

BoldToken: Caller is not the StabilityPool
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

TroveNFT: Caller is not the TroveManager contract
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Zapper and exchange contract errors
-----------------------------------

BZ: Zapper is not receiver for this trove
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

GCZ: Wrong coll branch
~~~~~~~~~~~~~~~~~~~~~~

GCZ: Wrong ETH
~~~~~~~~~~~~~~

GCZ: Cannot choose interest if joining a batch
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

GCZ: Sending ETH failed
~~~~~~~~~~~~~~~~~~~~~~~

GCZ: Caller not FlashLoan provider
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

GCZ: Not enough collateral received
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

GCZ: Not enough BOLD obtained to repay
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

LZ: Wrong amount of ETH
~~~~~~~~~~~~~~~~~~~~~~~

LZ: Cannot choose interest if joining a batch
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

LZ: Caller not FlashLoan provider
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

USDGZapper: insufficient output
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

InvalidAmount()
~~~~~~~~~~~~~~~

UnauthorizedCallback()
~~~~~~~~~~~~~~~~~~~~~~

IncompleteSwap()
~~~~~~~~~~~~~~~~

InsufficientOutput()
~~~~~~~~~~~~~~~~~~~~

GovernanceUpgradeFlowThrough execution errors
---------------------------------------------

ExecutionFailed(bytes error)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Queue authorization: not multisig
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Cancellation or execution authorization: Not multisig
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

delegatecall failed
~~~~~~~~~~~~~~~~~~~

No operations to cancel
~~~~~~~~~~~~~~~~~~~~~~~

No operations to execute
~~~~~~~~~~~~~~~~~~~~~~~~

Bad current operation hash
~~~~~~~~~~~~~~~~~~~~~~~~~~

Not time to run the scheduled operation
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Only a single operation can wipe
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Delegatecall implementation has no code and reverts without a reason
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Governance target has no code: target has no code
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

NFT metadata contract revert strings
------------------------------------

FixedAssetReader: Invalid input
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Utils: Unbalanced Arrays
~~~~~~~~~~~~~~~~~~~~~~~~

Utils: Array too short
~~~~~~~~~~~~~~~~~~~~~~

Utils: precision invalid
~~~~~~~~~~~~~~~~~~~~~~~~

Inherited ERC20 and permit revert strings
-----------------------------------------

ERC20: decreased allowance below zero
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ERC20: transfer from the zero address
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ERC20: transfer to the zero address
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ERC20: transfer amount exceeds balance
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ERC20: mint to the zero address
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ERC20: burn from the zero address
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ERC20: burn amount exceeds balance
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ERC20: approve from the zero address
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ERC20: approve to the zero address
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ERC20: insufficient allowance
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ERC20Permit: expired deadline
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ERC20Permit: invalid signature
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ECDSA: invalid signature
~~~~~~~~~~~~~~~~~~~~~~~~

ECDSA: invalid signature length
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ECDSA: invalid signature 's' value
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Inherited ERC721 ownership and transfer revert strings
------------------------------------------------------

ERC721: address zero is not a valid owner
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ERC721: invalid token ID
~~~~~~~~~~~~~~~~~~~~~~~~

ERC721: approval to current owner
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ERC721: approve caller is not token owner or approved for all
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ERC721: caller is not token owner or approved
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ERC721: transfer to non ERC721Receiver implementer
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ERC721: mint to the zero address
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ERC721: token already minted
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ERC721: transfer from incorrect owner
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ERC721: transfer to the zero address
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ERC721: approve to caller
~~~~~~~~~~~~~~~~~~~~~~~~~

Token-call, reentrancy and arithmetic dependency failures
---------------------------------------------------------

SafeERC20: permit did not succeed
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

SafeERC20: ERC20 operation did not succeed
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Address: call to non-contract
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

SafeERC20: low-level call failed
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

ReentrancyGuard: reentrant call
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Math: mulDiv overflow
~~~~~~~~~~~~~~~~~~~~~

External token, receiver or exchange reverts are propagated
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Contract assertion failure, checked arithmetic overflow or division by zero
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
