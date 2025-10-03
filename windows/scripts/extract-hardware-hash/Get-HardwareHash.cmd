@echo off
REM Lance l'extraction du hash Autopilot. Usage : Get-HardwareHash.cmd EMEA ^| AMER ^| APAC
REM EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
if "%~1"=="" (echo Precisez la region : EMEA, AMER ou APAC & exit /b 1)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Get-HardwareHash.ps1" -Region %1
