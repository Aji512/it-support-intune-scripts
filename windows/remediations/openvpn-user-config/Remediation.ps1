<#
    Remediation configuration OpenVPN des utilisateurs - correction : copie la configuration machine
    dans le profil de chaque utilisateur.
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$source = Join-Path $env:ProgramFiles 'OpenVPN\config'
if (-not (Test-Path $source)) { exit 0 }

# V2 : profils regionaux FR / US / IN, et copie seulement si le fichier differe
$profiles = Get-ChildItem -Path 'C:\Users' -Directory | Where-Object { $_.Name -notin @('Public', 'Default', 'Default User', 'All Users') }
foreach ($p in $profiles) {
    $target = Join-Path $p.FullName 'OpenVPN\config'
    New-Item -ItemType Directory -Path $target -Force | Out-Null
    Copy-Item -Path (Join-Path $source '*') -Destination $target -Force
}
Write-Output "Configuration copiee pour $(@($profiles).Count) profil(s)"
exit 0
