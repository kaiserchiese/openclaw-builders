# AGENTS.md

> Comportamiento del agente: que herramientas usa, como decide, que NO debe hacer.

## Herramientas disponibles

TBD

## Decision tree

TBD

## Restricciones

- No ejecutar comandos destructivos sin confirmacion explicita
- No tocar la configuracion de OpenClaw (`openclaw onboard`, `openclaw config set`) — eso lo hace el usuario desde otra terminal
- Ningun token o secreto debe aparecer en los mensajes del agente

---

Este archivo se rellena cuando definamos la tarea concreta del agente.
