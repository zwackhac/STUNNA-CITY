# STUNNA AI setup

This branch adds two clients that share one secure backend:

- Godot Editor dock: `addons/stunna_ai/`
- In-game chat scene: `scenes/stunna_ai_chat.tscn`
- Shared endpoint setting: `scripts/stunna_ai_config.gd`
- Backend: `backend/server.mjs`

## Important security rule

Do not put an OpenAI API key in Godot scripts, project settings, APK files, or GitHub. Set `OPENAI_API_KEY` as a secret environment variable on the backend host.

## Backend

Use a Node.js host that supports environment variables. Set:
- `OPENAI_API_KEY` (secret)
- `OPENAI_MODEL` (optional; defaults to `gpt-6.3-astra`)

Install dependencies with `npm install`, then run `npm start`. The service exposes `GET /health` and `POST /chat`.

After deployment, copy the HTTPS `/chat` endpoint into `scripts/stunna_ai_config.gd`, replacing `https://YOUR-BACKEND-DOMAIN/chat`.

## Godot

1. Open Project > Project Settings > Plugins.
2. Enable **STUNNA AI Assistant**.
3. To add the in-game assistant, open `Main.tscn` and instance `res://scenes/stunna_ai_chat.tscn` as a child of the root node.
4. Set the backend endpoint in `scripts/stunna_ai_config.gd`.

The Editor dock is an EditorPlugin. Android editor support is experimental, so if the dock is not available on your Android build, use the in-game assistant and manage the plugin files from the project.

## Current status

The UI and backend starter are added, but live AI chat will not work until the backend is deployed and its HTTPS URL is configured. This branch has not yet been run inside Godot or tested on an Android device.
