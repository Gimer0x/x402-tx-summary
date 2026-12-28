# syntax=docker/dockerfile:1.7
# 1) Build with the Rust version used locally. Bookworm's glibc is older than the runtime image's.
# cargo-chef does not work here: it turns local crates into empty 0.0.1 stubs, which breaks the
# proc-macro-error2 patch in Cargo.toml. The cache mounts keep rebuilds fast instead.
FROM rust:1.100-bookworm AS builder
WORKDIR /app
COPY . .
# `touch` makes Cargo rebuild this crate even when the cached target directory looks newer.
RUN --mount=type=cache,target=/usr/local/cargo/registry \
    --mount=type=cache,target=/app/target \
    touch src/main.rs \
    && cargo build --release --locked --bin axum-x402 \
    && cp target/release/axum-x402 /usr/local/bin/axum-x402

# 2) Runtime image with newer glibc
FROM ubuntu:24.04 AS runtime
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=builder /usr/local/bin/axum-x402 /usr/local/bin/axum-x402

EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/axum-x402"]