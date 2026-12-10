# Baut die portable Windows-.exe des Kamera_Konfigurationsmanagers.
# Muss AUF Windows mit Python 3.14 laufen (PyInstaller cross-kompiliert nicht).
#
# Python 3.14 haelt die Python-Version zur Linux-AppImage konsistent.
# ACHTUNG: Der python.org-WINDOWS-Installer von 3.14 buendelt inzwischen
# ebenfalls Tcl/Tk 9.0 (frueher noch 8.6.15 -> dieser Kommentar war veraltet).
# Die Tk-Version folgt weiterhin dem bauenden Interpreter, also hat die .exe
# jetzt Tk 9, so wie auch die AppImage. Der Dunkelmodus (sv_ttk) laeuft auf
# Tk 9 unveraendert.
#
# WICHTIG (Tk 9 + PyInstaller): Der Windows-Installer liefert die Tcl/Tk-9-
# Bibliotheksdateien nicht mehr als lose Dateien, sondern in zwei ZIPs
# (<PythonRoot>\tcl\libtcl9.x.zip / libtk9.x.zip), die Tcl zur Laufzeit ueber
# sein eingebautes zipfs moundet. PyInstaller 6.21 erkennt das nicht (prueft
# nur os.path.isdir() auf dem echten Dateisystem) und sammelt dadurch 0
# Tcl/Tk-Dateien ein -> die gebaute .exe stirbt sofort mit "FileNotFoundError:
# Tcl data directory ..._tcl_data not found". Kamerakonfigurationsmanager.spec
# enthaelt deshalb einen Workaround, der diese beiden ZIPs selbst entpackt und
# als datas einspeist. Bei einer PyInstaller-Version, die zipfs-Tcl/Tk nativ
# unterstuetzt, kann dieser Workaround wieder entfernt werden.
#
#   powershell -ExecutionPolicy Bypass -File build_windows.ps1
#   powershell -ExecutionPolicy Bypass -File build_windows.ps1 -Bump   # Version nach den Tests erhoehen
#
# Die fertige .exe traegt die Versionsnummer im Namen:
#   dist\Kamerakonfigurationsmanager_<Version>.exe
#
param([switch]$Bump)

$ErrorActionPreference = "Stop"

# Startet Python 3.14 und bricht das Skript ab, wenn der Befehl fehlschlaegt.
# ErrorActionPreference allein reicht nicht: PowerShell 5.1 wertet den Exit-Code
# externer Programme nicht aus.
function Invoke-Py {
    param([string]$Schritt, [string[]]$Argumente)
    & py -3.14 @Argumente
    if ($LASTEXITCODE -ne 0) {
        throw "Abbruch: $Schritt fehlgeschlagen (Exit-Code $LASTEXITCODE)."
    }
}

Write-Host "==== Abhaengigkeiten sicherstellen (Python 3.14, Tcl/Tk 9.0) ===="
# Ohne Netz meldet "pip install --upgrade" trotzdem Erfolg, solange eine alte Version
# installiert ist. "pip index" schlaegt dann fehl, deshalb vorab diese Pruefung.
Invoke-Py "Abfrage des Paketservers (Internetverbindung?)" @("-m", "pip", "index", "versions", "pip")
Invoke-Py "Aktualisierung von pip/PyInstaller" @("-m", "pip", "install", "--upgrade", "pip", "pyinstaller")
# Laufzeit-Abhaengigkeiten aus requirements.txt: zeroconf, cryptography UND sv-ttk
# (das Sun-Valley-Theme fuer Hell/Dunkel). Fehlte sv-ttk hier, buendelte PyInstaller
# es nicht -> die .exe blieb ohne Dark-Mode beim hellen Windows-Standard-Theme.
Invoke-Py "Aktualisierung der Laufzeit-Pakete" @("-m", "pip", "install", "--upgrade", "--upgrade-strategy", "eager", "-r", "requirements.txt")

# Die Pakete koennen gerade auf eine neue Hauptversion gesprungen sein.
Write-Host "==== Tests ===="
Invoke-Py "Testlauf" @("-m", "unittest", "discover", "-s", "tests")

# Erst nach den Tests, damit ein Abbruch keine Versionsnummer verbraucht.
if ($Bump) {
    Write-Host "==== Version erhoehen ===="
    Invoke-Py "Versionserhoehung" @("bump_version.py")
}
# Einzige Quelle der Wahrheit: kkm/version.py (dieselbe, die auch die Spec liest).
$Version = "$(Invoke-Py "Lesen der Version" @("bump_version.py", "--print"))".Trim()

# --- Abgleich python.org-Python <-> AppImage-Pin -------------------------------
# Anders als bei den pip-Wheels oben erbt die .exe Python SELBST sowie OpenSSL,
# libffi und Tcl/Tk vom installierten python.org-Python. build_appimage.sh baut
# diese C-Bibliotheken nur fuer die Linux-AppImage aus dem Quelltext; auf Windows
# gibt es dafuer keinen Upgrade-Schritt. Laeuft das installierte Python dem Pin
# (PY_VER in build_appimage.sh) hinterher, landen aeltere C-Libs in der .exe, ohne
# dass es auffaellt. Das ist kein Fehler (python.org kann die Patchversion noch
# nicht anbieten) -> nur warnen, Build fortsetzen.
$PinZeile = Select-String -Path "build_appimage.sh" -Pattern '^PY_VER=(\S+)' | Select-Object -First 1
if ($PinZeile) {
    $PyPin = $PinZeile.Matches[0].Groups[1].Value
    $PyIst = ((& py -3.14 --version 2>&1) -replace '^Python\s+', '').Trim()
    if ($PyIst -ne $PyPin) {
        Write-Warning ("Python-Versatz: installiert $PyIst, AppImage-Pin $PyPin. Die .exe " +
            "buendelt OpenSSL/libffi/Tcl-Tk aus dem installierten Python $PyIst, nicht die " +
            "AppImage-Pins. Fuer Gleichstand python.org-Python $PyPin installieren und neu bauen.")
    } else {
        Write-Host ">> Python $PyIst stimmt mit dem AppImage-Pin ueberein."
    }
}

Write-Host "==== PyInstaller-Build ($Version) ===="
Invoke-Py "PyInstaller-Build" @("-m", "PyInstaller", "--noconfirm", "Kamerakonfigurationsmanager.spec")

$Exe = "dist\Kamerakonfigurationsmanager_$Version.exe"
if (-not (Test-Path $Exe)) { throw "Erwartete Datei fehlt: $Exe" }
Write-Host ">> Fertig: $Exe"
