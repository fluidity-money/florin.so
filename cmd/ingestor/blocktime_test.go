// Copyright 2026 Fluid Assets Limited BVI. All rights reserved. Use of this
// source code is governed by a BUSL license that can be found in the
// LICENSE file.

package main

import (
	"context"
	"errors"
	"math"
	"math/big"
	"testing"

	"github.com/ethereum/go-ethereum/common"
	"github.com/ethereum/go-ethereum/core/types"
	"github.com/stretchr/testify/require"

	"github.com/fluidity-money/florin.so/lib/config"
	"github.com/fluidity-money/florin.so/lib/events/liquity"
)

type headerReaderFunc func(context.Context, common.Hash) (*types.Header, error)

func (f headerReaderFunc) HeaderByHash(ctx context.Context, hash common.Hash) (*types.Header, error) {
	return f(ctx, hash)
}

func TestResolveLogTimestamps(t *testing.T) {
	header := &types.Header{Number: big.NewInt(99), Time: uint64(testBlockTimestamp.Unix())}
	other := &types.Header{Number: big.NewInt(100), Time: header.Time + 1}
	emitter := common.HexToAddress("0x1111111111111111111111111111111111111111")
	logs := []types.Log{
		{BlockHash: header.Hash(), BlockNumber: 99, Address: emitter,
			Topics: []common.Hash{liquity.TopicBaseRateUpdated}, Data: common.LeftPadBytes(big.NewInt(25).Bytes(), 32)},
		{BlockHash: header.Hash(), BlockNumber: 99, BlockTimestamp: 123},
		{BlockHash: other.Hash(), BlockNumber: 100},
	}
	calls := 0
	reader := headerReaderFunc(func(_ context.Context, hash common.Hash) (*types.Header, error) {
		calls++
		if hash == other.Hash() {
			return other, nil
		}
		require.Equal(t, header.Hash(), hash)
		return header, nil
	})
	require.NoError(t, resolveLogTimestamps(context.Background(), reader, logs))
	require.Equal(t, 2, calls)
	require.Equal(t, header.Time, logs[0].BlockTimestamp)
	require.Equal(t, header.Time, logs[1].BlockTimestamp)
	require.Equal(t, other.Time, logs[2].BlockTimestamp)
	inserted := false
	changed, err := handleLogCallback(IngestorArgs{Contracts: config.C{CollateralRegistryAddress: emitter}}, logs[0], func(_ string, value any) error {
		inserted = true
		require.Equal(t, testBlockTimestamp, value.(*liquity.BaseRateUpdated).BlockTimestamp)
		return nil
	})
	require.NoError(t, err)
	require.True(t, changed)
	require.True(t, inserted)
}

func TestResolveLogTimestampsRejectsBadHeaders(t *testing.T) {
	valid := &types.Header{Number: big.NewInt(99), Time: uint64(testBlockTimestamp.Unix())}
	for _, tc := range []struct {
		name   string
		header *types.Header
		err    error
		hash   common.Hash
		number uint64
	}{
		{"rpc error", nil, errors.New("unavailable"), valid.Hash(), 99},
		{"missing header", nil, nil, valid.Hash(), 99},
		{"missing number", &types.Header{}, nil, valid.Hash(), 99},
		{"wrong hash", valid, nil, common.Hash{}, 99},
		{"wrong number", valid, nil, valid.Hash(), 100},
		{"zero time", &types.Header{Number: big.NewInt(99)}, nil, common.Hash{}, 99},
		{"overflow time", &types.Header{Number: big.NewInt(99), Time: math.MaxUint64}, nil, common.Hash{}, 99},
	} {
		t.Run(tc.name, func(t *testing.T) {
			if tc.name == "zero time" || tc.name == "overflow time" {
				tc.hash = tc.header.Hash()
			}
			logs := []types.Log{{BlockHash: tc.hash, BlockNumber: tc.number}}
			err := resolveLogTimestamps(context.Background(), headerReaderFunc(func(context.Context, common.Hash) (*types.Header, error) {
				return tc.header, tc.err
			}), logs)
			require.Error(t, err)
			require.Zero(t, logs[0].BlockTimestamp)
		})
	}
}

func TestResolveLogTimestampsEmpty(t *testing.T) {
	require.NoError(t, resolveLogTimestamps(context.Background(), headerReaderFunc(func(context.Context, common.Hash) (*types.Header, error) {
		t.Fatal("unexpected header request")
		return nil, nil
	}), nil))
}
