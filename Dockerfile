ARG CHROMIUM_VERSION=158.0.8127.36
ARG CAMOUWOLF_VERSION=${CHROMIUM_VERSION}-1
FROM ghcr.io/m1k1o/neko/chromium:3.2.0 AS neko

FROM neko AS camouwolf
RUN apt-get update && apt-get install -y --no-install-recommends unzip
ARG CAMOUWOLF_VERSION
ADD --checksum=sha256:a876039953fe2d8bae1589f40cdc07d5f9f9928e488d5d8a0cb100d5607a2120 \
    https://github.com/CamouBrowser/camouwolf/releases/download/v${CAMOUWOLF_VERSION}/camouwolf-${CAMOUWOLF_VERSION}-lin.x86_64.zip /tmp/
RUN unzip -q /tmp/camouwolf-*.zip -d /opt \
    -x '*/fonts/*' '*/fontconfig/*' '*/linux-desktop/*' '*.pak.info'

FROM neko AS launcher
RUN apt-get update && apt-get install -y --no-install-recommends python3-venv \
    && python3 -m venv /opt/venv \
    && /opt/venv/bin/pip install --no-cache-dir --no-compile camouwolf==0.2.0 \
    && /opt/venv/bin/python3 -c \
       'from camoucore.fpgen_model import ensure_fpgen_model; ensure_fpgen_model()' \
    && cd /opt/venv/lib/python*/site-packages/playwright/driver \
    && rm -rf node package/lib/vite

FROM neko
ARG CHROMIUM_VERSION
ARG CAMOUWOLF_VERSION

# Keep Neko's Xorg/WebRTC stack and replace only the Chromium executable.
COPY --from=camouwolf /opt/camouwolf-${CAMOUWOLF_VERSION}/ /opt/camouwolf/
COPY --from=launcher /opt/venv/ /opt/venv/
ADD --chmod=644 --checksum=sha256:43fa298d43133045a6477c1b74517ae5a36995707de90570ba4195edc8bd4b12 \
    https://raw.githubusercontent.com/CamouBrowser/camouwolf/v${CAMOUWOLF_VERSION}/LICENSE.md /usr/share/doc/camouwolf/LICENSE.md
ADD --chmod=644 --checksum=sha256:368cca1106be99d39ecd32a38d8305585d802a475effb66380b91ffc9bcf709b \
    https://raw.githubusercontent.com/chromium/chromium/${CHROMIUM_VERSION}/LICENSE /usr/share/doc/camouwolf/LICENSE

# Fonts for Unicode "styled text" (e.g. 𝙆𝙝𝙪𝙨𝙪𝙨, U+1D400–1D7FF Mathematical
# Alphanumerics) and other scripts missing from the base image, which
# otherwise render as tofu boxes. Carlito/Caladea are metric-compatible
# stand-ins for Calibri/Cambria so Windows-targeted layouts don't shift.
RUN chmod 755 /usr/share/doc/camouwolf \
    && apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
       fonts-noto-core fonts-crosextra-carlito fonts-crosextra-caladea \
    && rm -rf /var/lib/apt/lists/* \
    && fc-cache -f

COPY supervisor.conf /etc/neko/supervisord/chromium.conf
COPY entrypoint.py /etc/neko/entrypoint.py
COPY policies.json /etc/chromium/policies/managed/policies.json
COPY auto-login.js override.css /var/www/
RUN sed -i \
    -e 's|<head>|<head><script src="auto-login.js"></script><link rel="stylesheet" href="override.css" />|' \
    -e 's|<title>n.eko</title>|<title>Web Browser</title>|' \
    /var/www/index.html
