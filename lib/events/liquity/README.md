# Liquity events

This package contains the event-only ABIs and Go decoders used by the Ethereum
log ingestor.

The event definitions were copied from Liquity's `bold` repository at commit
`c8a5a4ee2e9dc024905856b6698a77d849c68c7e`, including the generated frontend
ABIs and the Solidity definitions for events not exposed by the frontend.

The ABI is split because ERC-20 BOLD and ERC-721 Trove NFTs both define
`Approval` and `Transfer` with the same canonical signatures. `UnpackLog`
distinguishes them by indexed-topic count. The ingestor also restricts log
queries and dispatch to named contract settings (`SPN_BOLD_TOKEN_ADDR`,
`SPN_TROVE_NFT_ADDR`, `SPN_ACTIVE_POOL_ADDR`, etc.; see the root README).
There is no address-list environment variable. The ingestor checks named token
roles as well as indexed-topic counts: ordinary ERC-20 transfers, including
Yearn vault shares, cannot be mistaken for BOLD events.

## Governance indexing deployment

`governance-abi.json` is an event-only ABI transcribed from
`florin-contracts/contracts/src/GovernanceUpgradeFlowThrough.sol` and
`IERC1967.Upgraded`. The three operation digests are non-indexed bytes32 values,
stored as 0x-prefixed, 66-character strings in HASH columns. Upgraded's
implementation is indexed and stored as a lowercase ADDRESS. StorageWiped has
no payload. These events use the same database envelope as other Liquity events.

Before starting the updated ingestor, apply the forward dbmate migration
`db/migrations/1794918000-governance_events.sql` using the deployment database's
normal migration procedure (`dbmate --migrations-dir db/migrations up` from the
repository root, with the correct DATABASE_URL). Do not rely on editing or
reapplying the original Liquity tables migration.

Set the optional `SPN_GOVERNANCE_ADDR` to the governance **proxy address**.
Execution through delegatecall emits logs at the proxy, not at the implementation
address. Leave it blank on deployments without governance. Upgraded events from
named Liquity contracts remain indexed; events from unconfigured emitters are
ignored. Do not configure an implementation address as a second emitter.

Deploying the new filter does not recover governance logs before the current
checkpoint. Recover historical missing events with a controlled backfill,
restricted to these five signatures, the intended proxy addresses, and an
explicit historical block range. Coordinate with live ingestion to avoid range
overlap. The shared envelope now stores the RPC log index, and each original
event table definition enforces UNIQUE (transaction_hash, log_index). Distinct
logs in one transaction remain valid. Inserts do not suppress conflicts: replaying
an existing identity fails and rolls back the ingestion transaction, including
its checkpoint update. Do not blindly rewind the shared checkpoint.

These are edits to the original table definitions, not an upgrade migration.
Already-created databases must be upgraded separately before deploying this
writer: recover real historical log indices, resolve duplicate records, and then
enforce NOT NULL and uniqueness. Do not fabricate indices or default them to zero.
The key assumes a single-chain database; it does not implement reorg handling.
Validate backfill counts against RPC logs before resuming normal operation.
