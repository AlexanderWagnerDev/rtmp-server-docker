FROM alexanderwagnerdev/alpine:builder AS builder

ARG LIBRTMP2_SERVER_REPO=https://github.com/OpenRTMP/librtmp2-server.git
ARG LIBRTMP2_SERVER_REF=v0.11.0

ENV CARGO_NET_GIT_FETCH_WITH_CLI=true

RUN apk update && \
    apk upgrade && \
    apk add --no-cache build-base rust cargo git openssl openssl-dev pkgconf sqlite-dev ca-certificates && \
    rm -rf /var/cache/apk/*

WORKDIR /build

RUN set -eux; \
    git clone "${LIBRTMP2_SERVER_REPO}" librtmp2-server; \
    cd librtmp2-server; \
    git checkout "${LIBRTMP2_SERVER_REF}"; \
    cargo update -p librtmp2; \
    cargo build --release

FROM alexanderwagnerdev/alpine:latest

RUN apk update && \
    apk upgrade && \
    apk add --no-cache libgcc wget ca-certificates && \
    rm -rf /var/cache/apk/*

COPY --from=builder /build/librtmp2-server/target/release/librtmp2-server /usr/local/bin/librtmp2-server
COPY --from=builder /build/librtmp2-server/.env.example /etc/librtmp2-server/.env

RUN adduser -D -H -s /sbin/nologin openrtmp && \
    mkdir -p /data /etc/librtmp2-server && \
    chown -R openrtmp:openrtmp /data /etc/librtmp2-server

ENV LRTMP2_DB=/data/server.db

# The server reads .env from its working directory.
WORKDIR /etc/librtmp2-server

USER openrtmp

EXPOSE 1935/tcp 8080/tcp

HEALTHCHECK --interval=30s --timeout=5s --retries=3 \
    CMD wget -qO- http://127.0.0.1:8080/api/v1/health || exit 1

ENTRYPOINT ["librtmp2-server"]
