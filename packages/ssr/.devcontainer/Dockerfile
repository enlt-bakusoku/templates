FROM mcr.microsoft.com/devcontainers/typescript-node:24-bookworm

# bakusoku CLI。ポータルの install-bakusoku.sh を node の ~/.local/bin へ入れる
ARG INSTALL_URL=https://alpha-portal-d12c3.web.app/install-bakusoku.sh
# 未指定のビルドは v2.1.0。上書きは --build-arg BAKUSOKU_VERSION=vX.Y.Z
ARG BAKUSOKU_VERSION=v2.1.0
# pnpm は package.json の packageManager の版を corepack が取得する
RUN corepack enable pnpm
USER node
ENV COREPACK_ENABLE_DOWNLOAD_PROMPT=0 \
    HOME=/home/node \
    BIN_DIR=/home/node/.local/bin \
    PATH="/home/node/.local/bin:${PATH}"

RUN mkdir -p "${BIN_DIR}" \
    && curl -fsSL "${INSTALL_URL}" -o /tmp/install-bakusoku.sh \
    && BAKUSOKU_VERSION="${BAKUSOKU_VERSION}" bash /tmp/install-bakusoku.sh \
    && rm -f /tmp/install-bakusoku.sh \
    && command -v bakusoku \
    && bakusoku version
