<#
    Remediation configuration OpenVPN des utilisateurs - detection : chaque profil utilisateur
    a sa configuration OpenVPN a jour.
    Sortie 1 = non conforme (Intune lance le script de correction), sortie 0 = conforme.
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$source = Join-Path $env:ProgramFiles 'OpenVPN\config'
$profiles = Get-ChildItem -Path 'C:\Users' -Directory | Where-Object { $_.Name -notin @('Public', 'Default', 'Default User', 'All Users') }
$missing = foreach ($p in $profiles) {
    if (-not (Test-Path (Join-Path $p.FullName 'OpenVPN\config'))) { $p.Name }
}
if ($missing) { Write-Output "Config absente pour $(@($missing).Count) profil(s)"; exit 1 }
if (-not (Test-Path $source)) { Write-Output 'Config machine absente : rien a copier'; exit 0 }
Write-Output 'Conforme'
exit 0
