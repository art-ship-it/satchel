# How Satchel works

Satchel is one SwiftUI app that talks to a local copy of [Ollama](https://ollama.com).

```
Satchel.app  ──►  Ollama engine (127.0.0.1, this Mac only)  ──►  model files
     │                                                              │
     └──────────────►  Satchel Data folder  ◄───────────────────────┘
```

## The Satchel Data folder

Everything lives in one folder, on the Mac or on a drive:

| Folder | Contents |
|---|---|
| `Conversations` | Your chats |
| `Memory` | What Satchel remembers about you and your instructions |
| `Documents` | Files you attached or that Satchel saved |
| `Generated` | Pictures created from text |
| `Models` | Language models downloaded through Ollama |
| `Engine` | The Ollama program, and the optional Kokoro voice |
| `Configuration` | Settings and the setup marker |
| `Backups` | Automatic backups of chats and memory |
| `Logs` | Engine log |

If the app itself sits on a writable drive (for example `/Volumes/MyDrive/Satchel.app`), that drive's **Satchel Data** folder is used automatically. Otherwise Satchel remembers the folder you chose.

## The engine

Satchel starts its own Ollama process with these settings, so it never uses or changes another Ollama installation:

- `OLLAMA_MODELS` points at your `Models` folder
- `OLLAMA_HOST` is `127.0.0.1` on a private port, so nothing else on the network can reach it
- only one model is loaded at a time, which keeps memory use low on 8 GB Macs

The engine is stopped when Satchel quits.

## Answering

For each message Satchel builds a prompt from your memory items, the recent conversation, any attached documents and, if switched on, web results. The model streams its reply back. In Code mode a code model is used if you installed one, and when you attach a picture the vision model reads it.

## Actions

When Actions is on (Settings), the model may request a tool such as "add a calendar event" or "write a file". Satchel shows what it wants to do and waits for your approval. **Changes** mode asks before anything that modifies something; **All** asks before everything.

## Connections

Connections (GitHub, Google files, Mail, Reminders, Contacts, Notes, a notes folder, Notion, Todoist and your own services) are built in and off until you switch them on in Settings. Each one is a set of tools the model can ask for, and they go through the same approval step as Actions. Anything that changes something is always confirmed first, and after Satchel has read outside text the changing tools are switched off for that message. Tokens live in separate small files, readable only by your Mac account, and are never part of a backup or the action log. The code is in `Connections.swift`, `Connectors.swift` and `Mail.swift`.

## While it works

The status line under a reply ("Thinking", "Searching the web…") is shown with a small working indicator and a list of steps so far. Dictation shows a level bar while the microphone is open and keeps the words only when you stop or send.

## Setup

`Setup.swift` holds the folder logic, the engine download with checksum verification, and the helpers. `SetupView.swift` is the first-run wizard. The voice installer is a shell script embedded in `KokoroServer.swift`.
