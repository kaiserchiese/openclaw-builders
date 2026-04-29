# OpenclawBuilders

Laboratorio personal de [OpenClaw](https://github.com/openclaw/openclaw) en PC local con cadena multi-provider y bot de Discord.

Esta instancia es **independiente** del OpenClaw que corre en mi servidor. Aqui experimentamos con un agente teledirigido (TBD) y la idea de un canal Discord por modelo.

## Hardware

- RTX 4070 Laptop, 8 GB VRAM
- Windows 11 (Build 26100)
- Node 22.18.0 / npm 11.5.2

## Cadena de modelos

| Posicion | Provider/modelo | Origen |
|---|---|---|
| Primario | `deepseek/deepseek-chat` | API DeepSeek (cloud, +rapido +barato) |
| Fallback 1 | `mistral/mistral-large-latest` | API Mistral (cloud) |
| Fallback 2 | `openai/gpt-4o` | API OpenAI (service-account key) |
| Fallback 3 | `ollama/qwen3:8b-q4_K_M` | Local (5.2 GB, full-GPU en 4070 8GB) |
| Fallback 4 | `ollama/gemma4` | Local (9.6 GB, partial-offload) |

Todas las claves se leen desde `.env` (gitignored) o `setx` user env vars; nunca en plaintext en `openclaw.json`.

## Reproducir la instalacion

Pasos resumidos. Ver `scripts/setup.sh` para detalle:

```bash
# 1. Instalar Ollama (silencioso)
winget install --id Ollama.Ollama --silent --accept-package-agreements --accept-source-agreements --scope user

# 2. Modelos locales
ollama pull qwen3:8b-q4_K_M
ollama pull gemma4

# 3. OpenClaw CLI
npm install -g openclaw@latest

# 4. Wizard onboarding (no-interactive con flags)
openclaw onboard --install-daemon --accept-risk --non-interactive --auth-choice ollama --flow quickstart --gateway-bind loopback --skip-channels --skip-search

# 5. Anadir providers cloud (.env debe tener API keys)
set -a; . .env; set +a
openclaw onboard --auth-choice mistral-api-key --mistral-api-key "$MISTRAL_API_KEY" --secret-input-mode ref --non-interactive --accept-risk --skip-channels --skip-search --skip-daemon --skip-bootstrap --skip-skills --skip-ui --skip-health
openclaw onboard --auth-choice deepseek-api-key --deepseek-api-key "$DEEPSEEK_API_KEY" --secret-input-mode ref --non-interactive --accept-risk --skip-channels --skip-search --skip-daemon --skip-bootstrap --skip-skills --skip-ui --skip-health
OPENAI_API_KEY="$OPENAI_API_KEY" openclaw onboard --auth-choice openai-api-key --secret-input-mode ref --non-interactive --accept-risk --skip-channels --skip-search --skip-daemon --skip-bootstrap --skip-skills --skip-ui --skip-health

# 6. Cadena de modelos
openclaw config set agents.defaults.model.primary '"deepseek/deepseek-chat"' --strict-json
openclaw models fallbacks clear
openclaw models fallbacks add mistral/mistral-large-latest
openclaw models fallbacks add openai/gpt-4o
openclaw models fallbacks add ollama/qwen3:8b-q4_K_M
openclaw models fallbacks add ollama/gemma4

# 7. Mitigar bug Windows: desactivar bonjour mDNS (cuelga el gateway)
openclaw config set discovery.mdns.mode '"off"' --strict-json
openclaw config set plugins.entries.bonjour '{"enabled":false}' --strict-json

# 8. Discord channel + plugin
openclaw config set channels.discord '{"enabled":true,"token":{"source":"env","provider":"default","id":"DISCORD_BOT_TOKEN"},"groupPolicy":"allowlist","guilds":{"<SERVER_ID>":{"requireMention":false}}}' --strict-json
openclaw config set plugins.entries.discord '{"enabled":true}' --strict-json

# 9. Routing binding agente <- discord
openclaw agents bind --agent main --bind discord

# 10. (Opcional) 5 agentes adicionales, uno por modelo
bash scripts/create-five-agents.sh

# 11. Arrancar gateway (en Windows: nohup recomendado para sobrevivir el shell)
OPENCLAW_DISABLE_BONJOUR=1 nohup openclaw gateway > /tmp/gw.log 2>&1 &
```

## Estructura

```
.
|-- README.md                              Este archivo
|-- .gitignore                             Excluye secretos y runtime data
|-- .env.example                           Plantilla de vars de entorno
|-- config/
|   `-- openclaw.example.json              Copia sanitizada de ~/.openclaw/openclaw.json
|-- workspace/
|   |-- SOUL.md                            Persona del agente (TBD)
|   `-- AGENTS.md                          Comportamiento del agente (TBD)
`-- scripts/
    |-- setup.sh                           Script de instalacion completo
    |-- create-five-agents.sh              Crea 5 agentes (uno por modelo) y los ata a Discord
    `-- pair-discord.md                    Guia paso a paso del pairing Discord
```

## Estado al final de la sesion 2026-04-29

| Fase | Descripcion | Estado |
|------|-------------|--------|
| A    | Tooling (Ollama 0.22.0 + OpenClaw CLI 2026.4.26) | OK |
| B    | Modelo qwen3:8b-q4_K_M (5.2 GB) + gemma4 (9.6 GB) | OK |
| C    | Wizard onboarding (`--non-interactive` con flags) | OK con caveat (daemon falla por UAC, fallback Startup folder) |
| D    | Provider primario: deepseek/deepseek-chat | OK |
| E    | Cadena: mistral, openai, qwen3, gemma4 como fallbacks | OK |
| F.1  | Bot de Discord (`OpenclawBuildersNight`) creado y invitado al server | OK |
| F.2  | Plugin Discord carga, login WS exitoso 2 veces, pairing aprobado | OK |
| F.3  | Routing binding `main <- discord` configurado | OK |
| F.4  | **Bot responde a DM via cadena** | BLOQUEADO por bug Windows |
| G    | Repo `pioiglesias/openclaw-builders` con setup completo | OK (este commit) |
| H    | Verificacion end-to-end | Pendiente (depende de F.4) |

## Bug bloqueante: gateway HTTP/WS hang en Windows nativo

**Sintoma:** El proceso del gateway arranca, registra `agent model: <X>` y `http server listening`, abre el puerto TCP 18789. **Pero la capa HTTP/WS dentro del proceso no responde a peticiones.** Ni el dashboard (`http://127.0.0.1:18789/`), ni los clientes nativos (`openclaw status`, `openclaw agent`), ni el Discord plugin sidecar completan handshake. El proceso sigue con 600-900 MB de RAM pero efectivamente colgado.

Issue relacionada: [#67653](https://github.com/openclaw/openclaw/issues/67653) — "Windows: Gateway startup takes ~60s before Discord comes online", cerrada como fixed en `main` con cambios en `extensions/discord/src/monitor/provider.lifecycle.ts` (timeout READY 15s + restart). Nuestra version 2026.4.26 incluye fixes adyacentes pero el sintoma persiste en el hardware del autor.

**Mitigaciones intentadas (sin exito):**
- `OPENCLAW_DISABLE_BONJOUR=1` env var
- `discovery.mdns.mode = "off"` en config
- `plugins.entries.bonjour.enabled = false` en config
- `--auth-choice ollama --skip-channels --skip-search --skip-daemon --skip-bootstrap --skip-skills --skip-ui --skip-health` flags al wizard
- `nohup openclaw gateway` en background detached
- Reinicios multiples con `taskkill` agresivo + esperas largas

**Caminos de continuacion recomendados:**
1. **WSL2 (recomendado por OpenClaw oficialmente)**. `wsl --install` en PowerShell admin, reboot, instalar Ubuntu, repetir el setup ahi. OpenClaw funciona limpiamente sobre Linux.
2. **Esperar a una version `>2026.4.26`** con mas Windows fixes y reintentar.
3. **Modo TUI local** (`openclaw chat --local`) — bypass del gateway WS, usable para charlar con los modelos desde terminal mientras Discord no funcione.

## Caveats menores (resueltos)

- **Daemon como Scheduled Task fallo** porque `schtasks /Create` requiere PowerShell elevado (UAC). Solucion aplicada: cree manualmente un acceso directo `OpenClaw Gateway.lnk` en `%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\` que invoca `~/.openclaw/gateway.cmd` con ventana oculta (`WindowStyle=7`). El gateway arranca al login del usuario, NO al boot del sistema. Para Scheduled Task real: abrir PowerShell como admin y `openclaw daemon install`.
- **Token del gateway en plaintext** dentro de `~/.openclaw/openclaw.json`. Aceptable porque el gateway esta en `loopback` (127.0.0.1). La copia sanitizada en `config/openclaw.example.json` lo reemplaza por `<REDACTED>`.
- **Bonjour/mDNS** se atascaba en `state=probing` o `state=unannounced` consumiendo CPU. Mitigado con triple bloqueo (`OPENCLAW_DISABLE_BONJOUR=1` + `discovery.mdns.mode=off` + `plugins.entries.bonjour.enabled=false`).
- **OpenAI service-account key** (`sk-svcacct-...`) no se acepta via flag `--openai-api-key` (parser CLI rompe con doble guion). Solucion: pasar la key solo via env var `OPENAI_API_KEY`.

## Discord: agentes y canales

OpenClaw 2026.4.26 enruta a nivel de **guild completo**, no por canal Discord individual. Por eso el script `scripts/create-five-agents.sh` crea **6 agentes** atados al canal Discord, y la diferenciacion se hace por slash commands en runtime (`/<agente> hola`):

- `deepseek-bot` — `deepseek/deepseek-chat`
- `mistral-bot` — `mistral/mistral-large-latest`
- `gpt4o-bot` — `openai/gpt-4o`
- `qwen-bot` — `ollama/qwen3:8b-q4_K_M`
- `gemma-bot` — `ollama/gemma4`
- **`soccer-battle`** — `deepseek/deepseek-reasoner`, dedicado al narrador Pokemon-style (ver `workspace/agents/soccer-battle/SOUL.md` + `AGENTS.md`)

Para "1 canal Discord = 1 modelo" estricto haria falta o (a) un bot por modelo (apps separadas en Dev Portal) o (b) routing por channel-ID que la version actual no soporta.

## Tarea concreta del agente: Soccer Pokemon-Battle

Una vez Discord/gateway estable (post-bug Windows), el objetivo del lab es simular **partidos de futbol reales narrados turno a turno tipo Pokemon-battle, basados en estadistica real**.

**Como funcionaria:** elegir un partido real (ej. Madrid vs Barca, La Liga 2024-25, fecha X). Cargar event/pass/shot data + stats. El agente narra turnos ("Vinicius arranca con balon en mediocampo. Pasa a Bellingham (87% prob dado el contexto)... Bellingham dispara desde fuera del area (12% xG)... portero atrapa..."). Cada turno se samplea estocasticamente con probabilidades condicionales reales de los datos, no inventado.

**Fuentes de datos:**
- [soccerdata](https://github.com/probberechts/soccerdata) — Python: agregador FBref, ESPN, FotMob, Sofascore, Understat, Whoscored
- [StatsBomb open-data](https://github.com/statsbomb/open-data) — eventos detallados con coordenadas (Mundial finales, temporadas Messi La Liga, etc.)

**Por que casa con OpenClaw:** la cadena multi-modelo aprovecha cada motor donde brilla — Mistral/GPT-4o para narrativa fluida en espanol, DeepSeek-Reasoner para la logica probabilistica de cada turno, Qwen3 local para iteracion gratis. Fallback chain gestiona coste/calidad.

**Posible setup multi-canal Discord:**
- `#match-narration` -> agente con persona narrador hypeado en espanol
- `#stats-deepdive` -> agente analitico con datos crudos
- `#coaching-view` -> agente perspectiva tactica

Pendiente: definir `workspace/SOUL.md` (persona) y `workspace/AGENTS.md` (comportamiento + tools que llaman a soccerdata).

## Referencias

- Upstream: <https://github.com/openclaw/openclaw>
- Tutorial Codex: <https://lumadock.com/tutorials/openclaw-openai-codex-chatgpt-subscription>
- Tutorial Discord: <https://lumadock.com/tutorials/connect-openclaw-to-discord>
- Docs Discord channel: <https://docs.openclaw.ai/channels/discord>
- Bug Windows tracked: <https://github.com/openclaw/openclaw/issues/67653>
