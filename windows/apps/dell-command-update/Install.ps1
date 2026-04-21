<#
    Installe Dell Command Update en silencieux (installeur embarque dans le colis).
    Commande Intune : powershell.exe -ExecutionPolicy Bypass -File .\Install.ps1
    Detection : regle de registre reglee dans Intune (voir app.json).
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$ErrorActionPreference = 'Stop'

$installer = Join-Path $PSScriptRoot 'Dell-Command-Update-Windows-Universal-Application_FGK9X_WIN64_5.7.0_A00.EXE'
$logDir = Join-Path $env:ProgramData 'ITSupport\Logs'
New-Item -ItemType Directory -Path $logDir -Force | Out-Null
$log = Join-Path $logDir 'DellCommandUpdate-install.log'

$process = Start-Process -FilePath $installer -ArgumentList "/s /l=`"$log`"" -Wait -PassThru
if ($process.ExitCode -notin @(0, 2)) { exit $process.ExitCode }   # 2 = redemarrage requis

# Le service Dell doit etre actif apres installation
$service = Get-Service -Name 'DellClientManagementService' -ErrorAction SilentlyContinue
if ($service -and $service.Status -ne 'Running') {
    Set-Service -Name $service.Name -StartupType Automatic
    Start-Service -Name $service.Name
}
exit 0
