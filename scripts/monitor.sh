#!/usr/bin/env bash
set -euo pipefail
LOCK_FILE="/tmp/monitor-servicos.lock"
exec 9>"${LOCK_FILE}"
flock -n 9 || exit 0

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
ENV_FILE="${PROJECT_DIR}/.env"
LOG_FILE="${PROJECT_DIR}/logs/auditoria.log"
STATE_FILE="${PROJECT_DIR}/logs/ultimo_estado.txt"

if [[ -f "${ENV_FILE}" ]]; then
  # shellcheck disable=SC1090
  source "${ENV_FILE}"
fi

: "${SERVICE_URL:?Defina SERVICE_URL no arquivo .env}"
: "${TIMEOUT_SECONDS:=5}"

TIMESTAMP="$(date '+%Y-%m-%d %H:%M:%S')"
HTTP_CODE="$(curl -s -o /dev/null -w '%{http_code}' --max-time "${TIMEOUT_SECONDS}" "${SERVICE_URL}" || true)"

if [[ "${HTTP_CODE}" =~ ^[23] ]]; then
  STATUS="OK"
else
  STATUS="FALHA"
fi

PREV_STATUS="OK"
if [[ -f "${STATE_FILE}" ]]; then
  PREV_STATUS="$(<"${STATE_FILE}")"
fi

printf '%s | status=%s | http=%s | url=%s\n' "${TIMESTAMP}" "${STATUS}" "${HTTP_CODE}" "${SERVICE_URL}" >> "${LOG_FILE}"
printf '%s\n' "${STATUS}" > "${STATE_FILE}"

send_telegram() {
  local text="$1"
  if [[ -z "${TELEGRAM_BOT_TOKEN:-}" || -z "${TELEGRAM_CHAT_ID:-}" ]]; then
    return 0
  fi
  if [[ "${TELEGRAM_BOT_TOKEN}" == "seu_token_aqui" || "${TELEGRAM_CHAT_ID}" == "seu_chat_id_aqui" ]]; then
    return 0
  fi

  curl -4 -sS -o /dev/null --connect-timeout 10 --max-time 15 --retry 2 --retry-delay 1 \
    -X POST "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
    --data-urlencode "chat_id=${TELEGRAM_CHAT_ID}" \
    --data-urlencode "text=${text}" || true
}

if [[ "${PREV_STATUS}" == "OK" && "${STATUS}" == "FALHA" ]]; then
  send_telegram "[ALERTA] Servico fora do ar (${HTTP_CODE}) em ${SERVICE_URL} (${TIMESTAMP})"
elif [[ "${PREV_STATUS}" == "FALHA" && "${STATUS}" == "OK" ]]; then
  send_telegram "[RECUPERADO] Servico voltou ao ar (${HTTP_CODE}) em ${SERVICE_URL} (${TIMESTAMP})"
fi
