@ECHO OFF
REM Alleen de updates uit drivers-to-update-admin.txt. Start dit bestand ALS ADMINISTRATOR.
REM Voor de eerste installatie wordt een back-up van de drivers en een herstelpunt gemaakt.
REM Log: Update-Drivers_admin.log
REM Ga naar de map waar dit .cmd-bestand staat (ook als het als administrator start in C:\Windows\System32)
REM pushd werkt ook met netwerkpaden en wisselt zo nodig van schijf
PUSHD "%~dp0"

powershell -ExecutionPolicy Bypass -File "%~dp0Update-Drivers.ps1" -Update -ImportList "%~dp0drivers-to-update-admin.txt"

POPD
PAUSE
