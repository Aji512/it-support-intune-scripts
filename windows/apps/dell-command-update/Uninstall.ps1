<#
    Desinstalle Dell Command Update (recherche du code produit dans le registre).
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$ErrorActionPreference = 'Stop'
$keys = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
$app = Get-ItemProperty -Path $keys -ErrorAction SilentlyContinue |
    Where-Object { $_.DisplayName -like 'Dell Command*Update*' } | Select-Object -First 1
if (-not $app) { exit 0 }
$process = Start-Process -FilePath 'msiexec.exe' -ArgumentList "/x $($app.PSChildName) /qn" -Wait -PassThru
exit $process.ExitCode
