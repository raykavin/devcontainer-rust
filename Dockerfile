# Production image: one optimized binary on Debian slim.
# make build passes the Rust version selected for the dev container.
ARG RUST_VERSION=1.101

FROM rust:${RUST_VERSION}-slim-trixie AS build

ARG BIN=""

WORKDIR /build

# Crates that compile or find C code, and Git dependencies
RUN apt-get update && \
    apt-get install -y --no-install-recommends build-essential ca-certificates git pkg-config && \
    rm -rf /var/lib/apt/lists/*

COPY . .

# Only downloaded crates are cached between builds. Caching target/ in a mount
# shared by several projects could reuse artifacts of another one.
RUN --mount=type=cache,target=/usr/local/cargo/registry \
    BIN=${BIN} sh scripts/sh/release.sh /release

FROM debian:trixie-slim AS runtime

ARG APP_USER_ID=1001
ARG APP_GROUP_ID=1001
ARG TZ=America/Belem

ENV TZ=${TZ}

# curl: HEALTHCHECK_URL. tini: as PID 1 a binary without a SIGTERM handler would
# ignore docker stop until it is killed.
RUN apt-get update && \
    apt-get install -y --no-install-recommends ca-certificates curl tini tzdata && \
    rm -rf /var/lib/apt/lists/*

# Set timezone
RUN ln -snf /usr/share/zoneinfo/${TZ} /etc/localtime && \
    echo ${TZ} > /etc/timezone

# Create non-root user and group
RUN groupadd -g ${APP_GROUP_ID} app && \
    useradd -u ${APP_USER_ID} -g app -d /app -s /usr/sbin/nologin app

COPY --from=build /release /app/bin
COPY --chmod=755 scripts/sh/healthcheck.sh /usr/local/bin/healthcheck.sh

USER app

WORKDIR /app

HEALTHCHECK --interval=60s --timeout=10s --start-period=15s --retries=3 \
    CMD ["/usr/local/bin/healthcheck.sh"]

# Settings come from environment variables; arguments go to the binary
ENTRYPOINT ["tini", "--", "/app/bin/app"]
