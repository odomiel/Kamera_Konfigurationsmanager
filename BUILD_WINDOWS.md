# Windows-Build (portable .exe)

Der Kamera_Konfigurationsmanager wird unter Windows als **portable One-File-.exe**
gebaut (keine Installation noetig). PyInstaller cross-kompiliert nicht — der Build
muss **auf Windows** laufen.

## Voraussetzungen

- Windows 10/11 (x64)
- **Python 3.14** (von python.org; bringt Tkinter/Tcl-Tk mit)
- Paketabhaengigkeiten:

```powershell
py -3.14 -m pip install --upgrade pip pyinstaller
py -3.14 -m pip install --upgrade --upgrade-strategy eager -r requirements.txt
```

**Warum Python 3.14?** Es haelt die Python-Version zur Linux-AppImage konsistent
und ist die aktuelle Reihe. **Hinweis zur Tk-Version:** Der python.org-**Windows**-
Installer von 3.14 buendelt inzwischen **Tcl/Tk 9.0**. Da PyInstaller die Tk-Version
des bauenden Interpreters uebernimmt, hat die `.exe` damit ebenfalls **Tk 9** — wie
die Linux-AppImage, die Tcl/Tk 9 selbst aus dem Quelltext baut. Die Tcl/Tk-9-
Bibliotheken liegen dort als zipfs-ZIPs vor; die `.spec` entpackt sie fuer
PyInstaller (siehe Kommentar in `build_windows.ps1`). Der Dunkelmodus (`sv-ttk`)
laeuft auf Tk 9 unveraendert.
`--upgrade pyinstaller` haelt PyInstaller aktuell.

**Wichtig: Python selbst (inkl. OpenSSL, libffi, Tcl/Tk) wird NICHT vom Build
nachgezogen.** Die pip-Wheels (zeroconf, cryptography, sv-ttk, …) aktualisiert das
Skript eager; Python, OpenSSL, libffi und Tcl/Tk stecken dagegen im installierten
python.org-Python und aendern sich nur, wenn du dort eine neuere **3.14.x** von
python.org installierst. Der Linux-Pin dafuer ist `PY_VER` in `build_appimage.sh`.
`build_windows.ps1` vergleicht die installierte Version mit diesem Pin und **warnt**
bei Abweichung (baut aber weiter). Fuer gleichen C-Bibliotheks-Stand wie die AppImage
also python.org-Python auf die gepinnte Version bringen und neu bauen.

`tkinter` ist im offiziellen Windows-Python bereits enthalten. `cryptography`
liefert ein fertiges Wheel inkl. Krypto-Backend (fuer den Passwort-Tresor).
`requirements.txt` bringt ausserdem **`sv-ttk`** mit — ohne dieses Wheel fehlt in
der `.exe` das Sun-Valley-Theme und der **Dunkelmodus funktioniert nicht**
(die App bleibt beim hellen Windows-Standard-Theme).

## Bauen

```powershell
powershell -ExecutionPolicy Bypass -File build_windows.ps1
powershell -ExecutionPolicy Bypass -File build_windows.ps1 -Bump   # Version nach bestandenen Tests erhoehen

# oder direkt, ohne das Skript:
py -3.14 -m PyInstaller --noconfirm Kamerakonfigurationsmanager.spec
```

Das Skript aktualisiert zuerst alle Pakete (Internetverbindung noetig) und fuehrt dann
die Tests aus. Schlaegt ein Schritt fehl, bricht es ab, ohne eine `.exe` zu bauen. Der
direkte PyInstaller-Aufruf macht beides nicht.

Ergebnis: `dist\Kamerakonfigurationsmanager_<Version>.exe` (z. B.
`Kamerakonfigurationsmanager_26.07.11b6.exe`) — eine eigenstaendige, portable Datei,
die ohne Installation gestartet werden kann. Die Version im Dateinamen kommt wie beim
AppImage aus `kkm/version.py`; die Spec liest sie selbst, ein direkter
PyInstaller-Aufruf benennt die Datei also genauso.

## Hinweise

- Funktionsgleich zur Linux-AppImage-Variante: es wird dasselbe `kkm`-Paket
  gebuendelt (`main.py` als Einstieg).
- Die App legt ihre Einstellungen unter `%APPDATA%\kamera_konfigurationsmanager`
  ab (Gruppen, Einstellungen, verschluesselter Passwort-Tresor).
- Ein optionales Icon kann unter `assets\Kamerakonfigurationsmanager.ico`
  hinterlegt werden; fehlt es, baut PyInstaller ohne eigenes Icon.
