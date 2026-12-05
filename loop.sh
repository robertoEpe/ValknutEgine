#!/usr/bin/env bash
# Ejecuta iteraciones del agente maestro hasta terminar, bloquearse o llegar al máximo.
# Uso: ./loop.sh [max_iteraciones]   (por defecto 30)
set -uo pipefail

MAX="${1:-30}"
LOG_DIR="logs"
mkdir -p "$LOG_DIR"

estado() { grep -m1 '^ESTADO:' PROGRESS.md | awk '{print $2}'; }

for i in $(seq 1 "$MAX"); do
  e="$(estado)"
  if [[ "$e" == "COMPLETADO" || "$e" == "BLOQUEADO" ]]; then
    echo ">> ESTADO: $e. Fin del loop. Revisa PROGRESS.md."
    exit 0
  fi

  ts="$(date +%Y%m%d-%H%M%S)"
  echo ">> Iteración $i/$MAX ($ts)"

  claude -p "$(cat PROMPT_MAESTRO.md)" \
    --max-turns 200 \
    --output-format text \
    2>&1 | tee "$LOG_DIR/iter-$ts.log"

  # Red de seguridad: si el maestro no hizo commit, guarda lo que haya.
  if [[ -n "$(git status --porcelain)" ]]; then
    git add -A && git commit -q -m "wip: iteración $i sin commit del maestro ($ts)"
  fi

  sleep 5
done

echo ">> Se alcanzó el máximo de $MAX iteraciones."
