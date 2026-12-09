package gen

import (
	"context"
	"encoding/json"
	"errors"
	"strings"
	"testing"

	"github.com/99designs/gqlgen/graphql"
	"github.com/ethereum/go-ethereum/common"
	"github.com/vektah/gqlparser/v2/ast"
	"go.opentelemetry.io/otel"
	"go.opentelemetry.io/otel/attribute"
	otellog "go.opentelemetry.io/otel/log"
	sdklog "go.opentelemetry.io/otel/sdk/log"
)

type alarmRecorder struct{ records []sdklog.Record }

func (r *alarmRecorder) Export(_ context.Context, records []sdklog.Record) error {
	for _, record := range records {
		r.records = append(r.records, record.Clone())
	}
	return nil
}
func (*alarmRecorder) Shutdown(context.Context) error   { return nil }
func (*alarmRecorder) ForceFlush(context.Context) error { return nil }

func TestProductAlarm(t *testing.T) {
	recorder := &alarmRecorder{}
	provider := sdklog.NewLoggerProvider(sdklog.WithProcessor(sdklog.NewSimpleProcessor(recorder)))
	previous := otel.GetLoggerProvider()
	otel.SetLoggerProvider(provider)
	t.Cleanup(func() {
		provider.Shutdown(context.Background())
		otel.SetLoggerProvider(previous)
	})
	address := "0xAbCd000000000000000000000000000000000000"
	for _, tc := range []struct {
		name, address, source string
		authenticated         bool
	}{
		{"argument", address, "argument", false},
		{"authenticated", address, "authenticated", true},
		{"invalid", "not an address", "", false},
		{"anonymous", "", "", false},
	} {
		t.Run(tc.name, func(t *testing.T) {
			ctx := WithProductAlarmRequest(context.Background())
			ctx = graphql.WithFieldContext(ctx, &graphql.FieldContext{
				Field: graphql.CollectedField{Field: &ast.Field{Name: "openPositions"}},
				Args:  map[string]any{"owner": tc.address, "secret": "do-not-export"},
			})
			if tc.authenticated {
				ctx = context.WithValue(ctx, "authed", true)
				ctx = context.WithValue(ctx, "eoa", common.HexToAddress(address))
			}
			before := len(recorder.records)
			productAlarm(ctx, nil)
			if len(recorder.records) != before {
				t.Fatal("nil error emitted")
			}
			productAlarm(ctx, errors.New("database unavailable"))
			if len(recorder.records) != before+1 {
				t.Fatal("expected one alarm")
			}
			r := recorder.records[before]
			if r.Severity() != otellog.SeverityError || r.Timestamp().IsZero() {
				t.Fatal("missing severity/timestamp")
			}
			var body map[string]any
			if err := json.Unmarshal([]byte(r.Body().AsString()), &body); err != nil {
				t.Fatal(err)
			}
			if body["feature"] != "openPositions" || body["service"] != "florin-graphql" || body["error"] != "database unavailable" || body["duration_ms"] == nil {
				t.Fatalf("bad body: %v", body)
			}
			attrs := map[string]string{}
			r.WalkAttributes(func(a attribute.KeyValue) bool { attrs[string(a.Key)] = a.Value.AsString(); return true })
			if tc.source != "" {
				if body["address"] != strings.ToLower(address) || attrs["posthogDistinctId"] != strings.ToLower(address) || attrs["address_source"] != tc.source {
					t.Fatalf("wrong identity: %v %v", body, attrs)
				}
			} else if _, ok := body["address"]; ok {
				t.Fatalf("unexpected identity: %v", body)
			}
			if strings.Contains(r.Body().AsString(), "do-not-export") {
				t.Fatal("exported request payload")
			}
		})
	}
}
