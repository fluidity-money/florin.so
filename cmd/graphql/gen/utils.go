package gen

import (
	"context"
	"database/sql"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"log/slog"
	"math"
	"math/big"
	"math/rand"
	"strings"
	"time"

	"github.com/99designs/gqlgen/graphql"
	ethCommon "github.com/ethereum/go-ethereum/common"
	"go.opentelemetry.io/otel"
	"go.opentelemetry.io/otel/attribute"
	otellog "go.opentelemetry.io/otel/log"

	acc_convertor "github.com/fluidity-money/accounts.superposition.so/lib/convertor"
	acc_types "github.com/fluidity-money/accounts.superposition.so/lib/types"

	"github.com/fluidity-money/superposition-assets"

	"github.com/fluidity-money/florin.so/cmd/graphql/gen/model"
)

type productAlarmStartKey struct{}

// WithProductAlarmRequest records when the request started, without retaining its payload.
func WithProductAlarmRequest(ctx context.Context) context.Context {
	return context.WithValue(ctx, productAlarmStartKey{}, time.Now())
}

func productAlarm(ctx context.Context, err error) {
	if err == nil {
		return
	}
	fields := map[string]any{
		"service": "florin-graphql",
		"event":   "product_alarm",
		"error":   err.Error(),
	}
	attrs := []attribute.KeyValue{
		attribute.String("service", "florin-graphql"),
		attribute.String("event", "product_alarm"),
		attribute.String("error", err.Error()),
	}
	var address, source string
	if authed, _ := ctx.Value("authed").(bool); authed {
		if eoa, ok := ctx.Value("eoa").(ethCommon.Address); ok {
			address, source = eoa.Hex(), "authenticated"
		}
	}
	if field := graphql.GetFieldContext(ctx); field != nil {
		fields["feature"] = field.Field.Name
		attrs = append(attrs, attribute.String("feature", field.Field.Name))
		if address == "" {
			// These identify the query subject, not a verified caller.
			for _, key := range []string{"owner", "address"} {
				if value, ok := field.Args[key].(string); ok && ethCommon.IsHexAddress(value) {
					address, source = value, "argument"
					break
				}
			}
			if account, ok := field.Args["createAccount"].(model.CreateAccount); ok && ethCommon.IsHexAddress(account.EoaAddr) {
				address, source = account.EoaAddr, "argument"
			}
			if position, ok := field.Args["openPosition"].(model.FlorinOpenPosition); address == "" && ok && ethCommon.IsHexAddress(position.Owner) {
				address, source = position.Owner, "argument"
			}
		}
	}
	if address != "" {
		address = strings.ToLower(address)
		fields["address"], fields["posthogDistinctId"], fields["address_source"] = address, address, source
		attrs = append(attrs, attribute.String("address", address), attribute.String("posthogDistinctId", address), attribute.String("address_source", source))
	}
	if start, ok := ctx.Value(productAlarmStartKey{}).(time.Time); ok {
		duration := time.Since(start).Milliseconds()
		fields["duration_ms"] = duration
		attrs = append(attrs, attribute.Int64("duration_ms", duration))
	}
	body, _ := json.Marshal(fields) // Only strings and int64 values are stored above.
	var record otellog.Record
	record.SetTimestamp(time.Now())
	record.SetSeverity(otellog.SeverityError)
	record.SetSeverityText("ERROR")
	record.SetBody(attribute.StringValue(string(body)))
	record.AddAttributes(attrs...)
	otel.GetLoggerProvider().Logger("florin-graphql").Emit(ctx, record)
}

func createAccountToFreshBackwardsGraph(
	pubKey [32]byte,
	createAccount model.CreateAccount,
) (*acc_types.FreshBackwards, error) {
	eoa, err := strToAddr(createAccount.EoaAddr)
	if err != nil {
		return nil, fmt.Errorf("eoa: %v", err)
	}
	// TODO: authority = &AuthorityAddr
	if createAccount.SigV < 0 || createAccount.SigV > math.MaxUint8 {
		return nil, fmt.Errorf("v exceeds")
	}
	r, err := strToBytes32(createAccount.SigR)
	if err != nil {
		return nil, fmt.Errorf("r: %v", err)
	}
	s, err := strToBytes32(createAccount.SigS)
	if err != nil {
		return nil, fmt.Errorf("s: %v", err)
	}
	return acc_convertor.CreateAccountToFreshBackwards(
		pubKey,
		eoa,
		uint8(createAccount.SigV),
		r,
		s,
		// TODO: set the authority here
		nil,
	), nil
}

func newPermitGraph(
	asset superposition_assets.Asset,
	deadline uint64,
	permitV int32,
	permitR, permitS string,
) (*acc_types.Permit, error) {
	if permitV < 0 || permitV > math.MaxUint8 {
		return nil, fmt.Errorf("v exceeds")
	}
	r, err := strToBytes32(permitR)
	if err != nil {
		return nil, fmt.Errorf("permit r: %v", err)
	}
	s, err := strToBytes32(permitS)
	if err != nil {
		return nil, fmt.Errorf("permit s: %v", err)
	}
	return acc_convertor.NewPermit(
		asset,
		deadline,
		uint8(permitV),
		r,
		s,
	), nil
}

func strToBytes32(s string) ([32]byte, error) {
	var b [32]byte
	i, err := hex.Decode(b[:], []byte(strings.TrimPrefix(s, "0x")))
	if err != nil {
		return b, fmt.Errorf("decode str: %v", err)
	}
	if i != 32 {
		return b, fmt.Errorf("decode str len: %v", i)
	}
	return b, nil
}

func graphAssetToAsset(x model.Asset) *superposition_assets.Asset {
	switch x {
	case "USDG":
		x := superposition_assets.AssetUsdg
		return &x
	case "SPY":
		x := superposition_assets.AssetSpy
		return &x
	}
	panic("bad asset")
}

func isDryrun(x *bool) bool {
	return x != nil && *x
}

func pickMsTs() (b [6]byte) {
	u := new(big.Int).SetInt64(time.Now().UnixMilli())
	copy(b[:], u.Bytes())
	return
}

func pickMsTsBig(lag int) (b [16]byte) {
	t := time.Now().Add(time.Millisecond * time.Duration(lag))
	u := new(big.Int).SetInt64(t.UnixMilli())
	copy(b[:], u.Bytes())
	return
}

func bigToBytes32(x *big.Int) (b [32]byte, err error) {
	if x.Sign() < 0 {
		return b, fmt.Errorf("int is negative")
	}
	y := x.Bytes()
	if len(y) > 32 {
		return b, fmt.Errorf("int too big")
	}
	copy(b[32-len(y):], y)
	return
}

func bigFromStr(x string) (*big.Int, bool) {
	y, ok := new(big.Int).SetString(x, 10)
	if !ok || y.Sign() < 0 {
		return nil, false
	}
	if len(y.Bytes()) > 32 {
		return nil, false
	}
	return y, true
}

func makeSecret() (secret []byte) {
	secret = make([]byte, 32)
	if n, err := rand.Read(secret); n != 32 || err != nil {
		panic(fmt.Errorf("error with randomness: %v", err))
	}
	return
}

func trackTx(db *sql.DB, eoaS, txHash string, gasLimit uint64, desc string) {
	_, err := db.Exec(`
INSERT INTO accounts_executed_transactions_2 (
	eoa_addr,
	transaction_hash,
	gas_limit,
	desc_
)
VALUES ($1, $2, $3, $4)`,
		eoaS,
		txHash,
		gasLimit,
		desc,
	)
	if err != nil {
		slog.Error("error tracking executed transactions", "err", err)
		// We'll ignore this and not propagate up to the user this error.
	}
}

func strToAddr(s string) ([20]byte, error) {
	var b [20]byte
	if s == "" {
		return b, nil
	}
	i, err := hex.Decode(b[:], []byte(strings.TrimPrefix(s, "0x")))
	if err != nil {
		return b, fmt.Errorf("decode str: %v", err)
	}
	if i != 20 {
		return b, fmt.Errorf("decode str len: %v", i)
	}
	return b, nil
}
