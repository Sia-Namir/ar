# syntax=docker/dockerfile:1
# Pinned official NGINX image; Xray Core is fetched from its official release.
FROM nginx:1.31.11-trixie

ARG XRAY_VERSION=26.12.22
ENV UUID="" \
    VMESS_WSPATH="/vmess" \
    VLESS_WSPATH="/vless" \
    XRAY_VERSION=${XRAY_VERSION}

USER root
ENV UUID=de04add9-5c68-8bab-950c-08cd5320df18

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl unzip gettext-base supervisor \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /etc/xray /usr/local/bin/xray /var/log/supervisor

RUN set -eux; \
    base="https://github.com/XTLS/Xray-core/releases/download/v${XRAY_VERSION}"; \
    curl -fL --retry 3 "${base}/Xray-linux-64.zip" -o /tmp/xray.zip; \
    curl -fL --retry 3 "${base}/Xray-linux-64.zip.dgst" -o /tmp/xray.dgst; \
    echo "=== Checksum file ==="; \
    cat /tmp/xray.dgst; \
    expected="$(awk -F '= ' '/256=/ {gsub(/[[:space:]\r]/, "", $2); print $2; exit}' /tmp/xray.dgst)"; \
    test "${#expected}" -eq 64; \
    actual="$(sha256sum /tmp/xray.zip | awk '{print $1}')"; \
    test "$expected" = "$actual"; \
    unzip -q /tmp/xray.zip -d /tmp/xray; \
    install -m 0755 /tmp/xray/xray /usr/local/bin/xray/xray; \
    rm -rf /tmp/xray /tmp/xray.zip /tmp/xray.dgst

COPY config.json.template /etc/xray/config.json.template
COPY nginx.conf.template /etc/nginx/nginx.conf.template
COPY supervisord.conf /etc/supervisor/conf.d/supervisord.conf
COPY entrypoint.sh /usr/local/bin/entrypoint.sh

RUN sed -i 's/\r$//' /usr/local/bin/entrypoint.sh \
    && chmod 755 /usr/local/bin/entrypoint.sh

RUN chmod 0755 /usr/local/bin/entrypoint.sh \
    && ln -sf /usr/local/bin/xray/xray /usr/local/bin/xray-core

EXPOSE 80

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["/usr/bin/supervisord", "-n", "-c", "/etc/supervisor/supervisord.conf"]
