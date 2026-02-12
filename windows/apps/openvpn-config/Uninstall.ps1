<#
    Retire la configuration OpenVPN deployee (toutes regions). A aligner avec la commande reelle dans Intune.
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$configDir = Join-Path $env:ProgramFiles 'OpenVPN\config'
foreach ($file in 'FR.ovpn', 'US.ovpn', 'IN.ovpn', 'ta.key', 'user.txt') {
    Remove-Item -Path (Join-Path $configDir $file) -Force -ErrorAction SilentlyContinue
}
exit 0
