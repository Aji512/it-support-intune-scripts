<#
    MODELE - Installe <NOM DE L'APPLI> en silencieux.
    1. Copier ce dossier dans windows/apps/<nom-court>/
    2. Remplacer setup-1.0.0.exe par le vrai nom de l'installeur (le meme que dans app.json)
    3. Adapter les arguments silencieux de l'editeur
    Commande Intune : powershell.exe -ExecutionPolicy Bypass -File .\install.ps1
#>
$ErrorActionPreference = 'Stop'

$installer = Join-Path $PSScriptRoot 'setup-1.0.0.exe'
$logDir = Join-Path $env:ProgramData 'ITSupport\Logs'
New-Item -ItemType Directory -Path $logDir -Force | Out-Null

$process = Start-Process -FilePath $installer -ArgumentList '/S' -Wait -PassThru
exit $process.ExitCode
