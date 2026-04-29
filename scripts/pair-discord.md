# Vincular bot de Discord con OpenClaw

Guia paso a paso. La parte de Discord Developer Portal es manual via navegador.

## 1. Crear la aplicacion en Discord

1. Ve a <https://discord.com/developers/applications>
2. Click **New Application** -> nombre: `OpenclawBuilders` (o el que quieras)
3. Tab **Bot** -> click **Add Bot** -> confirma
4. Click **Reset Token** -> copia el **Bot Token** (lo veras solo una vez; guardalo en tu password manager o pegalo en `.env` ahora)

## 2. Activar intents

En la misma pantalla del Bot, baja a **Privileged Gateway Intents** y activa:

- [x] **MESSAGE CONTENT INTENT** (obligatorio - sin esto el bot no lee tus mensajes)
- [x] **SERVER MEMBERS INTENT** (recomendado)
- [ ] PRESENCE INTENT (opcional, no necesario)

Click **Save Changes**.

## 3. Generar URL de invitacion

1. Tab **OAuth2** -> **URL Generator**
2. Scopes: marca `bot` y `applications.commands`
3. Bot Permissions: marca como minimo:
   - View Channels
   - Send Messages
   - Read Message History
   - Use Slash Commands
4. Copia la **Generated URL** (abajo)
5. Pegala en el navegador, elige un servidor de Discord donde tengas permisos de admin (puedes crear uno nuevo solo para pruebas), autoriza al bot.

## 4. Recoger los IDs

En Discord, activa **Modo Desarrollador**:
- Ajustes de usuario -> Avanzado -> Modo Desarrollador (ON)

Luego clic derecho:
- Sobre el icono del servidor -> **Copiar ID** -> ese es tu `DISCORD_SERVER_ID`
- Sobre tu propio nombre -> **Copiar ID** -> ese es tu `DISCORD_OWNER_USER_ID`

Pegalos en tu `.env` local (ya esta plantillado en `.env.example`).

## 5. Configurar OpenClaw

Desde Git Bash en este repo:

```bash
# Cargar el .env
source .env

# Verificar
echo "Token len: ${#DISCORD_BOT_TOKEN}"  # debe ser ~70 chars

# Activar canal Discord
openclaw config set channels.discord.enabled true --strict-json

# Pasar token via env reference (NO hardcodear)
openclaw config set channels.discord.token "env:DISCORD_BOT_TOKEN" --strict-json

# Reiniciar gateway para que tome los cambios
openclaw gateway restart
```

## 6. Pairing

1. Vuelve a Discord
2. Manda un DM al bot (privado, no en un canal del servidor)
3. El bot responde con un **codigo de emparejamiento** de 6 digitos
4. Pegalo en CLI:
   ```bash
   openclaw agent pair --code 123456
   ```
5. Ya esta. Manda otro DM probando algo: el bot responde via Qwen3-Coder local.

## 7. Probar el fallback

Para verificar que el fallback a Codex funciona:

```bash
# Parar Ollama temporalmente
taskkill //IM ollama.exe //F  # Git Bash en Windows

# DM al bot algo trivial. Deberia responder via Codex.

# Reanudar Ollama
ollama serve  # o reiniciar el servicio Windows
```

## Troubleshooting

- **Bot no responde al DM**: revisa que el gateway esta corriendo (`openclaw gateway status`) y que el token es valido (`openclaw channels list` o `openclaw config get channels.discord`).
- **"Invalid token"**: el token expira si haces "Reset Token" en el portal. Genera uno nuevo y actualiza `.env`.
- **"Missing Message Content Intent"**: vuelve al portal y actiavalo, luego reinicia el gateway.
