# Rust CLI Application Boilerplate

Scaffolds a production-ready Rust CLI application with devbox, just, and standard tooling.

## Usage

```bash
devbox run -- ./boilerplate/copier-wrapper.sh copy apps/cli/rust/core ./path/to/new-project
```

## Inputs

| Variable | Type | Description | Default |
|----------|------|-------------|---------|
| `package_name` | str | Project name (kebab-case) | `my-cli-tool` |
| `package_slug` | str | Binary crate name | `{{ package_name \| lower \| replace(' ', '-') }}` |
| `description` | str | Short description | `A CLI tool` |
| `rust_log_level` | str | Default RUST_LOG level | `info` |
| `rust_backtrace` | str | Default RUST_BACKTRACE | `1` |
| `include_openssl` | bool | Include OpenSSL packages | `false` |
| `include_postgres` | bool | Include PostgreSQL packages | `false` |
| `include_sqlite` | bool | Include SQLite packages + rusqlite crate | `false` |
| `include_http_server` | bool | Include HTTP server capabilities (axum) | `false` |
| `http_port` | int | Default HTTP port for the server | `8080` |
| `include_redis` | bool | Include Redis support | `false` |

## Generated Project Structure

```
.
├── src/main.rs          # CLI entry point with clap
├── src/server.rs        # HTTP server (if include_http_server)
├── src/api/             # HTTP handlers (if include_http_server)
├── tests/cli_tests.rs   # Integration tests with assert_cmd
├── docs/                # Documentation directory
├── internal-docs/       # ADRs and specs
├── Cargo.toml           # Dependencies
├── devbox.json          # Development environment
├── justfile             # Task runner
├── README.md            # Project README
└── .gitignore           # Git ignore rules
```

## Notes

- Follows ADR-20260131001 (Standard Developer UX Flow)
- Uses tokio for async runtime support
- Includes tracing for structured logging
- SQLite support adds `rusqlite` crate and `sqlite` devbox package
- HTTP server support adds axum web framework and `serve` CLI command
- Redis support adds `redis` crate with tokio async support
