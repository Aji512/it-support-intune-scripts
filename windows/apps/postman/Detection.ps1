<#
    Detection Postman (installe dans le profil de l'utilisateur).
    Sortie 0 + texte = detecte ; sortie 0 sans texte = absent (regle Intune "script personnalise").
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$exe = Get-ChildItem -Path 'C:\Users\*\AppData\Local\Postman\Postman.exe' -ErrorAction SilentlyContinue |
    Select-Object -First 1
if ($exe) {
    Write-Output "Postman detecte : $($exe.VersionInfo.ProductVersion)"
}
exit 0
