<#
    Desinstalle Playwright et supprime les navigateurs telecharges.
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$npm = Join-Path $env:ProgramFiles 'nodejs\npm.cmd'
if (Test-Path $npm) { & $npm uninstall --global playwright }
Remove-Item -Path (Join-Path $env:ProgramData 'ms-playwright') -Recurse -Force -ErrorAction SilentlyContinue
[Environment]::SetEnvironmentVariable('PLAYWRIGHT_BROWSERS_PATH', $null, 'Machine')
exit 0
