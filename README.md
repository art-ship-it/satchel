<div align="center">

<img src="Resources/AppIcon.png" width="120" alt="Satchel icon">

# Satchel

### Your own private AI assistant for the Mac.
Runs on your computer or on a USB drive you carry with you.<br>
No account. No subscription. Your chats never leave your Mac.

[![Build](https://github.com/art-ship-it/satchel/actions/workflows/build.yml/badge.svg)](https://github.com/art-ship-it/satchel/actions/workflows/build.yml)
[![Latest release](https://img.shields.io/github/v/release/art-ship-it/satchel?color=e8691e)](https://github.com/art-ship-it/satchel/releases/latest)
[![Licence: MIT](https://img.shields.io/badge/licence-MIT-e8691e)](LICENSE)

**[Website](https://art-ship-it.github.io/satchel/)** · **[⬇ Download](#get-satchel)** · [Features](#features) · [Setup](#first-time-setup) · [Privacy](#privacy) · [Help](#troubleshooting)

<img src="docs/screenshots/chat.png" width="860" alt="Satchel chat window">

</div>

<table align="center">
  <tr>
    <td align="center"><img src="docs/screenshots/setup.png" width="420" alt="First-run setup"><br><sub>Guided setup</sub></td>
    <td align="center"><img src="docs/screenshots/memory.png" width="420" alt="Memory"><br><sub>Memory you control</sub></td>
  </tr>
  <tr>
    <td align="center" colspan="2"><img src="docs/screenshots/settings.png" width="860" alt="Settings"><br><sub>Settings</sub></td>
  </tr>
</table>

---

## What is Satchel?

Satchel is a Mac app that lets you chat with an AI that runs **entirely on your own computer**. It uses free, open language models through [Ollama](https://ollama.com), and keeps everything it knows (chats, memory, documents, models) in a single folder that **you** choose: on your Mac, or on a USB drive.

Plug the drive into another Apple silicon Mac and carry on where you left off.

It is made for ordinary Macs. It runs well on an **8 GB MacBook Air** with a small model, and uses bigger models if you have more memory.

## Get Satchel

You need a Mac with **Apple silicon** (M1 or newer) and **macOS 14 (Sonoma) or newer**. Pick one of the two ways below.

### Option 1: one line in Terminal (easiest)

1. Press **Cmd + Space**, type **Terminal**, press **Enter**.
2. Paste this line and press **Enter**:

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/art-ship-it/satchel/main/install.sh)"
```

Satchel is downloaded, checked, placed in your **Applications** folder inside your home folder (`~/Applications`) and opened. It does **not** ask for an administrator password, and it avoids the macOS "unverified developer" warning.

Want it on a USB drive instead? Add the drive after the line, like this:

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/art-ship-it/satchel/main/install.sh)" -- --to "/Volumes/YourDrive"
```

### Option 2: download it yourself

1. Open the **[latest release](https://github.com/art-ship-it/satchel/releases/latest)**.
2. Under **Assets**, download **`Satchel-arm64.zip`**.
3. Double-click the zip, then drag **Satchel.app** wherever you like: Applications, a folder, or a USB drive.
4. Open it. If macOS blocks it, run the one command in [the first-launch warning](#macos-says-it-cannot-be-opened).

> **Which file do I need?** Only `Satchel-arm64.zip` (or the `.dmg` if you like drag-to-Applications disk images). Ignore the others: the `.sha256` file is a safety check used by the installer, and "Source code" is for developers.

## First-time setup

The first time you open Satchel, a short setup guides you. It needs the internet **once**, to download the engine and a model.

| Step | What happens |
|---|---|
| **1. Welcome** | A quick hello. |
| **2. Where to keep your data** | Choose a folder on this Mac, or a USB or external drive. Satchel creates a **Satchel Data** folder there. If the app itself is already on a drive, that drive is used automatically. |
| **3. Engine** | Satchel downloads the Ollama engine into your folder and checks it is genuine. |
| **4. Model** | Pick a chat model. Satchel recommends one that fits your Mac's memory (a 4-billion-parameter model for 8 GB, larger ones for 16 GB and up). |
| **5. Make it yours** | Tell it your name, anything it should always remember, and optionally install a natural-sounding offline voice. |
| **6. Done** | Press Start and say hello. |

Everything setup downloads goes into your **Satchel Data** folder.

### Mac or USB drive?

| | Folder on the Mac | Folder on a USB / external drive |
|---|---|---|
| Speed | Fastest | Depends on the drive. An SSD is best. |
| Portable | No | Yes. Plug into another Apple silicon Mac. |
| Storage used | Your Mac's disk | The drive. Models are several GB. |
| Where your data lives | On the Mac | On the drive only |

For a drive, use **APFS** or **Mac OS Extended**. exFAT and FAT drives can lose file permissions and are slower. The drive must not be read-only. When your folder is on a drive, use **Safe Eject** in the sidebar so everything is saved before you unplug it.

## Features

| | |
|---|---|
| 💬 **Chat** | Saved conversations, rename and search. **Talk** mode for everyday questions and **Code** mode with a code panel and colour-highlighted code. |
| 🧠 **Memory** | Things you want Satchel to always remember, with categories, search, editing and suggestions. You are in control of what it keeps. |
| 📎 **Documents and pictures** | Attach or drag in PDFs, Word, **Excel** and **PowerPoint** files, text, code and images. Pictures are read by a vision model. |
| 🎙 **Voice** | Dictate with the microphone. Replies can be read aloud with the standard Mac voice or an optional natural offline voice (Kokoro) with speed and pitch controls. |
| ⚡ **Quick Ask** | Press **Control + Option + Space** anywhere for a small question bar. It is separate from your chats and is not saved. |
| 🔎 **Web search** *(optional)* | **Off by default.** If you switch it on, Satchel searches DuckDuckGo and Wikipedia with no account. Only your search words leave the Mac. |
| 🛠 **Actions** *(optional)* | **Off by default.** Lets Satchel add calendar events, draft emails, work with files in your folder, run commands and run your own Shortcuts, and it **always shows what it will do and asks first**. |
| 🎨 **Pictures from text** *(optional)* | **Off by default.** Connects to the free [Draw Things](https://drawthings.ai) app. See [Image generation](#image-generation). |
| 🗂 **Your own folder** | One **Satchel Data** folder holds everything. Back it up by copying it. |
| ⏏ **Safe Eject** | One button saves everything and ejects your drive. |
| 🟠 **A warm look** | An orange theme with light and dark appearance and colour presets. |

## Privacy

- Chats, memory, documents and models are stored **only** in the Satchel Data folder you chose.
- Satchel has **no account, no tracking and no cloud AI**. The model runs on your Mac.
- The internet is used only to: download the engine and models during setup (from GitHub and the Ollama model library), install the optional voice, and run web search **if you switch it on**.
- The engine Satchel starts can be reached from **this Mac only**.
- macOS keeps some records of its own, such as recent items, permission choices and system logs. Satchel cannot remove those, so no Mac app can honestly promise to leave *no* trace.

More detail: [docs/privacy.md](docs/privacy.md).

## Image generation

Ask for a picture with `/image a lighthouse at sunset` or by saying "draw a picture of…". It is **off by default** because image models are heavy: an 8 GB Mac cannot run them through Ollama.

Turn it on in **Settings → AI models → Picture maker**:

- **Draw Things app** (recommended): install the free Draw Things app, download a small image model inside it, open its settings and switch on the API server (port 7860). Satchel pauses its chat model to free memory, asks Draw Things for the picture and saves it in your **Generated** folder. Note that Draw Things keeps its own settings and models in your Mac's Library folder, outside your Satchel folder.
- **Ollama image model** (experimental): for Macs with plenty of memory, if your Ollama build offers image models.

## Troubleshooting

### macOS says it cannot be opened
Satchel is not notarised by Apple, so a browser download is marked "from the internet". There are three ways past it. Use whichever you like:

**A. Use Option 1 above.** The one-line install never gets the mark, so there is no warning.

**B. Remove the mark with one command.** Open Terminal, type this, then drag **Satchel.app** from Finder into the Terminal window so its path fills in, and press Enter:

```bash
xattr -dr com.apple.quarantine /path/to/Satchel.app
```

For example, if Satchel is in your Applications folder: `xattr -dr com.apple.quarantine /Applications/Satchel.app`. It prints nothing when it works, needs no password, and you only do it once per download. Then open Satchel normally.

**C. Use the settings screen.**
1. Try to open Satchel once, then click **Done** (not Move to Bin).
2. Open **System Settings → Privacy & Security**, scroll down and click **Open Anyway** next to Satchel.
3. Confirm. You only do this once.

### Other common problems
- **Setup cannot use my drive**: make sure it is unlocked, mounted and not read-only. Use APFS or Mac OS Extended, or try a folder on the Mac.
- **Downloads fail**: check your internet. School and work networks sometimes block GitHub. Try another network.
- **It is slow**: choose a smaller model in Settings, quit heavy apps, and keep the folder on an SSD.
- **Dictation does not work**: allow Microphone and Speech Recognition for Satchel in System Settings → Privacy & Security.

More help: [docs/troubleshooting.md](docs/troubleshooting.md). Still stuck? [Open an issue](https://github.com/art-ship-it/satchel/issues/new/choose).

## Questions

**Is it free?** Yes. Satchel is free and open source under the MIT licence. The models it downloads have their own licences.

**Does it need the internet?** Only for setup and for the optional features above. Day to day it works offline.

**Does it work on Intel Macs or Windows?** No. It needs Apple silicon and macOS 14 or newer.

**Can I move my data?** Yes. Quit Satchel and copy the **Satchel Data** folder. To use it from another Mac, put the folder on a drive and open Satchel from that drive.

**How do I remove it completely?** Open **Settings → Danger zone**, type `DELETE` and press **Delete Satchel and all its files**. That permanently removes your Satchel folder (chats, memory, models, engine, voice), the app itself, and its settings, caches and permission records on your Mac. Or do it by hand: quit Satchel and delete **Satchel.app** and your **Satchel Data** folder (on the Mac default it is `~/Library/Application Support/Satchel`).

## For developers

You need a Mac with the Xcode Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/art-ship-it/satchel.git
cd satchel
bash scripts/build_app.sh
open build/Satchel.app
```

`bash scripts/build_app.sh --package` also makes the zip, checksum and disk image used for releases. The project is also a Swift package, so you can open the folder in Xcode.

The source is a single SwiftUI app in `Sources/Satchel`, split by area: chat (`AppModel`, `ChatScreen`), memory, files, voice (`KokoroServer`), setup (`Setup`, `SetupView`) and more. See [docs/how-it-works.md](docs/how-it-works.md).

**Publishing a release:** push a tag such as `v1.0.0`. The **Release** workflow builds the app on GitHub's Macs and attaches `Satchel-arm64.zip`, its checksum and the `.dmg`.

Contributions are welcome: see [CONTRIBUTING.md](CONTRIBUTING.md). Security issues: [SECURITY.md](SECURITY.md).

## Credits

Built on [Ollama](https://ollama.com) for running models, with optional [Kokoro](https://github.com/hexgrad/kokoro) for natural speech and [Draw Things](https://drawthings.ai) for pictures.

## Licence

[MIT](LICENSE)
