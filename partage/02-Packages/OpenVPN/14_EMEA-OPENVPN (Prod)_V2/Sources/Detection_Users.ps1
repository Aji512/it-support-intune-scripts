<# Detection : chaque profil utilisateur a sa configuration OpenVPN. EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage. #>
$missing = Get-ChildItem 'C:\Users' -Directory | Where-Object { -not (Test-Path (Join-Path $_.FullName 'OpenVPN\config')) }
if ($missing) { exit 1 }
exit 0
