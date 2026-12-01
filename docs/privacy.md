# Privacy

**Short version:** your conversations never leave your Mac.

## What stays on your Mac

- Chats, memory, documents and generated pictures, in the Satchel Data folder you chose
- The language model and the engine that runs it
- Voice dictation, handled by macOS speech recognition

## When Satchel uses the internet

| When | What is contacted | What is sent |
|---|---|---|
| Setup: engine | GitHub (the Ollama releases) | A normal download request |
| Setup: model | The Ollama model library | A normal download request |
| Optional voice install | GitHub and Hugging Face (through the installer script) | Normal download requests |
| Web search, **only if you turn it on** | DuckDuckGo and Wikipedia | Your search words |
| Pictures, **only if you turn it on** | Draw Things on this Mac (`127.0.0.1:7860`) | Your picture prompt, never leaving the Mac |

With Web access set to **Off** (the default) Satchel does not search the web.

## What Satchel does not do

- No account, no sign-in, no analytics, no crash reporting
- No cloud AI service
- No data collected by the project

## What macOS still keeps

macOS has its own records: recently used files, privacy permission choices, notifications and system logs. If you use dictation, Apple's speech recognition may be involved depending on your Mac's settings. Draw Things stores its own settings and models in your Mac's Library folder. Satchel cannot remove any of this, so describing any Mac app as leaving "no trace" would be overstating.

## Removing everything

Quit Satchel, delete **Satchel.app** and your **Satchel Data** folder. If you used the Mac default folder, it is `~/Library/Application Support/Satchel`.
