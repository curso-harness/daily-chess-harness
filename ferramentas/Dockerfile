# Imagem do curso: Node 22, git e OpenCode, sem nada da sua máquina.
FROM node:22-bookworm-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends curl ca-certificates git iptables \
 && rm -rf /var/lib/apt/lists/*

# OpenCode pelo GitHub: no npm só existe a versão 1.x.
ARG OPENCODE_VERSION=2.4.1
RUN arq="$(uname -m)"; [ "$arq" = "aarch64" ] && arq=arm64 || arq=x64; \
    curl -fsSL "https://github.com/anomalyco/opencode/releases/download/v${OPENCODE_VERSION}/opencode-linux-${arq}.tar.gz" \
    | tar -xz -C /usr/local/bin \
 && opencode --version

# gitleaks (aula 3.3): os hooks do git rodam aqui dentro, junto com os commits.
ARG GITLEAKS_VERSION=8.30.1
RUN arq="$(uname -m)"; [ "$arq" = "aarch64" ] && arq=arm64 || arq=x64; \
    curl -fsSL "https://github.com/gitleaks/gitleaks/releases/download/v${GITLEAKS_VERSION}/gitleaks_${GITLEAKS_VERSION}_linux_${arq}.tar.gz" \
    | tar -xz -C /usr/local/bin gitleaks \
 && gitleaks version

# Navegador para os testes de tela (aula 4.2): o Chromium do Playwright, com as
# bibliotecas do sistema, numa pasta que todo usuário lê. A versão do
# @playwright/test do projeto tem que ser a mesma (1.65.1).
ENV PLAYWRIGHT_BROWSERS_PATH=/ms-playwright
RUN npx -y playwright@1.65.1 install --with-deps chromium && chmod -R a+rX /ms-playwright

# A entrada fecha a rede local e passa para o usuário comum (node, uid 1000).
COPY entrada.sh /usr/local/bin/entrada.sh
RUN chmod 755 /usr/local/bin/entrada.sh
ENTRYPOINT ["/usr/local/bin/entrada.sh"]
WORKDIR /projeto
