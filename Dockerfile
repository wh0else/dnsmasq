FROM alpine:3.25

# dnsmasq          - DNS/DHCP server
# ca-certificates  - trust store
# tzdata           - so TZ env var actually does something
# tini             - proper PID 1 / signal handling & zombie reaping
# bash             - entrypoint.sh uses bash features
RUN set -eu; \
    # No `apk update`: --no-cache fetches a fresh index on every apk call.
    # Keep `apk upgrade`: the alpine:3.x tag is rebuilt only occasionally, and
    # `apk add` does not upgrade packages already in the base image (e.g.
    # libssl3, zlib, busybox), so without it security fixes released since
    # the tag was built never reach the image.
    apk upgrade --no-cache; \
    apk add --no-cache \
        dnsmasq \
        ca-certificates \
        tzdata \
        tini \
        bash; \
    rm -rf /tmp/* /var/cache/apk/*

COPY --chmod=755 entrypoint.sh /usr/local/bin/entrypoint.sh

EXPOSE 53/tcp 53/udp 67/udp

# Confirms dnsmasq is actually answering queries, not just that the process exists.
# "localhost" resolves locally without hitting upstream forwarders, so this stays
# fast even if internet uplink is down.
HEALTHCHECK --interval=30s --timeout=5s --retries=3 --start-period=10s \
    CMD nslookup -timeout=2 localhost 127.0.0.1 >/dev/null 2>&1 || exit 1

ENTRYPOINT ["/sbin/tini", "--", "/usr/local/bin/entrypoint.sh"]