# Monitor de Servicos HTTP com Alerta Anti-Spam

Monitor leve em Bash e `curl` que verifica a disponibilidade de um servico HTTP (porta `8000` em Docker no ambiente local), grava log de auditoria e envia notificacoes no Telegram apenas quando ocorre mudanca de estado.

## Regras de negocio
- Codigos HTTP `2xx` e `3xx` sao classificados como `OK`; qualquer outro codigo (incluindo `000` por falha de conexao ou timeout) e classificado como `FALHA`.
- O ultimo estado fica salvo em `logs/ultimo_estado.txt`.
- Transicao `OK -> FALHA`: envia `[ALERTA]` uma unica vez (evita spam durante quedas prolongadas).
- Transicao `FALHA -> FALHA`: apenas registra no log de auditoria, sem reenviar mensagem.
- Transicao `FALHA -> OK`: envia `[RECUPERADO]`.
- Segredos (`TELEGRAM_BOT_TOKEN` e `TELEGRAM_CHAT_ID`) ficam apenas no `.env`, ignorado pelo Git e nunca gravados nos logs.

## Estrutura
- `docker-compose.yml`: alvo HTTP local em `python:3.12-alpine` (`127.0.0.1:8000`).
- `scripts/monitor.sh`: rotina de checagem com trava `flock`, auditoria e disparo no Telegram.
- `.env.example`: modelo das variaveis de ambiente sem valores sensiveis.
- `DOCS.md`: documentacao tecnica e operacional.
