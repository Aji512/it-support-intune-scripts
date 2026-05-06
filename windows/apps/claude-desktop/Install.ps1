<#
    Installe Claude Desktop pour tous les utilisateurs (paquet msix provisionne).
    Commande Intune : powershell.exe -ExecutionPolicy Bypass -File .\Install.ps1
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$ErrorActionPreference = 'Stop'
$msix = Join-Path $PSScriptRoot 'Claude.msix'
$logDir = Join-Path $env:ProgramData 'ITSupport\Logs'
New-Item -ItemType Directory -Path $logDir -Force | Out-Null

try {
    Add-AppxProvisionedPackage -Online -PackagePath $msix -SkipLicense | Out-Null
    Add-Content -Path (Join-Path $logDir 'Claude-install.log') -Value "$(Get-Date -Format s) installe : $msix"
    exit 0
}
catch {
    Add-Content -Path (Join-Path $logDir 'Claude-install.log') -Value "$(Get-Date -Format s) echec : $($_.Exception.Message)"
    exit 1
}
