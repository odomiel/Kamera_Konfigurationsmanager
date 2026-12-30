<p align="center">
  <img src="assets/Kamerakonfigurationsmanager.png" alt="Kamera_Konfigurationsmanager icon" width="128">
</p>

# Camera Configuration Manager

[![License: GPL-3.0-or-later](https://img.shields.io/badge/License-GPL--3.0--or--later-blue.svg)](LICENSE)
[![Python](https://img.shields.io/badge/Python-3.14-3776AB.svg)](https://www.python.org)
[![Platform](https://img.shields.io/badge/Platform-Linux%20%7C%20Windows-lightgrey.svg)](#download)

Cross-platform desktop tool for discovering and configuring network cameras —
loosely modelled on the AXIS Device Manager, but **without live monitoring**.
Windows portable (`.exe`) and Linux (AppImage), built on Python 3.14 + Tkinter
(Tk 9 compiled from source in the Linux AppImage; the Windows `.exe` uses the
Tk 9 bundled with the python.org installer).

🇩🇪 [Deutsche Version dieser README](README.de.md)

## Features

- **Device discovery** in the LAN (mDNS / WS-Discovery / vendor UDP protocols);
  assign cameras to one or more groups via **right-click** (additive), remove them
  from the current group or entirely. A dedicated **"Group(s)"** column shows
  membership. Cameras that are not found (different subnet, etc.) can be added
  **manually** by IP address and manufacturer via the arrow on the *Search* button.
- **Groups without a database** (JSON): non-deletable "All cameras" group plus
  user-defined groups (create / edit / delete).
- **Online status** as its own column, manual check button + configurable
  per-group online check.
- **Camera actions** as buttons in the front view: IP address, users, ONVIF users,
  firmware (multiple cameras at once, with online update lookup), configuration
  (Axis `.cfg` import/export v1+v2), config backup (full-device image: Axis via
  Device Configuration API `.json`, Hikvision/Dahua/Hanwha as `.bin`), time zone
  (Axis Time API, IANA).
- **Password vault**: master password → PBKDF2 → AES-256-GCM (a single file,
  portable, no OS keyring, no database). Iteration count is stored and verified
  on open; config folder/files are owner-only on Linux (`0700`/`0600`).
- **Backup reminder**: if no configuration backup (`.kkmbackup`) has been created
  for more than 30 days, startup shows a one-time notice (can be disabled in
  Settings → Import and Backup).
- **No plaintext passwords over HTTP**: Digest auth over HTTP, Basic only over
  HTTPS (can be relaxed for legacy devices in settings).
- **Certificate pinning (trust on first use)**: each camera's HTTPS certificate is
  stored on first contact; on change no credentials are sent — the user is asked
  instead; no HTTP fallback once a certificate is known (enabled by default,
  can be disabled).
- **Plugin system** per manufacturer, individually enable/disable:

| Plugin | Protocol | Capabilities | Status |
|---|---|---|---|
| **Axis** | VAPIX / mDNS | full feature set | enabled by default |
| **ONVIF** (generic) | WS-Discovery / ONVIF Device Mgmt | discovery, info, IP, ONVIF users, factory reset | disabled by default |
| **Hikvision** | ISAPI / SADP | discovery, info, IP, users, ONVIF users, firmware, factory reset | experimental, verified on hardware |
| **Dahua** (incl. Dahua OEMs: Honeywell Performance, Amcrest) | HTTP API / DHIP | same as Hikvision | experimental |
| **Hanwha / Wisenet** | SUNAPI / ONVIF discovery | discovery, info, IP, users, ONVIF users, firmware, factory reset | experimental, verified on hardware |
| **Senstar / Aimetis Thin Client** (video *decoder*) | token REST API | discovery, IP, users, firmware, factory reset, video-source import/export | experimental, verified on hardware |
| **Scutum / Inform Netcon** (I/O module, SSH only, no web UI) | display only | discovery, online status, model, MAC | experimental, verified on hardware |

## Download

Prebuilt releases (Linux AppImage + Windows portable `.exe`) are available on the
[GitHub releases page](https://github.com/odomiel/Kamera_Konfigurationsmanager/releases).
The app checks for updates on startup (can be disabled in Settings → About).

## Run from source

```bash
pip install -r requirements.txt   # zeroconf, cryptography, sv-ttk, pyzipper
python3 main.py
```

## Documentation

- [User manual (PDF)](User_Manual.pdf) · [Benutzerhandbuch (PDF)](Benutzerhandbuch.pdf)
- [User manual (Markdown, English)](BENUTZERHANDBUCH_EN.md) · [Benutzerhandbuch (Markdown, Deutsch)](BENUTZERHANDBUCH.md)
- [In-app help (English)](HILFE_EN.md) · [Hilfe (Deutsch)](HILFE.md)
- [Changelog](CHANGELOG.md) (German) · [Dependencies](ABHAENGIGKEITEN.md) · [Third-party licenses](THIRD_PARTY_LICENSES.md)
- [German README](README.de.md) with the full architecture deep-dive

## Project structure

```
kkm/
  core/      vendor-neutral: camera dict, plugin API, group store, vault, settings, backup
  plugins/   one package per manufacturer: axis/, onvif/, hikvision/, dahua/, hanwha/,
             senstar/, scutum/
  gui/       main window + action dialogs; talks only to core + plugins
main.py      entry point (GUI)
```

All vendor-specific code lives behind the `VendorPlugin` interface
(`kkm/core/plugins.py`): adding a manufacturer means adding one new package under
`kkm/plugins/` — `core` and `gui` stay untouched. See `CLAUDE.md` (local) for the
detailed architecture and security model.

## Building

**Linux (AppImage)** — compiles Tcl/Tk 9 + Python 3.14 + OpenSSL from source and
vendors the runtime wheels:

```bash
./build_appimage.sh            # -> dist/Kamerakonfigurationsmanager-<version>-x86_64.AppImage
./build_appimage.sh --bump     # bump version first, then build
```

**Windows (portable .exe)** — must run on Windows with Python 3.14 (PyInstaller
does not cross-compile); see [BUILD_WINDOWS.md](BUILD_WINDOWS.md):

```powershell
powershell -ExecutionPolicy Bypass -File build_windows.ps1
```

**Release** — after `bump_version.py` + CHANGELOG entry, build + smoke-test +
publish in one step:

```bash
./release.sh                   # build (if needed) + test + create release
./release.sh --no-build        # reuse the existing AppImage for the version
./release.sh --dry-run         # show what would happen, upload nothing
```

**Version** scheme `JJ.MM.TT[bN]`, single source of truth in `kkm/version.py`:

```bash
python3 bump_version.py --print    # show current version
python3 bump_version.py            # set next version
```

## Tests

Lean `unittest` suite (stdlib only, no extra dependency):

```bash
python3 -m unittest discover -s tests        # all tests
python3 -m unittest tests.test_dedup       # a single file
```

Covers the version scheme, i18n catalog completeness (AST-extracts every `t()`
msgid), settings, vault, backup, the plugin registry, de-duplication logic, the
network-free plugin parsers, firmware model resolution + path hardening, and the
security invariants (cert-pinning downgrade refusal, ONVIF scheme, CSV masking,
vault seed).

## License

This project was created largely with AI assistance (Claude Code).

GPL-3.0-or-later — see [LICENSE](LICENSE). The project contains the VAPIX client
from the likewise GPL-3.0-licensed Axis camera discovery tool, so the entire source
tree is under the GNU General Public License v3 (or later).
