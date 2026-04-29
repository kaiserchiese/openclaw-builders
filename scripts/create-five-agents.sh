#!/usr/bin/env bash
# Crear 5 agentes, uno por modelo, todos bound al canal Discord.
# OpenClaw 2026.4.26 NO permite routing por Discord channel-ID dentro de un guild
# (el bind es a nivel "discord" entero). Por eso TODOS los agentes se atan al
# mismo canal Discord, y la diferenciacion sera por slash commands en runtime
# (ej: /mistral hola, /deepseek hola, ...).
#
# Para "1 canal Discord = 1 modelo" exacto haria falta o (a) un bot por modelo
# (5 apps en Dev Portal) o (b) que OpenClaw soporte routing channel-ID, lo
# que en 2026.4.26 no esta documentado/soportado.
#
# Pre-requisito: gateway corriendo + .env cargado en current shell.

set -euo pipefail

# Carga las API keys desde .env del repo (relativo a este script)
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
if [ -f "$SCRIPT_DIR/../.env" ]; then
  set -a
  . "$SCRIPT_DIR/../.env"
  set +a
fi

WORKSPACE_BASE="C:/Users/pioig/.openclaw"

declare -A AGENTS=(
  [deepseek-bot]="deepseek/deepseek-chat"
  [mistral-bot]="mistral/mistral-large-latest"
  [gpt4o-bot]="openai/gpt-4o"
  [qwen-bot]="ollama/qwen3:8b-q4_K_M"
  [gemma-bot]="ollama/gemma4"
  [soccer-battle]="deepseek/deepseek-reasoner"   # Agente dedicado soccer Pokemon-style
)

for name in "${!AGENTS[@]}"; do
  model="${AGENTS[$name]}"
  echo "=== Creating agent $name (model=$model) ==="
  openclaw agents add "$name" \
    --model "$model" \
    --workspace "$WORKSPACE_BASE/workspaces/$name" \
    --non-interactive \
    || echo "WARN: agent $name may already exist or gateway hung"
done

echo ""
echo "=== Listing agents ==="
openclaw agents list

echo ""
echo "=== Bind all to discord (same channel - differentiate by /<model> slash command at runtime) ==="
for name in "${!AGENTS[@]}"; do
  echo ">>> Binding $name <- discord"
  openclaw agents bind --agent "$name" --bind discord || true
done

echo ""
echo "=== Final bindings ==="
openclaw agents bindings

echo ""
echo "Done. Restart gateway: pkill -f 'openclaw gateway' && OPENCLAW_DISABLE_BONJOUR=1 nohup openclaw gateway > /tmp/gw.log 2>&1 &"
echo "Then in Discord: '/<model> hola' should route to the named agent."
