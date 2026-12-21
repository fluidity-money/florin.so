// Copyright 2026 Fluid Assets Limited BVI. All rights reserved. Use of this
// source code is governed by a BUSL license that can be found in the
// LICENSE file.

package main

import (
	"math"
	"reflect"
	"strconv"
	"testing"

	"github.com/ethereum/go-ethereum/common"
	ethTypes "github.com/ethereum/go-ethereum/core/types"
	"github.com/ethereum/go-ethereum/crypto"
	"github.com/fluidity-money/florin.so/lib/config"
	"github.com/fluidity-money/florin.so/lib/events/liquity"
	"github.com/lib/pq"
	"github.com/stretchr/testify/require"
	"gorm.io/driver/postgres"
	"gorm.io/gorm"
	"gorm.io/gorm/clause"
)

func TestLogIndexRejectsOverflow(t *testing.T) {
	if strconv.IntSize < 64 {
		t.Skip("uint cannot exceed BIGINT on this platform")
	}
	emitter := common.HexToAddress("0x1234")
	overflow := uint64(math.MaxInt64) + 1
	l := ethTypes.Log{Address: emitter, Topics: []common.Hash{liquity.TopicBaseRateUpdated}, Data: make([]byte, 32), Index: uint(overflow)}
	called := false
	changed, err := handleLogCallback(IngestorArgs{Contracts: config.C{CollateralRegistryAddress: emitter}}, l, func(string, any) error { called = true; return nil })
	require.ErrorContains(t, err, "log index")
	require.False(t, changed)
	require.False(t, called)
}

func TestLogIndexDatabaseBinding(t *testing.T) {
	emitter := common.HexToAddress("0x1234")
	for _, tc := range []struct {
		name, table string
		contracts   config.C
		topic       common.Hash
		data        []byte
	}{
		{"liquity", "liquity_events_base_rate_updated", config.C{CollateralRegistryAddress: emitter}, liquity.TopicBaseRateUpdated, make([]byte, 32)},
		{"yearn", "yearn_events_shutdown", config.C{YearnVaultAddress: emitter}, crypto.Keccak256Hash([]byte("Shutdown()")), nil},
		{"governance", "liquity_events_storage_wiped", config.C{GovernanceAddress: emitter}, liquity.TopicStorageWiped, nil},
		{"holiday calendar", "liquity_events_holiday_word_updated", config.C{PriceFeedAddress: emitter}, liquity.TopicHolidayWordUpdated, make([]byte, 64)},
		{"stock calendar", "liquity_events_stock_market_word_updated", config.C{PriceFeedAddress: emitter}, liquity.TopicStockMarketWordUpdated, make([]byte, 32)},
	} {
		t.Run(tc.name, func(t *testing.T) {
			db, err := gorm.Open(postgres.New(postgres.Config{DSN: "host=localhost user=test dbname=test sslmode=disable"}), &gorm.Config{DryRun: true, DisableAutomaticPing: true, SkipDefaultTransaction: true})
			require.NoError(t, err)
			var indices []int64
			txHash := common.HexToHash("0x5678")
			require.NoError(t, db.Callback().Create().After("gorm:create").Register("test:log_index", func(tx *gorm.DB) {
				require.NoError(t, tx.Error)
				require.Equal(t, tc.table, tx.Statement.Table)
				sql := tx.Statement.SQL.String()
				require.Contains(t, sql, `INSERT INTO "`+tc.table+`"`)
				require.NotContains(t, sql, "ON CONFLICT")
				require.NotContains(t, sql, `"created_by"`)
				values, ok := tx.Statement.Clauses["VALUES"].Expression.(clause.Values)
				require.True(t, ok)
				bound := make(map[string]any)
				for i, column := range values.Columns {
					bound[column.Name] = tx.Statement.Vars[i]
				}
				require.Equal(t, txHash.Hex(), bound["transaction_hash"])
				index, ok := bound["log_index"].(int64)
				require.True(t, ok, "log_index must bind a signed BIGINT, got %T", bound["log_index"])
				indices = append(indices, index)
			}))
			// Both inserts have identical transaction hash and payload. The RPC log
			// index, not TxIndex or loop position, distinguishes these database rows.
			for _, index := range []uint{0, 37} {
				changed, err := handleLog(db, IngestorArgs{Contracts: tc.contracts}, ethTypes.Log{Address: emitter, Topics: []common.Hash{tc.topic}, Data: tc.data, TxHash: txHash, Index: index, TxIndex: 9})
				require.NoError(t, err)
				require.True(t, changed)
			}
			require.Equal(t, []int64{0, 37}, indices)
			// A database uniqueness failure must still escape the ordinary insert.
			require.NoError(t, db.Callback().Create().After("test:log_index").Register("test:duplicate", func(tx *gorm.DB) {
				tx.AddError(&pq.Error{Code: "23505", Message: "duplicate log"})
			}))
			_, err = handleLog(db, IngestorArgs{Contracts: tc.contracts}, ethTypes.Log{Address: emitter, Topics: []common.Hash{tc.topic}, Data: tc.data, TxHash: txHash, Index: 37})
			require.ErrorContains(t, err, "duplicate log")
		})
	}
}

func TestLogIndexEnvelope(t *testing.T) {
	emitter := common.HexToAddress("0x1234")
	args := IngestorArgs{Contracts: config.C{CollateralRegistryAddress: emitter}}
	// These are two logs from the same transaction, not transaction indices.
	indices := []uint{0, 37}
	if strconv.IntSize == 64 {
		max := uint64(math.MaxInt64)
		indices = append(indices, uint(max))
	}
	for _, index := range indices {
		l := ethTypes.Log{Address: emitter, Topics: []common.Hash{liquity.TopicBaseRateUpdated}, Data: make([]byte, 32), TxHash: common.HexToHash("0x5678"), Index: index, TxIndex: 9}
		changed, err := handleLogCallback(args, l, func(_ string, event any) error {
			field := reflect.ValueOf(event).Elem().FieldByName("LogIndex")
			require.True(t, field.IsValid(), "event envelope must store log_index")
			require.Equal(t, reflect.Int64, field.Kind(), "Postgres BIGINT must be signed")
			require.Equal(t, int64(index), field.Int())
			return nil
		})
		require.NoError(t, err)
		require.True(t, changed)
	}
}
