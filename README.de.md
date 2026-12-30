<p align="center">
  <img src="assets/Kamerakonfigurationsmanager.png" alt="Kamera_Konfigurationsmanager-Icon" width="128">
</p>

# Kamera_Konfigurationsmanager

Plattformübergreifendes Desktop-Tool zum Verwalten und Konfigurieren von
Netzwerkkameras — Aufbau inspiriert vom AXIS Device Manager, aber **ohne
Live-Überwachung**.
Windows portabel (`.exe`) und Linux (AppImage), gleicher Stack wie das
Axis_Kamera_Discovery-Tool (Python 3.14 + Tkinter; Tk 9 im Linux-AppImage
selbst kompiliert, die Windows-`.exe` nutzt das Tk 9 des python.org-Installers).

🇬🇧 [English version of this README](README.md)

## Funktionen

- **Gerätesuche** im LAN (mDNS / WS-Discovery / herstellerspezifische UDP-Protokolle);
  Kameras per **Rechtsklick** einer oder mehreren Gruppen zuweisen (additiv), aus
  der aktuellen Gruppe entfernen oder **vollständig entfernen**. Eigene Spalte
  **„Gruppe(n)"** zeigt die Zugehörigkeit. Nicht gefundene Kameras (anderes Subnetz
  o. Ä.) lassen sich über den Pfeil am *Suchen*-Button **manuell** per IP-Adresse
  und Hersteller hinzufügen.
- **Gruppen ohne Datenbank** (JSON): nicht löschbare Gruppe „Alle Kameras“,
  darunter eigene Gruppen (anlegen/bearbeiten/löschen).
- **Online-Status** als eigene Spalte, manueller Prüf-Button + konfigurierbare
  Online-Prüfung je Gruppe.
- **Kamera-Aktionen** als eigene Buttons in der Vorderansicht:
  IP-Adresse, Benutzer, ONVIF-Benutzer, Firmware (mehrere Typen gleichzeitig,
  mit Online-Update-Suche), Konfiguration (Axis `.cfg` Im-/Export v1+v2),
  Konfig-Backup (Komplett-Sicherung: Axis via Device-Configuration-API `.json`,
  Hikvision/Dahua/Hanwha als `.bin`), Zeitzone (Axis Time API, IANA).
- **Passwort-Tresor**: Master-Passwort → PBKDF2 → AES-256-GCM (eine Datei,
  portabel, kein OS-Keyring, keine DB). Iterationszahl wird mit gespeichert und beim
  Öffnen geprüft; Konfig-Ordner/-Dateien unter Linux nur für den Besitzer lesbar
  (`0700`/`0600`).
- **Sicherungs-Erinnerung**: Wurde länger als 30 Tage keine Konfigurationssicherung
  (`.kkmbackup`) erstellt, weist der Programmstart einmal darauf hin (abschaltbar
  unter Einstellungen → Import und Sicherung).
- **Kein Klartext-Passwort über HTTP**: über HTTP nur Digest-Anmeldung, Basic nur
  über HTTPS (für Altgeräte in den Einstellungen abschaltbar).
- **Zertifikats-Merken (Trust-on-First-Use)**: HTTPS-Zertifikat je Kamera beim
  ersten Kontakt speichern; bei Änderung keine Zugangsdaten senden, sondern
  nachfragen; kein HTTP-Rückfall bei bekanntem Zertifikat (ab Werk an, abschaltbar).
- **Plugin-System** je Hersteller, an-/abschaltbar:

| Plugin | Protokoll | Umfang | Status |
|---|---|---|---|
| **Axis** | VAPIX / mDNS | voller Funktionsumfang | ab Werk an |
| **ONVIF** (generisch) | WS-Discovery / ONVIF Device Mgmt | Suche, Info, IP, ONVIF-Benutzer, Werksreset | ab Werk aus |
| **Hikvision** | ISAPI / SADP | Suche, Info, IP, Benutzer, ONVIF-Benutzer, Firmware-Upload, Werksreset | experimentell, an echter Hardware getestet (Firmware-Flash noch offen) |
| **Dahua** (inkl. Dahua-OEMs: Honeywell Performance Series, Amcrest) | HTTP-API / DHIP | wie Hikvision | experimentell, noch nicht an Hardware verifiziert |
| **Hanwha / Wisenet** | SUNAPI / ONVIF-Discovery | Suche, Info, IP, Benutzer, ONVIF-Benutzer, Firmware, Werksreset | experimentell, an Wisenet-Kamera verifiziert (Firmware/Reset noch offen) |
| **Senstar / Aimetis Thin Client** (Video-*Decoder*) | Token-REST-API | Suche, IP, Benutzer, Firmware, Werksreset, Videoquellen-Im-/Export | experimentell, an A10D verifiziert |
| **Scutum / Inform Netcon** (I/O-Modul, nur SSH, keine Web-UI) | nur Anzeige | Suche, Online-Status, Modell, MAC | experimentell, an Netcon 2/3/4 verifiziert |

## Download

Fertige Builds (Linux-AppImage + Windows-portable `.exe`) gibt es auf der
[GitHub-Releases-Seite](https://github.com/odomiel/Kamera_Konfigurationsmanager/releases).
Beim Start prüft das Programm auf Updates (abschaltbar unter Einstellungen → Über).

## Aus dem Quellcode starten

```bash
pip install -r requirements.txt   # zeroconf, cryptography, sv-ttk, pyzipper
python3 main.py
```

## Doku

- [Benutzerhandbuch (PDF)](Benutzerhandbuch.pdf) · [User Manual (PDF)](User_Manual.pdf)
- [Benutzerhandbuch (Markdown, Deutsch)](BENUTZERHANDBUCH.md) · [User Manual (Markdown, English)](BENUTZERHANDBUCH_EN.md)
- [Hilfe (Deutsch)](HILFE.md) · [In-app help (English)](HILFE_EN.md)
- [Änderungsverlauf](CHANGELOG.md) · [Abhängigkeiten](ABHAENGIGKEITEN.md) · [Drittanbieter-Lizenzen](THIRD_PARTY_LICENSES.md)
- [Englische README](README.md)

## Architektur

```
kkm/
  core/                 herstellerneutral
    plugins.py          VendorPlugin-Interface + Registry, Credentials, Capability
    camera.py           Form des Kamera-Dicts (FIELD_NAMES) + Helfer darauf
    groups.py           GroupStore (JSON), "Alle Kameras", Online-Prüfung je Gruppe
    vault.py            Passwort-Tresor (PBKDF2 + AES-256-GCM)
    settings.py         Einstellungen (JSON)
    backup.py           verschlüsseltes .kkmbackup
    certpin.py          TOFU-Zertifikats-Pinning je Kamera
    updates.py          Update-Prüfung gegen GitHub-Releases
    i18n.py             t()-Übersetzung (de/en)
  plugins/
    axis/
      vapix.py          VAPIX/ONVIF-Client (kopiert aus Discovery, stdlib-only)
      discovery.py      mDNS-Discovery (zeroconf, alle Interfaces)
      firmware_repo.py  Firmware-Verzeichnis (Update-Suche + Download)
      plugin.py         AxisPlugin: adaptiert vapix/discovery an VendorPlugin
    onvif/
      soap.py           ONVIF Device Management (WS-Security, stdlib-only)
      discovery.py      WS-Discovery (UDP-Multicast, pro Interface)
      plugin.py         OnvifPlugin: generisch, kann weniger als ein Hersteller-Plugin
    hikvision/
      isapi.py          ISAPI-Client (HTTP-Digest, XML, stdlib-only)
      discovery.py      SADP-Discovery (UDP-Multicast 37020)
      plugin.py         HikvisionPlugin: experimentell, ONVIF-Benutzer via onvif/soap
    hanwha/
      sunapi.py         SUNAPI-Client (HTTP-Digest, KEY=VALUE, stdlib-only)
      discovery.py      ONVIF-WS-Discovery, auf Hanwha gefiltert
      plugin.py         HanwhaPlugin: experimentell, ONVIF-Benutzer via onvif/soap
    dahua/
      httpapi.py        Dahua HTTP API (HTTP-Digest, KEY=VALUE, stdlib-only)
      discovery.py      DHIP-Discovery (UDP 37810)
      plugin.py         DahuaPlugin: experimentell, ONVIF-Benutzer via onvif/soap
    senstar/
      session.py        Thin-Client-Kennung (404-Fingerprint, stdlib-only, unauth)
      discovery.py      Subnetz-Scan (TCP-Vortest 443 + Fingerprint)
      plugin.py         SenstarPlugin: Anzeige + IP/Benutzer/Firmware/Werksreset (Token-REST)
    scutum/
      session.py        Netcon-Kennung (Reverse-DNS netcon… / Hersteller-OUI, stdlib-only)
      discovery.py      Subnetz-Scan (TCP-Vortest 22 + Reverse-DNS-Marker)
      plugin.py         ScutumPlugin: nur Anzeige (I/O-Modul, kein Web/Config)
  gui/
    app.py              Hauptfenster: Gruppen-Baum + Tabelle + Aktions-Toolbar
main.py                 Startpunkt (GUI)
```

Der gesamte herstellerspezifische Code liegt hinter `VendorPlugin`. Ein neuer
Hersteller = ein neues Plugin-Paket unter `kkm/plugins/`; `core` und `gui` bleiben
unverändert. Details zu Architektur und Sicherheitsmodell stehen in `CLAUDE.md` (lokal).

## Bauen

**Linux (AppImage)** — baut Tcl/Tk 9 + Python 3.14 + OpenSSL aus dem Quelltext
und vendort die Laufzeit-Wheels (kein pip im Ergebnis nötig):

```bash
./build_appimage.sh            # -> dist/Kamerakonfigurationsmanager-<version>-x86_64.AppImage
./build_appimage.sh --bump     # Version vorher hochzählen, dann bauen
```

**Release** — nach `bump_version.py` + CHANGELOG-Eintrag den kompletten Vorgang
(AppImage bauen falls nötig, Tests + Smoke-Test, Forgejo-Release mit Notes aus
CHANGELOG.md und Assets) in einem Schritt:

```bash
./release.sh                   # bauen (falls nötig) + testen + Release anlegen
./release.sh --no-build        # vorhandenes AppImage der Version verwenden
./release.sh --dry-run         # nur anzeigen, nichts hochladen
```

**Windows (portable .exe)** — muss auf Windows mit **Python 3.14** laufen
(PyInstaller cross-kompiliert nicht). Die `.exe` nutzt das **Tcl/Tk 9** des
python.org-Windows-Installers (die AppImage kompiliert Tk 9 dagegen selbst);
Details in `BUILD_WINDOWS.md`. Die `.exe` legt ihre Konfiguration (Gruppen,
Einstellungen, Passwort-Tresor) **neben sich selbst** im Ordner
`kamera_konfigurationsmanager` ab (mitnehmbar); die Linux-AppImage nutzt weiterhin
`~/.config`:

```powershell
powershell -ExecutionPolicy Bypass -File build_windows.ps1
# oder: py -3.14 -m PyInstaller --noconfirm Kamerakonfigurationsmanager.spec
```

**Version** (Schema `JJ.MM.TT[bN]`, in `kkm/version.py`):

```bash
python3 bump_version.py --print    # aktuelle Version
python3 bump_version.py            # nächste Version setzen
```

## Tests

Schlanke Testsuite auf Basis der Standardbibliothek (`unittest`, keine zusätzliche
Abhängigkeit). Aus dem Projektverzeichnis:

```bash
python3 -m unittest discover -s tests        # alle Tests (95)
python3 -m unittest tests.test_dedup         # einzelne Datei
```

Abgedeckt sind das **Versionsschema** (`test_version`), die Vollständigkeit des
**Übersetzungskatalogs** (`test_i18n` — liest per AST jeden `t("…")`-Aufruf und prüft,
dass er im englischen Katalog steht), **Einstellungen** (`test_settings`), **Tresor**
(`test_vault`), **Backup** (`test_backup`), die **Plugin-Registry** (`test_plugins`),
die **Entdopplung** wiedergefundener Geräte (`test_dedup` — `camera_key`,
`GroupStore`-Rekey/Merge sowie der IP-/Hersteller-Abgleich MAC-loser Treffer), die
**Parser** (`test_parser`), die **Firmware-Repositorium**-Logik inkl. Pfad-Härtung
(`test_firmware_repo`) und die **Sicherheitsinvarianten** (`test_security` —
Zertifikats-Pinning gegen Downgrade, ONVIF-Schema, CSV-Formel-Masking, Vault-Seed).
Fehlt die Tkinter-Anbindung im System-Python, lassen sich die Tests mit dem im
AppImage gebündelten Interpreter ausführen (siehe `CLAUDE.md`).

## Lizenz

Dieses Projekt wurde zu großen Teilen mit Hilfe von KI (Claude Code) erstellt.

GPL-3.0-or-later. Siehe `LICENSE`. Dieses Projekt enthält den VAPIX-Client aus
dem ebenfalls GPL-3.0 lizenzierten Axis_Kamera_Discovery-Tool; der gesamte
Quelltext steht daher unter der GNU General Public License v3 (oder neuer).
