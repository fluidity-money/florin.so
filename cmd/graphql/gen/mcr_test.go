package gen

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/ethereum/go-ethereum/common"
	"github.com/ethereum/go-ethereum/crypto"
	"github.com/ethereum/go-ethereum/ethclient"
)

func TestMcrRawCall(t *testing.T) {
	address := common.HexToAddress("0x1234")
	selector := fmt.Sprintf("0x%x", crypto.Keccak256([]byte("MCR()"))[:4])
	if selector != "0x794e5724" {
		t.Fatal(selector)
	}
	for _, tc := range []struct {
		name, result, rpcError string
		wantError              bool
	}{
		{"ratio", "0x" + strings.Repeat("0", 48) + "0f43fc2c04ee0000", "", false},
		{"empty", "0x", "", true},
		{"short", "0x01", "", true},
		{"long", "0x" + strings.Repeat("00", 33), "", true},
		{"revert", "", "execution reverted", true},
	} {
		t.Run(tc.name, func(t *testing.T) {
			server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				var req struct {
					ID     json.RawMessage   `json:"id"`
					Method string            `json:"method"`
					Params []json.RawMessage `json:"params"`
				}
				if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
					t.Error(err)
					return
				}
				if req.Method != "eth_call" || len(req.Params) != 2 {
					t.Errorf("unexpected request: %+v", req)
					return
				}
				var call map[string]string
				if err := json.Unmarshal(req.Params[0], &call); err != nil {
					t.Error(err)
				}
				if call["to"] != strings.ToLower(address.Hex()) || call["input"] != selector || string(req.Params[1]) != `"latest"` {
					t.Errorf("wrong call: %s", req.Params)
				}
				w.Header().Set("Content-Type", "application/json")
				if tc.rpcError != "" {
					fmt.Fprintf(w, `{"jsonrpc":"2.0","id":%s,"error":{"code":-32000,"message":%q}}`, req.ID, tc.rpcError)
					return
				}
				fmt.Fprintf(w, `{"jsonrpc":"2.0","id":%s,"result":%q}`, req.ID, tc.result)
			}))
			defer server.Close()
			client, err := ethclient.Dial(server.URL)
			if err != nil {
				t.Fatal(err)
			}
			defer client.Close()
			var logs bytes.Buffer
			previous := slog.Default()
			slog.SetDefault(slog.New(slog.NewJSONHandler(&logs, nil)))
			t.Cleanup(func() { slog.SetDefault(previous) })
			r := &Resolver{Client: client, AddrBorrowerOperations: address}
			value, err := r.Query().Mcr(context.Background())
			if tc.wantError {
				var entry map[string]any
				if err := json.Unmarshal(bytes.TrimSpace(logs.Bytes()), &entry); err != nil {
					t.Fatalf("expected one structured error log: %v; logs=%s", err, logs.String())
				}
				if entry["level"] != "ERROR" || entry["resolver"] != "Mcr" || entry["err"] == nil {
					t.Fatalf("missing error context: %v", entry)
				}
				if tc.rpcError != "" && entry["err"] != tc.rpcError {
					t.Fatalf("lost underlying RPC error: %v", entry)
				}
			} else if logs.Len() != 0 {
				t.Fatalf("successful call logged an error: %s", logs.String())
			}
			if (err != nil) != tc.wantError {
				t.Fatalf("value=%q err=%v", value, err)
			}
			if !tc.wantError && value != "1100000000000000000" {
				t.Fatal(value)
			}
		})
	}
}

func TestMcrMissingConfiguration(t *testing.T) {
	if _, err := (&Resolver{}).Query().Mcr(context.Background()); err == nil {
		t.Fatal("expected configuration error")
	}
}
