# Documentacao Tecnica - Monitor de Servicos HTTP (monitor-servicos)

## 1. Objetivo e ambiente
- Verifica disponibilidade HTTP (padrao `http://localhost:8000`), grava auditoria e alerta no Telegram apenas na mudanca de estado.
- Host Windows (PowerShell, Docker Desktop, Agendador de Tarefas) + Ubuntu WSL 2.

## 2. Arquivos principais
- `docker-compose.yml`: container `monitor-alvo-8000` (`python:3.12-alpine`) em `127.0.0.1:8000:8000`.
- `scripts/monitor.sh`: checagem com `curl`, trava `flock`, log em `logs/auditoria.log`, estado em `logs/ultimo_estado.txt` e alerta Telegram.
- `.env.example` / `.env`: modelo publico e configuracao privada (`SERVICE_URL`, `TIMEOUT_SECONDS`, `TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID`).
- `.gitignore`: ignora `.env` e `logs/`.

## 3. Seguranca
- Porta vinculada somente em `127.0.0.1`; logs nunca gravam segredos; envio usa `--data-urlencode`.
- Disparo via endpoint `sendMessage` da Bot API do Telegram (`api.telegram.org`) lendo `TELEGRAM_BOT_TOKEN` do `.env`.
- Checagem HTTP usa `curl -s ... || true`, gravando `http=000` sem duplicacao em quedas.
