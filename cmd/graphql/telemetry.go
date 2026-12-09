package main

import (
	"context"
	"fmt"
	"net/url"
	"strings"
	"time"

	"go.opentelemetry.io/otel"
	"go.opentelemetry.io/otel/attribute"
	"go.opentelemetry.io/otel/exporters/otlp/otlplog/otlploghttp"
	sdklog "go.opentelemetry.io/otel/sdk/log"
	"go.opentelemetry.io/otel/sdk/resource"
)

func configureProductAlarms(ctx context.Context, endpoint, token string) (*sdklog.LoggerProvider, error) {
	if !strings.HasPrefix(token, "phc_") || len(token) <= len("phc_") || strings.ContainsAny(token, " \t\r\n") {
		return nil, fmt.Errorf("SPN_POSTHOG_PROJECT_TOKEN must be a phc_ project token")
	}
	u, err := url.Parse(endpoint)
	if err != nil || u.Scheme != "https" || u.Host == "" || u.User != nil || u.RawQuery != "" || u.Fragment != "" || u.Path != "/i/v1/logs" {
		return nil, fmt.Errorf("SPN_POSTHOG_LOGS_ENDPOINT must be an HTTPS URL ending in /i/v1/logs, without credentials, query or fragment")
	}
	exporter, err := otlploghttp.New(ctx,
		otlploghttp.WithEndpointURL(endpoint),
		otlploghttp.WithHeaders(map[string]string{"Authorization": "Bearer " + token}),
		otlploghttp.WithTimeout(10*time.Second),
	)
	if err != nil {
		return nil, fmt.Errorf("configure product alarm exporter: %w", err)
	}
	provider := sdklog.NewLoggerProvider(
		sdklog.WithResource(resource.NewSchemaless(attribute.String("service.name", "florin-graphql"))),
		sdklog.WithProcessor(sdklog.NewBatchProcessor(exporter)),
	)
	otel.SetLoggerProvider(provider)
	return provider, nil
}
