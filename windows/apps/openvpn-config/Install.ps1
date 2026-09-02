<#
    Deploie la configuration OpenVPN d'une region. UN SEUL script pour les trois applis Intune :
    WKS-EMEA-APP-OpenVPN Config : powershell.exe -ExecutionPolicy Bypass -File .\Install.ps1 -Region EMEA
    WKS-AMER-APP-OpenVPN Config : ... -Region AMER
    WKS-APAC-APP-OpenVPN Config : ... -Region APAC
    Les fichiers .ovpn, ta.key et user.txt ne sont JAMAIS dans Git : ils sont ajoutes au colis
    par tools/Publish-Package.ps1 depuis le dossier a acces restreint du partage.
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('EMEA', 'AMER', 'APAC')]
    [string] $Region
)
$ErrorActionPreference = 'Stop'

$profileName = @{ EMEA = 'FR'; AMER = 'US'; APAC = 'IN' }[$Region]
$configDir = Join-Path $env:ProgramFiles 'OpenVPN\config'
New-Item -ItemType Directory -Path $configDir -Force | Out-Null

foreach ($file in @("$profileName.ovpn", 'ta.key', 'user.txt')) {
    $source = Join-Path $PSScriptRoot $file
    if (-not (Test-Path $source)) {
        Write-Output "Fichier absent du colis : $file"
        exit 1
    }
    Copy-Item -Path $source -Destination $configDir -Force
}

# 2.0 : installation du certificat de l'autorite (renouvele)
$cert = Join-Path $PSScriptRoot 'company-ca.cer'
if (-not (Test-Path $cert)) { Write-Output 'company-ca.cer absent du colis'; exit 1 }
Import-Certificate -FilePath $cert -CertStoreLocation 'Cert:\LocalMachine\Root' | Out-Null

Write-Output "Configuration OpenVPN $Region ($profileName) deployee"
exit 0
