<#
    Detection : la cle de registre ecrite par Setup_Dell_Bios_Password.ps1 existe.
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$value = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\ITSupport\BiosPassword' -Name 'Set' -ErrorAction SilentlyContinue).Set
if ($value -eq 1) { Write-Output 'Mot de passe BIOS en place' }
exit 0
