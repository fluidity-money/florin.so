package liquity

import (
	"fmt"
	"math/big"

	"github.com/ethereum/go-ethereum/common"
	"github.com/fluidity-money/florin.so/lib/types/events"
)

type HolidayWordUpdated struct {
	events.Event
	Key      events.Number `json:"key"`
	NewValue events.Number `json:"new_value"`
}

func (HolidayWordUpdated) TableName() string { return "liquity_events_holiday_word_updated" }

func UnpackHolidayWordUpdated(topics []common.Hash, data []byte) (*HolidayWordUpdated, error) {
	if len(data) != 64 {
		return nil, fmt.Errorf("HolidayWordUpdated: expected 64 data bytes, got %d", len(data))
	}
	values, err := unpackEvent(mainABI.Events["HolidayWordUpdated"], topics, data)
	if err != nil {
		return nil, err
	}
	return &HolidayWordUpdated{
		Key:      events.NumberFromBig(values[0].(*big.Int)),
		NewValue: events.NumberFromBig(values[1].(*big.Int)),
	}, nil
}

type StockMarketWordUpdated struct {
	events.Event
	Word events.Number `json:"word"`
}

func (StockMarketWordUpdated) TableName() string { return "liquity_events_stock_market_word_updated" }

func UnpackStockMarketWordUpdated(topics []common.Hash, data []byte) (*StockMarketWordUpdated, error) {
	if len(data) != 32 {
		return nil, fmt.Errorf("StockMarketWordUpdated: expected 32 data bytes, got %d", len(data))
	}
	values, err := unpackEvent(mainABI.Events["StockMarketWordUpdated"], topics, data)
	if err != nil {
		return nil, err
	}
	return &StockMarketWordUpdated{Word: events.NumberFromBig(values[0].(*big.Int))}, nil
}
