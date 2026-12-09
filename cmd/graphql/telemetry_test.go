package main

import (
	"context"
	"encoding/pem"
	"io"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"go.opentelemetry.io/otel"
	"go.opentelemetry.io/otel/attribute"
	otellog "go.opentelemetry.io/otel/log"
)

func TestProductAlarmExporter(t *testing.T) {
	requests := make(chan []byte, 1)
	server := httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/i/v1/logs" || r.Method != "POST" || r.Header.Get("Authorization") != "Bearer phc_test" {
			t.Errorf("unexpected OTLP request method/path/auth")
		}
		if r.Header.Get("Content-Type") != "application/x-protobuf" {
			t.Error("expected OTLP protobuf")
		}
		body, err := io.ReadAll(r.Body)
		if err != nil {
			t.Error(err)
		}
		requests <- body
		w.Header().Set("Content-Type", "application/x-protobuf")
		w.WriteHeader(http.StatusOK)
	}))
	defer server.Close()
	cert := filepath.Join(t.TempDir(), "collector.pem")
	if err := os.WriteFile(cert, pem.EncodeToMemory(&pem.Block{Type: "CERTIFICATE", Bytes: server.Certificate().Raw}), 0600); err != nil {
		t.Fatal(err)
	}
	t.Setenv("OTEL_EXPORTER_OTLP_LOGS_CERTIFICATE", cert)
	previous := otel.GetLoggerProvider()
	defer otel.SetLoggerProvider(previous)
	provider, err := configureProductAlarms(context.Background(), server.URL+"/i/v1/logs", "phc_test")
	if err != nil {
		t.Fatal(err)
	}
	var record otellog.Record
	record.SetBody(attribute.StringValue(`{"event":"product_alarm"}`))
	record.SetSeverity(otellog.SeverityError)
	provider.Logger("test").Emit(context.Background(), record)
	if err := provider.Shutdown(context.Background()); err != nil {
		t.Fatal(err)
	}
	select {
	case body := <-requests:
		if !strings.Contains(string(body), "product_alarm") || !strings.Contains(string(body), "florin-graphql") {
			t.Fatalf("missing record/resource in export")
		}
	default:
		t.Fatal("shutdown did not flush the alarm")
	}
}

func TestProductAlarmConfiguration(t *testing.T) {
	for _, tc := range []struct{ endpoint, token string }{
		{"https://us.i.posthog.com/i/v1/logs", ""},
		{"https://us.i.posthog.com/i/v1/logs", "phx_personal"},
		{"", "phc_test"},
		{"http://us.i.posthog.com/i/v1/logs", "phc_test"},
		{"https://us.i.posthog.com/v1/logs", "phc_test"},
		{"https://us.i.posthog.com/i/v1/logs?token=secret", "phc_test"},
	} {
		if _, err := configureProductAlarms(context.Background(), tc.endpoint, tc.token); err == nil {
			t.Fatal("invalid configuration accepted")
		}
	}
}
