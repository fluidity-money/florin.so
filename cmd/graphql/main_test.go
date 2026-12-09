package main

import (
	"context"
	"encoding/json"
	"net"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/99designs/gqlgen/graphql/handler"
	"github.com/99designs/gqlgen/graphql/handler/transport"
	"github.com/fluidity-money/florin.so/cmd/graphql/gen"
	"github.com/fluidity-money/florin.so/cmd/graphql/gen/model"
)

func TestMiddlewareIP(t *testing.T) {
	for _, tc := range []struct {
		name, remote, real, forwarded, want string
		unix                                bool
	}{
		{name: "IPv4", remote: "192.0.2.1:1234", want: "192.0.2.1"},
		{name: "IPv6", remote: "[2001:db8::1]:1234", want: "2001:db8::1"},
		{name: "bare IP", remote: "192.0.2.1", want: "192.0.2.1"},
		{name: "untrusted headers", remote: "192.0.2.1:1234", real: "198.51.100.1", forwarded: "198.51.100.2", want: "192.0.2.1"},
		{name: "Unix real IP", unix: true, remote: "@", real: "198.51.100.1", want: "198.51.100.1"},
		{name: "Unix forwarded chain", unix: true, remote: "@", forwarded: "203.0.113.1, 198.51.100.1", want: "198.51.100.1"},
		{name: "invalid proxy IP", unix: true, remote: "@", real: "invalid", want: "@"},
	} {
		t.Run(tc.name, func(t *testing.T) {
			r := httptest.NewRequest(http.MethodPost, "/", nil)
			r.RemoteAddr = tc.remote
			r.Header.Set("X-Real-IP", tc.real)
			r.Header.Set("X-Forwarded-For", tc.forwarded)
			if tc.unix {
				r = r.WithContext(context.WithValue(r.Context(), http.LocalAddrContextKey, &net.UnixAddr{Name: "/run/www/graph.florin.sock", Net: "unix"}))
			}
			called := false
			m := middleware{srv: http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				called = true
				if got := r.Context().Value("ip addr"); got != tc.want {
					t.Errorf("IP = %v, want %s", got, tc.want)
				}
			})}
			m.ServeHTTP(httptest.NewRecorder(), r)
			if !called {
				t.Fatal("handler not called")
			}
		})
	}
}

type limitTestResolver struct {
	gen.ResolverRoot
	gen.QueryResolver
	called bool
	limit  int
}

func (r *limitTestResolver) Query() gen.QueryResolver { return r }

func (r *limitTestResolver) SupportTransactionsDetails(ctx context.Context, address string, filter *model.EventFilter, limit int, offset int) ([]*model.SupportTransactionDetails, error) {
	r.called = true
	r.limit = limit
	return []*model.SupportTransactionDetails{}, nil
}

func TestGraphQLLimit(t *testing.T) {
	for _, tc := range []struct {
		name, query string
		variables   map[string]any
		wantLimit   int
		wantError   bool
	}{
		{name: "boundary", query: `{ supportTransactionsDetails(address: "0x0000000000000000000000000000000000000001", limit: 100) { __typename } }`, wantLimit: 100},
		{name: "default", query: `{ supportTransactionsDetails(address: "0x0000000000000000000000000000000000000001") { __typename } }`, wantLimit: 100},
		{name: "smaller", query: `{ supportTransactionsDetails(address: "0x0000000000000000000000000000000000000001", limit: 1) { __typename } }`, wantLimit: 1},
		{name: "excess", query: `{ supportTransactionsDetails(address: "0x0000000000000000000000000000000000000001", limit: 101) { __typename } }`, wantError: true},
		{name: "variable alias fragment", query: `query($limit: Int!) { ...Details } fragment Details on Query { rows: supportTransactionsDetails(address: "0x0000000000000000000000000000000000000001", limit: $limit) { __typename } }`, variables: map[string]any{"limit": 101}, wantError: true},
	} {
		t.Run(tc.name, func(t *testing.T) {
			resolver := &limitTestResolver{}
			srv := handler.New(gen.NewExecutableSchema(gen.Config{Resolvers: resolver}))
			srv.AddTransport(transport.POST{})
			srv.AroundFields(validateLimit)
			body, err := json.Marshal(map[string]any{"query": tc.query, "variables": tc.variables})
			if err != nil {
				t.Fatal(err)
			}
			r := httptest.NewRequest(http.MethodPost, "/", strings.NewReader(string(body)))
			r.Header.Set("Content-Type", "application/json")
			w := httptest.NewRecorder()
			srv.ServeHTTP(w, r)
			var response struct{ Errors []struct{ Message string } }
			if err := json.Unmarshal(w.Body.Bytes(), &response); err != nil {
				t.Fatal(err)
			}
			if tc.wantError {
				if resolver.called || len(response.Errors) != 1 || response.Errors[0].Message != "limit must not exceed 100" {
					t.Fatalf("called=%v response=%s", resolver.called, w.Body)
				}
			} else if !resolver.called || resolver.limit != tc.wantLimit || len(response.Errors) != 0 {
				t.Fatalf("called=%v limit=%d response=%s", resolver.called, resolver.limit, w.Body)
			}
		})
	}
}
