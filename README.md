<div align="center">

<img src="Resources/AppIcon.png" width="128" alt="Satchel icon">

# Satchel

**A private AI assistant that lives on your Mac, or on a USB drive you carry with you.**
Chats, memory, documents, voice and more, running on your own hardware with no account and no subscription.

[**Download**](https://github.com/art-ship-it/satche/releases/latest) · [Install in one line](#install) · [Privacy](docs/privacy.md) · [Troubleshooting](docs/troubleshooting.md)

</div>

---

<p align="center">
  <img src="docs/screenshots/chat.png" width="860" alt="Satchel chat window">
</p>

<p align="center">
  <img src="docs/screenshots/setup.png" width="280" alt="First-run setup">
  <img src="docs/screenshots/memory.png" width="280" alt="Memory">
  <img src="docs/screenshots/settings.png" width="280" alt="Settings">
</p>

## What it is

Satchel is a native macOS app (SwiftUI) that runs open language models on your Mac through [Ollama](https://ollama.com). Everything it knows and everything you say stays in one folder you choose. There is no sign-in, no cloud service and no analytics.

It was built for small Macs. It works well on an 8 GB MacBook Air with a 4-billion-parameter model, and uses bigger models when your Mac has the memory.

## Features

| | |
|---|---|
| **Chat** | Streaming answers, conversation history, rename, search, notes per chat. Talk mode for everyday questions and Code mode with a code panel. |
| **Memory** | Things you want Satchel to always remember, with categories, search, editing and suggestions. You decide what is kept. |
| **Documents and pictures** | Attach or drag in PDFs, Word files, text, code and images. Pictures are read by a vision model. |
| **Voice** | Dictate with the microphone. Answers can be read aloud with the standard Mac voice or an optional natural offline voice (Kokoro). |
| **Web search (optional)** | Off by default. When you turn it on it uses DuckDuckGo and Wikipedia with no account. Only your search words leave the Mac. |
| **Actions (optional)** | Off by default. Lets Satchel create calendar events, draft emails, read and write files in your folder, and run commands, always showing you what it will do and asking first. |
| **Pictures from text (optional)** | Off by default. Connects to the free [Draw Things](https://drawthings.ai) app on your Mac. See [Image generation](#image-generation). |
| **Your folder** | A **Satchel Data** folder holds models, chats, memory, documents and generated files. Put it on the Mac or on a USB drive. |
| **Safe Eject** | When the folder is on a drive, one button saves everything and ejects it. |
| **Orange, calm look** | A warm theme with light and dark appearance and several colour presets. |

## Requirements

- A Mac with **Apple silicon** (M1 or newer)
- **macOS 14 (Sonoma)** or newer
- **8 GB of memory** or more
- About **5 GB** of free space for the app, engine and the small default model (more for bigger models)
- An internet connection **during setup only**, to download the engine and the model

## Install

### Easiest: one line in Terminal

Open **Terminal** (press Cmd+Space, type `Terminal`, press Enter) and paste:

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/art-ship-it/satche/main/install.sh)"
```

This downloads the latest release, checks its checksum, puts **Satchel.app** in your `~/Applications` folder and opens it. It does not ask for an administrator password.

To put the app on a USB drive instead, add the drive's location:

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/art-ship-it/satche/main/install.sh)" -- --to "/Volumes/YourDrive"
```

### Or download it yourself

1. Go to the [latest release](https://github.com/art-ship-it/satche/releases/latest).
2. Download **Satchel-arm64.zip** (or the **.dmg**).
3. Unzip it and drag **Satchel.app** wherever you like: Applications, a folder, or a USB drive.

Because Satchel is not notarised by Apple, a browser download is marked as "from the internet" and macOS may refuse to open it the first time. See [First launch](#first-launch). The one-line install avoids this.

## First launch

If macOS says the app "cannot be opened because the developer cannot be verified":

1. Click **Done** (not Move to Bin).
2. Open **System Settings > Privacy & Security**, scroll down and click **Open Anyway** next to Satchel.
3. Confirm. You only need to do this once.

That step needs your normal login password on some Macs. If you cannot or do not want to do it, use the one-line install above, which does not hit this prompt at all.

## Setup

The first time you open Satchel a short setup guides you:

1. **Welcome.**
2. **Where to keep your data.** Choose a folder on this Mac, or a USB or external drive. Satchel creates a **Satchel Data** folder there. If the app itself is already on a drive, that drive is used automatically.
3. **Engine.** Satchel downloads the Ollama engine into your folder and verifies it.
4. **Model.** Pick a chat model. Satchel recommends one for your Mac's memory (`qwen3:4b-instruct` for 8 GB, larger for 16 GB and up).
5. **Extras.** Your name, anything it should always remember, and the optional natural voice.
6. **Done.**

Everything that setup downloads goes into your **Satchel Data** folder.

### Mac or USB?

| | Folder on the Mac | Folder on a USB or external drive |
|---|---|---|
| Speed | Fastest | Depends on the drive. Use an SSD if you can. |
| Portable | No | Yes: plug into another Apple-silicon Mac and carry on |
| Space | Uses your Mac's storage | Uses the drive. Models are several GB. |
| Leaving no trace | Data stays on the Mac | Chats, models and memory stay on the drive |

Use a drive formatted **APFS** or **Mac OS Extended**. Drives formatted exFAT or FAT can lose permissions and are slower. Satchel checks that the drive is writable before it starts.

## Privacy

- All chats, memory, documents and models are stored in your **Satchel Data** folder and nowhere else you did not choose.
- Satchel has **no account, no telemetry and no cloud AI**. The language model runs on your Mac.
- The network is used only for: downloading the engine and models during setup (from GitHub and the Ollama model library), the optional voice install, and web search if you switch it on.
- The Ollama engine that Satchel starts listens on this Mac only.
- macOS itself still keeps its own records, such as the list of recent items, permission choices and system logs. Satchel cannot remove those, so "no trace" cannot be absolute on any Mac app.

Details are in [docs/privacy.md](docs/privacy.md).

## Image generation

Satchel can ask for pictures with `/image a lighthouse at sunset` or "draw a picture of ...". It is **off by default** because image models are heavy: an 8 GB Mac cannot run them through Ollama.

You can switch it on in **Settings > AI models > Picture maker**:

- **Draw Things app (recommended).** Install the free Draw Things app, download a small image model inside it, open its settings and turn on the API server (port 7860). Satchel pauses the chat model to free memory, asks Draw Things for the picture and saves it in your Generated folder. Draw Things uses memory efficiently on Apple silicon. Note that Draw Things keeps its own settings and models in your Mac's Library folder, outside your Satchel folder.
- **Ollama image model (experimental).** For Macs with plenty of memory, if your Ollama build offers image models.

## Build from source

You need a Mac with the Xcode Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/art-ship-it/satche.git
cd satchel
scripts/build_app.sh            # makes build/Satchel.app
open build/Satchel.app
```

`scripts/build_app.sh --package` also produces the zip, checksum and disk image used by releases. You can also open the folder in Xcode (File > Open) because it is a Swift package.

The code is a single SwiftUI app in `Sources/Satchel`, split into files by area: chat (`AppModel`, `ChatScreen`), memory, files, voice (`KokoroServer`), setup (`Setup`, `SetupView`) and so on.

## Releasing (for the maintainer)

1. Push your code to GitHub.
2. Create a tag: `git tag v1.0.0 && git push origin v1.0.0`
3. The **Release** workflow builds the app on GitHub's Macs and attaches `Satchel-arm64.zip`, its checksum and the `.dmg` to a new release.

## Troubleshooting

See [docs/troubleshooting.md](docs/troubleshooting.md). The common ones:

- **"Satchel cannot be opened"**: see [First launch](#first-launch).
- **Setup says the drive is read-only or full**: use another drive or a folder on the Mac.
- **The model is slow**: pick a smaller model in Settings, close other heavy apps, or keep the folder on an SSD.
- **The engine does not start**: open Settings and press Test / start engine, and check [troubleshooting](docs/troubleshooting.md).

## Contributing

Bug reports and ideas are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md) and [SECURITY.md](SECURITY.md).

## Credits

Satchel is built on [Ollama](https://ollama.com) for running models and, optionally, [Kokoro](https://github.com/hexgrad/kokoro) for natural speech and [Draw Things](https://drawthings.ai) for pictures. Models are subject to their own licences.

## Licence

[MIT](LICENSE)
