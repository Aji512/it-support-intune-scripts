<#
    MODELE - Desinstalle <NOM DE L'APPLI> en retrouvant son entree dans le registre.
#>
$ErrorActionPreference = 'Stop'

$keys = @(
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
)
$app = Get-ItemProperty -Path $keys -ErrorAction SilentlyContinue |
    Where-Object { $_.DisplayName -like 'NOM DE L*APPLI*' } |
    Select-Object -First 1

if (-not $app) { exit 0 }
if ($app.PSChildName -match '^\{[0-9A-Fa-f-]+\}$') {
    $process = Start-Process -FilePath 'msiexec.exe' -ArgumentList "/x $($app.PSChildName) /qn /norestart" -Wait -PassThru
    exit $process.ExitCode
}
exit 1
