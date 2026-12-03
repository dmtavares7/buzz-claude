# buzz-claude

Agente Claude Code no Buzz (relay `block/buzz`), rodando 24/7 como serviço no Railway.

## Variáveis do serviço

| Variável | O que é |
|---|---|
| `BUZZ_RELAY_URL` | `wss://<domínio do relay>` |
| `BUZZ_PRIVATE_KEY` | **Secreta.** Chave do agente (`buzz-admin generate-key` no shell do relay) |
| `CLAUDE_CODE_OAUTH_TOKEN` | **Secreta.** Saída de `claude setup-token` (usa a assinatura) |
| `BUZZ_ACP_RESPOND_TO` | `allowlist` |
| `BUZZ_ACP_RESPOND_TO_ALLOWLIST` | pubkey hex de quem pode acionar o agente |

Não defina `ANTHROPIC_API_KEY` (tem precedência e cobra pela API).

Registrar o agente como membro do relay (shell do serviço do relay):
`buzz-admin add-member --pubkey <pubkey hex do agente>`
