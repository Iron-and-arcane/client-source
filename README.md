# Iron & Arcane — Client Source Code (`v0.1.21-beta`)

This repository contains the **Godot 4.7 GDScript client source code**, scenes, and export configuration for **Iron & Arcane**, a solo hobby 3-lane mobile card battler inspired by *Artifact* (built with Godot 4.7 and AI assistance).

It is published publicly so anyone considering sideloading the closed-beta APK can directly inspect every script, network request, file read/write, and Android permission.

## Why `assets/` is excluded
All artwork, audio, video, 3D models, and UI textures under `assets/` are omitted from this public repository so no copyrighted third-party assets are redistributed on GitHub. Only the game code (`scripts/`), scene layouts (`scenes/`), and Godot project configuration (`project.godot`, `export_presets.cfg`) are included here.

*(Note: A local development LAN IP in `BootLoader.gd` / `MainBoard.tscn` and the local release keystore path in `export_presets.cfg` were sanitized for public release.)*

## Security & Privacy Audit Guide

### 1. Android Permissions
Output of `aapt2 dump permissions` on `IronAndArcane_v0.1.21-beta.apk`:
```text
package: com.artifactmobile.roguelite3d
uses-permission: name='android.permission.INTERNET'
```
- **Internet only** — no storage, camera, microphone, location, contacts, or phone-state permissions.
- `debuggable=false`, `arm64-v8a`, `minSdk 24 / targetSdk 36`, signed with APK Signature Scheme v2 & v3.

### 2. APK Verification (`v0.1.21-beta`)
- **File:** `IronAndArcane_v0.1.21-beta.apk`
- **SHA-256:** `d0094f01c056bd28d53f4b57278d5b683d0ba058d3dc825c27f2be5bfb1a53ba`
- **VirusTotal:** https://www.virustotal.com/gui/file/d0094f01c056bd28d53f4b57278d5b683d0ba058d3dc825c27f2be5bfb1a53ba

### 3. Where to inspect all networking & storage
Everything the app touches on the device or network lives in these files:
- [`scripts/BootLoader.gd`](scripts/BootLoader.gd) — Startup beta invite verification (`/api/auth`), in-app `.pck` update check (`/version.json`) with SHA-256 verification before loading, and randomized local `user://device_id.txt`.
- [`scripts/BoardController.gd`](scripts/BoardController.gd) — Main game UI/3D controller, WebSocket PvP client (`/ws`), cloud save sync (`/api/save`), daily challenge (`/api/daily`), leaderboard (`/api/leaderboard`), optional feedback (`/api/feedback`), and gameplay telemetry (`/api/event`: match results, hero/deck picks, OS/model name — no PII).
- [`scripts/MatchEngine.gd`](scripts/MatchEngine.gd) — Pure 3-lane rules engine, combat, spells, items, passives, and AI.
- [`scripts/CardUnit3D.gd`](scripts/CardUnit3D.gd) — 3D card mesh & animations.
- [`scripts/RunManager.gd`](scripts/RunManager.gd) — Adventure run progression and shop state.
- [`scripts/MetaProgress.gd`](scripts/MetaProgress.gd) — Local `user://` progress persistence.
- [`scripts/GameL10n.gd`](scripts/GameL10n.gd) — English / Finnish localization dictionary.
