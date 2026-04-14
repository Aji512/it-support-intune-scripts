<#
    Masque la notification "BitLocker" de la zone de notification pendant la saisie du PIN.
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.BitLockerPolicyRefresh'
New-Item -Path $key -Force | Out-Null
Set-ItemProperty -Path $key -Name 'Enabled' -Value 0 -Type DWord
exit 0
