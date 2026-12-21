// Copyright 2026 Fluid Assets Limited BVI. All rights reserved. Use of this
// source code is governed by a BUSL license that can be found in the
// LICENSE file.

package main

import (
	"context"
	"fmt"
	"log"
	"log/slog"
	"math/big"
	"slices"
	"strings"
	"time"

	"github.com/fluidity-money/florin.so/lib/config"
	"github.com/fluidity-money/florin.so/lib/events/liquity"
	"github.com/fluidity-money/florin.so/lib/events/yearn"
	"github.com/fluidity-money/florin.so/lib/heartbeat"
	"github.com/fluidity-money/florin.so/lib/types"

	"github.com/ethereum/go-ethereum"
	ethCommon "github.com/ethereum/go-ethereum/common"
	ethTypes "github.com/ethereum/go-ethereum/core/types"
	"github.com/ethereum/go-ethereum/ethclient"

	"gorm.io/gorm"
)

func liquityTopics() []ethCommon.Hash {
	return []ethCommon.Hash{
		liquity.TopicOperationQueued,
		liquity.TopicOperationExecuted,
		liquity.TopicOperationCancelled,
		liquity.TopicStorageWiped,
		liquity.TopicUpgraded,
		liquity.TopicActivePoolAddressAdded,
		liquity.TopicActivePoolAddressChanged,
		liquity.TopicActivePoolBoldDebtUpdated,
		liquity.TopicActivePoolCollBalanceUpdated,
		liquity.TopicAddManagerUpdated,
		liquity.TopicBUpdated,
		liquity.TopicBaseRateUpdated,
		liquity.TopicBatchUpdated,
		liquity.TopicBatchedTroveUpdated,
		liquity.TopicBoldTokenAddressChanged,
		liquity.TopicBorrowerOperationsAddressAdded,
		liquity.TopicBorrowerOperationsAddressChanged,
		liquity.TopicCollBalanceUpdated,
		liquity.TopicCollSent,
		liquity.TopicCollSurplusPoolAddressChanged,
		liquity.TopicCollTokenAddressChanged,
		liquity.TopicCollateralRegistryAddressChanged,
		liquity.TopicDefaultPoolAddressChanged,
		liquity.TopicDefaultPoolBoldDebtUpdated,
		liquity.TopicDefaultPoolCollBalanceUpdated,
		liquity.TopicDepositOperation,
		liquity.TopicDepositUpdated,
		liquity.TopicGasPoolAddressChanged,
		liquity.TopicHintHelpersAddressChanged,
		liquity.TopicInterestRouterAddressChanged,
		liquity.TopicLastGoodPriceUpdated,
		liquity.TopicHolidayWordUpdated,
		liquity.TopicStockMarketWordUpdated,
		liquity.TopicLastFeeOpTimeUpdated,
		liquity.TopicLiquidation,
		liquity.TopicMetadataNFTAddressChanged,
		liquity.TopicMultiTroveGetterAddressChanged,
		liquity.TopicOwnershipTransferred,
		liquity.TopicPUpdated,
		liquity.TopicPriceFeedAddressChanged,
		liquity.TopicRedemption,
		liquity.TopicRedemptionFeePaidToTrove,
		liquity.TopicRemoveManagerAndReceiverUpdated,
		liquity.TopicSUpdated,
		liquity.TopicScaleUpdated,
		liquity.TopicShutDownFromOracleFailure,
		liquity.TopicSortedTrovesAddressChanged,
		liquity.TopicStabilityPoolAddressAdded,
		liquity.TopicStabilityPoolAddressChanged,
		liquity.TopicStabilityPoolBoldBalanceUpdated,
		liquity.TopicStabilityPoolCollBalanceUpdated,
		liquity.TopicTroveManagerAddressAdded,
		liquity.TopicTroveManagerAddressChanged,
		liquity.TopicTroveNFTAddressChanged,
		liquity.TopicTroveOperation,
		liquity.TopicTroveUpdated,
		liquity.TopicWETHAddressChanged,
		liquity.TopicBoldTokenApproval,
		liquity.TopicBoldTokenTransfer,
		liquity.TopicTroveNFTApprovalForAll,
	}
}

func FilterTopics() []ethCommon.Hash {
	topics := liquityTopics()
	for _, topic := range yearn.FilterTopics() {
		if !slices.Contains(topics, topic) {
			topics = append(topics, topic)
		}
	}
	return topics
}

type IngestorArgs struct {
	Contracts config.C
}

func (a IngestorArgs) addresses() []ethCommon.Address {
	addresses := a.Contracts.LiquityAddresses()
	addresses = append(addresses, a.Contracts.YearnVaultAddress, a.Contracts.YearnVaultFactoryAddress)
	return slices.DeleteFunc(addresses, func(address ethCommon.Address) bool {
		return address == (ethCommon.Address{})
	})
}

func (a IngestorArgs) isLiquityEmitter(address ethCommon.Address) bool {
	for _, emitter := range a.Contracts.LiquityAddresses() {
		if address != (ethCommon.Address{}) && address == emitter {
			return true
		}
	}
	return false
}

func Entry(ingestorPagination int, pollWait int, c *ethclient.Client, db *gorm.DB, args IngestorArgs) {
	IngestPolling(c, db, ingestorPagination, pollWait, args)
}

// IngestPolling by repeatedly polling the RPC for changes to receive log
// updates. Assumes the ethclient is HTTP. Uses IngestBlockRange for the
// heavy lifting.
func IngestPolling(c *ethclient.Client, db *gorm.DB, ingestorPagination, pollWait int, args IngestorArgs) {
	if ingestorPagination <= 0 {
		panic("bad ingestor pagination")
	}
	for {
		from, err := getLastBlockCheckpointed(db)
		if err != nil {
			log.Fatalf("failed to get the last block checkpoint: %v", err)
		}
		to := from + uint64(ingestorPagination)
		slog.Info("latest block checkpoint",
			"from", from,
			"collecting until", to,
		)
		IngestBlockRange(c, db, from, to, args)
		slog.Info("about to sleep before polling again",
			"poll seconds", pollWait,
		)
		heartbeat.Pulse() // Report that we're alive.
		time.Sleep(time.Duration(pollWait) * time.Second)
	}
}

func boundedBlockRange(from, requestedTo, latest uint64) (to, checkpoint uint64, ok bool) {
	to = min(latest, requestedTo)
	if from > to {
		return 0, 0, false
	}
	return to, to + 1, true
}

func IngestBlockRange(c *ethclient.Client, db *gorm.DB, from, requestedTo uint64, args IngestorArgs) {
	latestBlockNo, err := c.BlockNumber(context.Background())
	if err != nil {
		log.Fatalf("failed to get latest block number: %v", err)
	}
	to, checkpoint, ok := boundedBlockRange(from, requestedTo, latestBlockNo)
	if !ok {
		slog.Debug("skipping because checkpoint is ahead of chain head",
			"from", from,
			"latest", latestBlockNo,
		)
		return
	}
	logs, err := c.FilterLogs(context.Background(), ethereum.FilterQuery{
		FromBlock: new(big.Int).SetUint64(from),
		ToBlock:   new(big.Int).SetUint64(to),
		Addresses: args.addresses(),
		Topics:    [][]ethCommon.Hash{FilterTopics()},
	})
	if err != nil {
		log.Fatalf("failed to filter contract logs: %v", err)
	}
	if err := resolveLogTimestamps(context.Background(), c, logs); err != nil {
		log.Fatalf("failed to resolve log timestamps: %v", err)
	}
	err = ingestLogs(db, logs, checkpoint, args)
	if err != nil {
		log.Fatalf("failed to ingest logs into db: %v", err)
	}
	slog.Info("ingested block range", "from", from, "to", to)
}

func ingestLogs(db *gorm.DB, logs []ethTypes.Log, checkpoint uint64, args IngestorArgs) error {
	return db.Transaction(func(db *gorm.DB) error {
		for _, log := range logs {
			if _, err := handleLog(db, args, log); err != nil {
				return fmt.Errorf("failed to unpack log: %v", err)
			}
		}
		if err := updateCheckpoint(db, checkpoint); err != nil {
			return fmt.Errorf("failed to update a checkpoint: %v", err)
		}
		return nil
	})
}

func handleLog(db *gorm.DB, args IngestorArgs, l ethTypes.Log) (bool, error) {
	if len(l.Topics) == 0 {
		return false, nil
	}
	return handleLogCallback(args, l, func(table string, a any) error {
		return databaseInsertLog(db, table, a)
	})
}

type tableNamer interface {
	TableName() string
}

func handleLogCallback(args IngestorArgs, l ethTypes.Log, insert func(string, any) error) (bool, error) {
	event, err := decodeContractLog(args, l)
	if err != nil {
		return false, err
	}
	if event == nil {
		return false, nil
	}
	table, ok := event.(tableNamer)
	if !ok {
		return false, fmt.Errorf("event %T does not declare a table", event)
	}
	emitterAddr := strings.ToLower(l.Address.String())
	if err := setEventFields(
		event,
		l.BlockHash.String(),
		l.TxHash.String(),
		l.BlockNumber,
		emitterAddr,
		time.Unix(int64(l.BlockTimestamp), 0).UTC(),
		l.Index,
	); err != nil {
		return false, err
	}
	return true, insert(table.TableName(), event)
}

// decodeContractLog selects the ABI by the named emitter before inspecting topics.
// ERC-20 vault shares must never be stored as BOLD transfers or Trove NFTs.
func decodeContractLog(args IngestorArgs, l ethTypes.Log) (any, error) {
	if l.Address == (ethCommon.Address{}) {
		return nil, nil
	}
	switch l.Address {
	case args.Contracts.YearnVaultAddress:
		return yearn.UnpackVaultLog(l)
	case args.Contracts.YearnVaultFactoryAddress:
		return yearn.UnpackFactoryLog(l)
	}
	if !args.isLiquityEmitter(l.Address) {
		return nil, nil
	}
	if len(l.Topics) > 0 {
		topic := l.Topics[0]
		if (topic == liquity.TopicHolidayWordUpdated || topic == liquity.TopicStockMarketWordUpdated) && l.Address != args.Contracts.PriceFeedAddress {
			return nil, nil
		}
		if !slices.Contains(liquityTopics(), topic) {
			return nil, nil
		}
		if topic == liquity.TopicBoldTokenTransfer || topic == liquity.TopicBoldTokenApproval {
			switch l.Address {
			case args.Contracts.BoldTokenAddress:
				if len(l.Topics) != 3 {
					return nil, fmt.Errorf("decode Liquity event: BOLD requires three topics")
				}
			case args.Contracts.TroveNFTAddress:
				if len(l.Topics) != 4 {
					return nil, fmt.Errorf("decode Liquity event: Trove NFT requires four topics")
				}
			default:
				return nil, nil
			}
		}
		if topic == liquity.TopicTroveNFTApprovalForAll && l.Address != args.Contracts.TroveNFTAddress {
			return nil, nil
		}
	}
	event, err := liquity.UnpackLog(l)
	if err != nil {
		return nil, fmt.Errorf("decode Liquity event: %w", err)
	}
	return event, nil
}

func getLastBlockCheckpointed(db *gorm.DB) (uint64, error) {
	var c types.BlockCheckpoint
	err := db.Table("florin_ingestor_checkpointing_1").
		Where("id = ?", 1).
		Find(&c).
		Error
	if err != nil {
		return 0, err
	}
	if c.BlockNumber == 0 {
		return 0, fmt.Errorf("florin_ingestor_checkpointing_1 id not set")
	}
	return c.BlockNumber, nil
}

func updateCheckpoint(db *gorm.DB, blockNo uint64) error {
	// We observed a wicked Gorm bug here in 9lives, so we update explicitly here.
	err := db.Table("florin_ingestor_checkpointing_1").
		Where("id = 1").
		Update("last_updated", time.Now()).
		Update("block_number", blockNo).
		Error
	return err
}

func databaseInsertLog(db *gorm.DB, table string, a any) error {
	if err := db.Table(table).Omit("CreatedBy").Create(a).Error; err != nil {
		return fmt.Errorf("inserting log: %v", err)
	}
	return nil
}
