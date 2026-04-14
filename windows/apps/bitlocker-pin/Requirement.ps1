<#
    Exigence Intune : l'appli ne s'installe que si le poste a un TPM pret, BitLocker actif
    et pas encore de PIN. Sortie "Oui" = l'exigence est remplie.
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$tpm = Get-Tpm -ErrorAction SilentlyContinue
$volume = Get-BitLockerVolume -MountPoint $env:SystemDrive -ErrorAction SilentlyContinue
$hasPin = $volume.KeyProtector | Where-Object { $_.KeyProtectorType -eq 'TpmPin' }
if ($tpm.TpmReady -and $volume.ProtectionStatus -eq 'On' -and -not $hasPin) { Write-Output 'Oui' } else { Write-Output 'Non' }
