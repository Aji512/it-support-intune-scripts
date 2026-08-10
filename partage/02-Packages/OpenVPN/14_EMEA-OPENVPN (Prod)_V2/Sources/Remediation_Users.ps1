<# Correction : copie la configuration machine dans chaque profil utilisateur. EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage. #>
$src = Join-Path $env:ProgramFiles 'OpenVPN\config'
Get-ChildItem 'C:\Users' -Directory | ForEach-Object {
    $dst = Join-Path $_.FullName 'OpenVPN\config'
    New-Item -ItemType Directory -Path $dst -Force | Out-Null
    Copy-Item -Path (Join-Path $src '*') -Destination $dst -Force
}
exit 0
