// Copyright 2026 Fluid Assets Limited BVI. All rights reserved. Use of this
// source code is governed by a BUSL license that can be found in the
// LICENSE file.

package main

import (
	"fmt"
	"math"
	"reflect"
	"time"
)

// setEventFields stamps the shared event envelope onto a decoded event struct.
func setEventFields(a any, blockHash, transactionHash string, blockNo uint64, emitterAddr string, blockTimestamp time.Time, logIndex uint) error {
	// Ethereum exposes uint, but PostgreSQL BIGINT is signed. Validate before
	// converting or mutating the envelope so malformed RPC data cannot wrap.
	if uint64(logIndex) > math.MaxInt64 {
		return fmt.Errorf("log index %d exceeds PostgreSQL BIGINT", logIndex)
	}
	value := reflect.ValueOf(a)
	for value.Kind() == reflect.Pointer || value.Kind() == reflect.Interface {
		value = value.Elem()
	}
	value.FieldByName("BlockHash").SetString(blockHash)
	value.FieldByName("TransactionHash").SetString(transactionHash)
	value.FieldByName("LogIndex").SetInt(int64(logIndex))
	value.FieldByName("BlockNumber").SetUint(blockNo)
	value.FieldByName("BlockTimestamp").Set(reflect.ValueOf(blockTimestamp.UTC()))
	value.FieldByName("EmitterAddr").SetString(emitterAddr)
	return nil
}
