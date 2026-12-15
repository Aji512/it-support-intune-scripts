<#
    MODELE - Detection Intune : sortie 0 + texte sur STDOUT = installe.
    La version ci-dessous doit etre la meme que dans app.json (le robot le verifie).
#>
$expected = [version]'1.0.0'

$keys = @(
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
)
$app = Get-ItemProperty -Path $keys -ErrorAction SilentlyContinue |
    Where-Object { $_.DisplayName -like 'NOM DE L*APPLI*' } |
    Select-Object -First 1

if ($app -and $app.DisplayVersion -and ([version]$app.DisplayVersion -ge $expected)) {
    Write-Output "Detecte : $($app.DisplayName) $($app.DisplayVersion)"
    exit 0
}
exit 1
