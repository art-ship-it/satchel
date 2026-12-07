# Changelog

## 1.3.0

### Added
- Built-in picture maker (experimental): Bonsai draws on your Mac with no other app. One-time resumable download of about 3.9 GB, 768 pixel pictures on 8 GB Macs and 1024 pixel pictures on 16 GB and more
- `/summarize` a link or a topic for a short, sourced summary, even when web search is off
- Connections (Settings > Connections, both off until you switch them on): GitHub, to read repositories, files, issues and pull requests, and with your token and your approval each time to create issues and comments; and Google Docs, Sheets and Slides: read files shared by link with no setup, or add a small script to your own Google account (Satchel makes it, no developer account needed) to find, read, create and edit your files live, with your approval for every change. They are built in, with no downloaded plugin code
- A disk image with a proper window: background, arrow and icon layout
- `THIRD_PARTY_NOTICES.md` and the licence texts of bundled software inside the app

### Fixed
- The Updates section was missing from Settings in 1.2.0, and the update settings and What's new were not saved. They work now
- Links and buttons use Satchel's colour instead of the system blue
- The sidebar buttons and settings categories can be clicked anywhere in their box, not only on the icon or text

## 1.2.0

- Safer saving: if the drive is unplugged while you chat, changes that could not be saved are kept and saved automatically when the same drive comes back
- If a different drive with the same name is connected, Satchel stops and asks before writing anything to it
- The engine is stopped straight away when the drive is removed
- Settings, chats and memory are saved all-or-nothing, and chats and memory keep a ".previous" copy of the last version
- The action log no longer grows without limit
- Automated tests for saving, backups and log rotation
- Satchel Light and Satchel Dark themes, plus a switch to match your Mac's light and dark appearance
- Replies now appear as they are written instead of all at once
- The chat scrolls to the newest message
- Long chats are trimmed by size, not just by message count, so the model's instructions and memory are never pushed out. When older messages are left out, the reply says so
- Memory: a large collection now sends only what is important or relevant to your message, within a size limit, and saving a memory that looks related to an existing one tells you
- Approval windows now explain in plain words what a command or script could do (deleting, overwriting, installing, connecting to the internet). Risky ones default to Deny and cannot be allowed for the whole chat
- Reading or writing password, key, history and startup files always asks first
- After Satchel reads an email, file, web page or attachment, actions that run commands, scripts, shortcuts or keystrokes are switched off for the rest of that message, so text inside the content cannot steer them
- Passwords, tokens and keys are hidden in the action log
- Labels for VoiceOver on buttons that only show an icon
- More automated tests (actions, context limits, memory)
- Updates: "Check for updates" in Settings, an optional check when Satchel opens (off by default), and one-click update that checks the download, keeps a copy of the old app in your Satchel folder and restarts
- "What's new" appears once after Satchel has been updated
- Settings > Action history: browse, search and copy what Satchel did
- When a new memory looks like an existing one, you choose whether to replace the old one or keep both
- Fixed dictation repeating text as you spoke (each sentence was added again and again)
- Downloads of models resume and retry when the connection drops
- The model is warmed up in the background so the first reply is quicker
- Large and binary files are handled safely instead of being read as text
- Dictation and Quick Ask follow the language and region of your Mac

## 1.1.0

- Danger zone in Settings: one button deletes the app and everything Satchel has stored, after a typed confirmation
- "Back to Satchel" on the setup welcome page, and Run setup again now starts from the beginning
- Reads Excel (.xlsx) and PowerPoint (.pptx) files
- Colour-highlighted code in code blocks
- Quick Ask is now separate from your chats, with Copy, Open in chat and Clear
- Voice pitch control for the natural voice
- Optional Shortcuts action: list and run your Apple Shortcuts, always with approval
- Settings reorganised into sections with a list on the left
- Orange satchel icon replaces the old letter badge

## 1.0.0

First public release.

- Chat with local models through Ollama, with Talk and Code modes
- Structured memory with categories, search and suggestions
- Attach or drag in PDFs, Word files, text, code and images
- Dictation and optional natural offline voice (Kokoro)
- Optional web search (off by default)
- Optional actions: calendar, mail drafts, files, commands, with approval prompts (off by default)
- Optional picture generation through Draw Things (off by default)
- First-run setup: choose a folder on the Mac or a USB drive, install the engine and a model
- Safe Eject for drives
- One-line installer and GitHub release builds
