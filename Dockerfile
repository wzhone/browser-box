# syntax=docker/dockerfile:1.7

FROM debian:bookworm-slim AS apt-base

ENV DEBIAN_FRONTEND=noninteractive
ENV DISPLAY=:1
ENV VNC_PORT=5901
ENV WEBSOCKIFY_PORT=6081
ENV WIDTH=1440
ENV HEIGHT=900
ENV DEPTH=24
ENV START_URL=https://example.com
ENV BASIC_AUTH_USER=browser
ENV HOME=/home/browser
ENV USER=browser

RUN rm -f /etc/apt/apt.conf.d/docker-clean \
    && echo 'Binary::apt::APT::Keep-Downloaded-Packages "true";' > /etc/apt/apt.conf.d/keep-cache

# 远程显示基础层
FROM apt-base AS remote-stack

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt/lists,sharing=locked \
    apt-get update && apt-get install -y --no-install-recommends \
    tigervnc-standalone-server \
    novnc \
    websockify \
    nginx \
    supervisor \
    ca-certificates \
    openssl \
    fonts-noto-cjk \
    dbus-x11 \
    procps \
    x11-xserver-utils \
    x11-utils

# 浏览器层
FROM remote-stack AS browser-stack

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt/lists,sharing=locked \
    apt-get update && apt-get install -y --no-install-recommends \
    chromium

# 窗口管理器层
FROM browser-stack AS desktop-stack

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt/lists,sharing=locked \
    apt-get update && apt-get install -y --no-install-recommends \
    openbox \
    xterm

# 运行层
FROM desktop-stack AS runtime

# 非 root 用户运行浏览器和桌面，避免所有 GUI 进程都以 root 身份运行。
RUN useradd -m -s /bin/bash browser \
    && mkdir -p /home/browser/.config/openbox /home/browser/.config/browser-box \
    && chown -R browser:browser /home/browser

COPY config/nginx.conf /etc/nginx/nginx.conf
COPY config/supervisord.conf /etc/supervisor/supervisord.conf
COPY config/openbox-menu.xml /home/browser/.config/openbox/menu.xml
COPY scripts/wait-for-display /usr/local/bin/wait-for-display
COPY scripts/run-chromium /usr/local/bin/run-chromium
COPY entrypoint.sh /entrypoint.sh

RUN chmod 0644 /home/browser/.config/openbox/menu.xml \
    && sed '/debian-menu.xml/d' /etc/xdg/openbox/rc.xml > /home/browser/.config/openbox/rc.xml \
    && perl -0pi -e 's#(<context name="Desktop">.*?<mousebind button="Right" action="Press">\s*<action name="Focus"/>\s*<action name="Raise"/>\s*)</mousebind>#$1      <action name="ShowMenu"><menu>root-menu</menu></action>\n    </mousebind>#s' /home/browser/.config/openbox/rc.xml \
    && chmod +x /entrypoint.sh /usr/local/bin/wait-for-display /usr/local/bin/run-chromium \
    && chown -R browser:browser /home/browser

USER browser
WORKDIR /home/browser

EXPOSE 8443

CMD ["/entrypoint.sh"]
