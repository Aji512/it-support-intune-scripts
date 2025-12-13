<#
    Retire le mot de passe administrateur du BIOS Dell (desinstallation de l'appli Intune).
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$secretFile = Join-Path $PSScriptRoot 'bios.secret'
if (-not (Test-Path $secretFile)) { Write-Output 'bios.secret absent du colis'; exit 1 }
$current = (Get-Content -Path $secretFile -Raw).Trim()
$cctk = Join-Path $PSScriptRoot 'cctk\cctk.exe'
$process = Start-Process -FilePath $cctk -ArgumentList "--setuppwd= --valsetuppwd=$current" -Wait -PassThru -WindowStyle Hidden
Remove-Variable -Name current
Remove-Item -Path 'HKLM:\SOFTWARE\ITSupport\BiosPassword' -Recurse -Force -ErrorAction SilentlyContinue
exit $process.ExitCode
