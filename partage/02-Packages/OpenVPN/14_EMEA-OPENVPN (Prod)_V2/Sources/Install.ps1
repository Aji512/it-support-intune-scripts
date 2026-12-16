<#
    Installe la configuration OpenVPN EMEA (FR.ovpn, ta.key, user.txt restent sur le partage, hors Git).
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$ErrorActionPreference = 'Stop'
$src = Join-Path $PSScriptRoot 'Sources\EMEA_OpenVPN'
$dst = Join-Path $env:ProgramFiles 'OpenVPN\config'
New-Item -ItemType Directory -Path $dst -Force | Out-Null
foreach ($file in 'FR.ovpn', 'ta.key', 'user.txt') {
    Copy-Item -Path (Join-Path $src $file) -Destination $dst -Force
}

# V2 : nouveau certificat de l'autorite (renouvele le 24/07/2026)
Import-Certificate -FilePath (Join-Path $src 'company-ca.cer') -CertStoreLocation 'Cert:\LocalMachine\Root' | Out-Null
exit 0
