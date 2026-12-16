// Copyright 2026 Fluid Assets Limited BVI. All rights reserved. Use of this
// source code is governed by a BUSL license that can be found in the
// LICENSE file.

package main

import (
	"context"
	"fmt"
	"math"

	"github.com/ethereum/go-ethereum/common"
	"github.com/ethereum/go-ethereum/core/types"
)

type headerReader interface {
	HeaderByHash(context.Context, common.Hash) (*types.Header, error)
}

// resolveLogTimestamps replaces RPC log timestamps with authoritative header
// times before any events or checkpoints are written. Cache only this range so
// memory stays bounded and different block hashes never share a timestamp.
func resolveLogTimestamps(ctx context.Context, reader headerReader, logs []types.Log) error {
	headers := make(map[common.Hash]*types.Header)
	for i := range logs {
		l := &logs[i]
		header, ok := headers[l.BlockHash]
		if !ok {
			var err error
			header, err = reader.HeaderByHash(ctx, l.BlockHash)
			if err != nil {
				return fmt.Errorf("block %s: %w", l.BlockHash, err)
			}
			if header == nil || header.Number == nil {
				return fmt.Errorf("missing header for block %s", l.BlockHash)
			}
			if header.Hash() != l.BlockHash {
				return fmt.Errorf("header hash mismatch for block %s", l.BlockHash)
			}
			if header.Time == 0 || header.Time > math.MaxInt64 {
				return fmt.Errorf("invalid timestamp for block %s: %d", l.BlockHash, header.Time)
			}
			headers[l.BlockHash] = header
		}
		if !header.Number.IsUint64() || header.Number.Uint64() != l.BlockNumber {
			return fmt.Errorf("header number mismatch for block %s: log %d, header %s", l.BlockHash, l.BlockNumber, header.Number)
		}
		// Some RPCs return blockTimestamp: 0x0 even for valid mined logs.
		l.BlockTimestamp = header.Time
	}
	return nil
}
