<#
    Detection .NET Desktop Runtime : version 8.0.25 ou plus de la branche 8.0.
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$expected = [version]'8.0.25'
$root = Join-Path $env:ProgramFiles 'dotnet\shared\Microsoft.WindowsDesktop.App'
$found = Get-ChildItem -Path $root -Directory -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -like '8.0.*' } |
    ForEach-Object { [version]$_.Name } |
    Where-Object { $_ -ge $expected } |
    Sort-Object -Descending | Select-Object -First 1
if ($found) { Write-Output ".NET Desktop Runtime $found detecte" }
exit 0
