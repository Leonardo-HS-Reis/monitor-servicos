# Documentacao Tecnica - Monitor de Servicos HTTP (monitor-servicos)

## 1. Objetivo e ambiente
- Verifica disponibilidade HTTP (padrao `http://localhost:8000`), grava auditoria e alerta via Bot API do Telegram apenas na mudanca de estado.
- Host Windows (PowerShell, Docker Desktop, Agendador de Tarefas) integrado ao ambiente Linux (WSL 2).

## 2. Arquivos principais
- `docker-compose.yml`: container de teste (`python:3.12-alpine`) vinculado apenas em `127.0.0.1:8000:8000`.
- `scripts/monitor.sh`: checagem HTTP com `curl`, trava `flock`, log em `logs/auditoria.log`, estado em `logs/ultimo_estado.txt` e notificacao via Telegram.
- `.env.example` / `.env`: modelo publico e configuracao privada (`SERVICE_URL`, `TIMEOUT_SECONDS`, `TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID`).
- `.gitignore`: ignora `.env` e `logs/`.

## 3. Seguranca e privacidade
- Porta de teste exposta apenas em loopback (`127.0.0.1`).
- Logs gravam somente data/hora, status, codigo HTTP e URL monitorada, sem credenciais nem identificadores pessoais.
- Envio de mensagens usa `--data-urlencode` no endpoint `sendMessage` de `api.telegram.org`.
- Checagem do alvo usa `curl -s ... || true`, registrando `http=000` sem duplicacao em falhas de conexao.

## 4. Erros encontrados na integracao e correcoes
- **HTTP 404 (`Not Found`) no `getUpdates`:** `TELEGRAM_BOT_TOKEN` no `.env` ainda continha placeholder ou caracteres extras; corrigido gravando o token com `read -r -s` e removendo espacos e aspas (`tr -d`).
- **Lista `result: []` vazia no `getUpdates`:** nenhuma mensagem recente estava na fila do bot; resolvido enviando mensagem direta ao bot criado e extraindo `chat.id` para o `.env`.
- **Execucao silenciosa sem gravar novas linhas no log:** descritor `9` aberto na sessao interativa manteve `/tmp/monitor-servicos.lock` travado no `flock -n 9`; liberado fechando o descritor na sessao (`exec 9>&-`).
- **Timeout na conexao (`curl (28)` apos 10s):** resolucao/rota IPv6 no WSL atrasava a conexao com `api.telegram.org`; corrigido forcando IPv4 com `curl -4`.
- **Timeout de DNS/HTTPS (`curl (28)` apos 5s) no envio:** o mesmo `TIMEOUT_SECONDS=5` usado no alvo local era curto para resolver DNS e abrir HTTPS no WSL; ajustado no disparo para `--connect-timeout 10 --max-time 15 --retry 2 --retry-delay 1`.

## 5. Procedimento de validacao ponta a ponta
1. Validar preenchimento do `.env` sem exibir segredos (`grep -cE` retornando `1` para token e `chat_id` numerico).
2. Validar sintaxe do script com `bash -n scripts/monitor.sh`.
3. Subir o container (`docker compose start alvo-http`) e executar `./scripts/monitor.sh` para confirmar a transicao `FALHA -> OK`.
4. Parar o container (`docker compose stop alvo-http`) e executar `./scripts/monitor.sh` duas vezes seguidas para confirmar a transicao `OK -> FALHA` e a supressao na repeticao `FALHA -> FALHA`.
5. Conferir as entradas em `logs/auditoria.log` e o estado salvo em `logs/ultimo_estado.txt`.

## 6. Resultado validado
- Disparo via IPv4 confirmado com retorno `"ok":true` na Bot API do Telegram.
- Transicao `FALHA -> OK` entregou 1 mensagem `[RECUPERADO]`.
- Transicao `OK -> FALHA` entregou 1 unica mensagem `[ALERTA]` na primeira falha e suprimiu o reenvio na segunda execucao consecutiva, mantendo ambas registradas em `logs/auditoria.log` com `http=000`.
