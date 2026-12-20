@ECHO OFF
REM Kijkmodus: zoekt driver-updates en schrijft ze naar een lijst. Er wordt niets geinstalleerd.
REM   Normaal gestart       -> drivers_user.txt  en Update-Drivers_user.log
REM   Als administrator     -> drivers_admin.txt en Update-Drivers_admin.log
REM Ga naar de map waar dit .cmd-bestand staat (ook als het als administrator start in C:\Windows\System32)
REM pushd werkt ook met netwerkpaden en wisselt zo nodig van schijf
PUSHD "%~dp0"

powershell -ExecutionPolicy Bypass -File "%~dp0Update-Drivers.ps1" -ExportList "%~dp0drivers.txt"

POPD
PAUSE
