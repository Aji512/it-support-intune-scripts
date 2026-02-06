<# Detection : profil EMEA present. EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage. #>
if (Test-Path (Join-Path $env:ProgramFiles 'OpenVPN\config\FR.ovpn')) { Write-Output 'OK' }
