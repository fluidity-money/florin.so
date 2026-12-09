// Copyright 2026 Fluid Assets Limited BVI. All rights reserved. Use of this
// source code is governed by a BUSL license that can be found in the
// LICENSE file.

package main

import (
	"testing"
	"time"

	"github.com/fluidity-money/florin.so/lib/events/liquity"
	"github.com/fluidity-money/florin.so/lib/events/yearn"
	"github.com/stretchr/testify/require"
	"gorm.io/driver/postgres"
	"gorm.io/gorm"
)

var testBlockTimestamp = time.Unix(1700000000, 0).UTC()

func TestBlockTimestampORMPersistenceMapping(t *testing.T) {
	db, err := gorm.Open(postgres.New(postgres.Config{
		DSN: "host=localhost user=test dbname=test sslmode=disable",
	}), &gorm.Config{DryRun: true, DisableAutomaticPing: true, SkipDefaultTransaction: true})
	require.NoError(t, err)
	// Exercise the real insert helper and GORM's generated PostgreSQL bindings,
	// without requiring a live database. CreatedBy remains database-generated.
	calls := 0
	require.NoError(t, db.Callback().Create().After("gorm:create").Register("test:timestamp", func(tx *gorm.DB) {
		calls++
		require.NoError(t, tx.Error)
		require.Contains(t, tx.Statement.SQL.String(), `"block_timestamp"`)
		require.NotContains(t, tx.Statement.SQL.String(), `"created_by"`)
		require.Contains(t, tx.Statement.Vars, testBlockTimestamp)
	}))
	for _, event := range []tableNamer{&liquity.BaseRateUpdated{}, &yearn.Transfer{}} {
		// Non-UTC input is normalized by the envelope setter, not by the ORM.
		setEventFields(event, "block", "tx", 99, "emitter", testBlockTimestamp.In(time.FixedZone("test", 3600)))
		require.NoError(t, databaseInsertLog(db, event.TableName(), event))
	}
	require.Equal(t, 2, calls)
}
