# Agente Claude Code para o Buzz (relay block/buzz), rodando 24/7 no Railway.
# buzz-acp (harness) vem da imagem pública da Block; Claude via claude-agent-acp.
FROM ghcr.io/block/buzz-sprig:main AS sprig

FROM node:22-bookworm-slim
RUN apt-get update \
 && apt-get install -y --no-install-recommends git ca-certificates curl ripgrep \
 && rm -rf /var/lib/apt/lists/*

# sprig é um binário estático multi-comando: o nome do link define o comando.
COPY --from=sprig /usr/local/bin/sprig /usr/local/bin/sprig
RUN for n in buzz-acp buzz-agent buzz-dev-mcp buzz git-credential-nostr git-sign-nostr; do \
      ln -s sprig "/usr/local/bin/$n"; \
    done

# Fixado em 0.94.0: o buzz-acp pede ACP v2 no formato antigo e, a partir da 0.95.0,
# o adaptador exige o novo formato v2 ("Invalid params" no initialize). 0.94.0 negocia v1.
RUN npm install -g @agentclientprotocol/claude-agent-acp@0.94.0 @anthropic-ai/claude-code \
 && npm cache clean --force

COPY --chmod=0755 entrypoint.sh /usr/local/bin/entrypoint.sh
RUN useradd -m -d /home/agent agent && install -d -o agent -g agent /workspace
USER agent
WORKDIR /workspace
ENV HOME=/home/agent \
    BUZZ_ACP_AGENT_COMMAND=claude-agent-acp

# Autenticação: CLAUDE_CODE_OAUTH_TOKEN (claude setup-token) = assinatura.
# NÃO defina ANTHROPIC_API_KEY: ela tem precedência e cobra pela API.
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
