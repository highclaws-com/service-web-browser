FROM cloakhq/cloakbrowser@sha256:62d4aa2d89525757e477df822ceb39bffcfbd9956c073b2ce84a7fee4f5ff5ea AS cloakbrowser
FROM ghcr.io/m1k1o/neko/chromium:3.2.0

# Keep Neko's Xorg/WebRTC stack and replace only the Chromium executable.
COPY --from=cloakbrowser /root/.cloakbrowser/chromium-146.0.7680.177.5/ /opt/cloakbrowser/
COPY --from=cloakbrowser /app/BINARY-LICENSE.md /usr/share/doc/cloakbrowser/BINARY-LICENSE.md

# Fonts for Unicode "styled text" (e.g. 𝙆𝙝𝙪𝙨𝙪𝙨, U+1D400–1D7FF Mathematical
# Alphanumerics) and other scripts missing from the base image, which
# otherwise render as tofu boxes. Carlito/Caladea are metric-compatible
# stand-ins for Calibri/Cambria so Windows-targeted layouts don't shift.
RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
       fonts-noto-core fonts-crosextra-carlito fonts-crosextra-caladea \
    && rm -rf /var/lib/apt/lists/* \
    && fc-cache -f

COPY supervisor.conf /etc/neko/supervisord/chromium.conf
COPY entrypoint.sh /etc/neko/entrypoint.sh
COPY policies.json /etc/chromium/policies/managed/policies.json
COPY auto-login.js override.css /var/www/
RUN sed -i \
    -e 's|<head>|<head><script src="auto-login.js"></script><link rel="stylesheet" href="override.css" />|' \
    -e 's|<title>n.eko</title>|<title>Web Browser</title>|' \
    /var/www/index.html
