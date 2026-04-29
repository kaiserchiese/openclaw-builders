#!/usr/bin/env bash
# OpenclawBuilders - Script de instalacion (referencial)
# Ejecutar paso a paso, NO de golpe. Hay pasos interactivos (OAuth, Discord).
# Probado en Windows 11 + Git Bash + Node 22.18.0.

set -euo pipefail

echo "=== Fase A: Tooling ==="
# Ollama (instalador silencioso via winget)
winget install --id Ollama.Ollama --silent --accept-package-agreements --accept-source-agreements --scope user

# Verificar Ollama
ollama --version

# OpenClaw CLI global
npm install -g openclaw@latest
openclaw --version

echo "=== Fase B: Modelo local ==="
ollama pull qwen3:8b-q4_K_M
ollama list
ollama run qwen3:8b-q4_K_M "Say hi in one short line."

echo "=== Fase C: Onboarding (INTERACTIVO) ==="
echo ">>> Ahora ejecuta manualmente:  openclaw onboard --install-daemon"
echo ">>> En el wizard NO configures canales ni modelo todavia."
read -p "Pulsa Enter cuando hayas terminado el wizard..."

echo "=== Fase D: Provider primario ==="
openclaw models set ollama/qwen3:8b-q4_K_M
openclaw models status --plain

echo "=== Fase E: Fallback Codex (INTERACTIVO, OAuth ChatGPT) ==="
echo ">>> Ahora ejecuta manualmente:  openclaw onboard --auth-choice openai-codex"
echo ">>> Cuando pregunte: 'Use existing values'"
echo ">>> Copia URL OAuth, autorizalo en el navegador, pega el callback completo."
read -p "Pulsa Enter cuando hayas autenticado..."
openclaw models fallbacks add openai-codex/gpt-5.3-codex
openclaw models status --plain

echo "=== Fase F: Discord (MUY INTERACTIVO) ==="
echo ">>> Sigue scripts/pair-discord.md"
echo ">>> Cuando tengas el bot token:"
echo ">>>   export DISCORD_BOT_TOKEN='TU_TOKEN'"
echo ">>>   openclaw config set channels.discord.enabled true --strict-json"
echo ">>>   openclaw config set channels.discord.token 'env:DISCORD_BOT_TOKEN' --strict-json"
echo ">>>   openclaw gateway restart"
echo ">>> Luego DM al bot desde Discord, pega el codigo en:"
echo ">>>   openclaw agent pair --code <CODIGO>"

echo "=== Fase H: Verificacion ==="
ollama list
openclaw gateway status
openclaw models status --plain
