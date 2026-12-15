<#
.SYNOPSIS
    Resume d'une pull request : quels elements changent, de quelle version a quelle version,
    et verification (non bloquante) du titre de la PR.

.DESCRIPTION
    Lance par GitHub Actions sur chaque pull request, avant les controles. Ne bloque jamais.

    LIT    : la liste des fichiers modifies par la PR (git diff avec la branche cible),
             les fiches avant / apres, le titre de la PR (variable d'environnement PR_TITLE).
    ECRIT  : un tableau dans le resume du run (onglet Summary) et des avertissements si le titre
             ne suit pas le format "<Element> <ancienne> -> <nouvelle> (<ticket>)".

    Le titre n'est PAS renomme automatiquement : c'est la personne qui ouvre la PR qui l'ecrit.
    Le robot propose le bon titre quand il peut le deduire des fiches.
#>
[CmdletBinding()]
param(
    [string] $BaseRef = $env:BASE_REF,
    [string] $Title = $env:PR_TITLE
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$arrow = [string][char]0x2192   # fleche "->" unicode

$ficheNames = @{ apps = 'app.json'; remediations = 'remediation.json'; configurations = 'config.json'; scripts = 'script.json' }

$changed = @(git -C $root diff --name-only "origin/$BaseRef...HEAD" 2>$null)
$folders = $changed |
    Where-Object { $_ -match '^(windows|macos)/(apps|remediations|configurations|scripts)/[^/]+/' } |
    ForEach-Object { ($_ -split '/')[0..2] -join '/' } |
    Sort-Object -Unique

$rows = foreach ($folder in $folders) {
    $kindDir = ($folder -split '/')[1]
    $ficheRel = "$folder/$($ficheNames[$kindDir])"
    $old = $null
    $new = $null
    $oldText = git -C $root show "origin/${BaseRef}:$ficheRel" 2>$null
    if ($LASTEXITCODE -eq 0 -and $oldText) { $old = ($oldText -join "`n") | ConvertFrom-Json }
    $newPath = Join-Path $root $ficheRel
    if (Test-Path -LiteralPath $newPath) { $new = Get-Content -LiteralPath $newPath -Raw | ConvertFrom-Json }

    $name = $(if ($new) { $new.name } elseif ($old) { $old.name } else { Split-Path $folder -Leaf })
    $state = $(if (-not $old -and $new) { 'nouveau' } elseif ($old -and -not $new) { 'supprime' } else { 'modifie' })
    $files = @($changed | Where-Object { $_.StartsWith("$folder/") } | ForEach-Object { $_.Substring($folder.Length + 1) })
    [pscustomobject]@{
        name        = $name
        folder      = $folder
        state       = $state
        old_version = $(if ($old) { $old.version } else { '' })
        new_version = $(if ($new) { $new.version } else { '' })
        files       = ($files -join ', ')
    }
}
$rows = @($rows)

# Titre propose : un seul element modifie, avec changement de version
$suggested = $null
$versionChanges = @($rows | Where-Object { $_.old_version -and $_.new_version -and $_.old_version -ne $_.new_version })
if ($rows.Count -eq 1 -and $versionChanges.Count -eq 1) {
    $r = $versionChanges[0]
    $suggested = "$($r.name) $($r.old_version) $arrow $($r.new_version) (<ticket>)"
}

# Verification du titre (avertissements seulement)
$titleWarnings = @()
if ($Title -notmatch '\(#?[A-Z]?\d{5,}\)\s*$') {
    $titleWarnings += "Le titre ne se termine pas par un numero de ticket entre parentheses, ex. (1640911)."
}
foreach ($r in $versionChanges) {
    if ($Title -notlike "*$($r.new_version)*") {
        $titleWarnings += "La version passe de $($r.old_version) a $($r.new_version) pour $($r.name), mais le titre ne mentionne pas $($r.new_version)."
    }
}
if ($suggested -and $titleWarnings.Count -gt 0) { $titleWarnings += "Titre propose : $suggested" }

foreach ($w in $titleWarnings) {
    Write-Host "AVERTISSEMENT (titre) : $w" -ForegroundColor Yellow
    if ($env:GITHUB_ACTIONS) { Write-Host "::warning title=Titre de la pull request::$w" }
}

# Tableau dans le resume du run
$lines = @('## Ce que change cette pull request', '', "Titre : **$Title**", '')
if ($rows.Count -eq 0) {
    $lines += 'Aucun element de windows/ ou macos/ modifie (outils, documentation ou robot).'
}
else {
    $lines += '| Element | Dossier | Changement | Version avant | Version apres | Fichiers touches |'
    $lines += '| --- | --- | --- | --- | --- | --- |'
    foreach ($r in $rows) {
        $lines += "| $($r.name) | $($r.folder) | $($r.state) | $($r.old_version) | $($r.new_version) | $($r.files) |"
    }
}
if ($titleWarnings.Count -gt 0) {
    $lines += ''
    $lines += '**Titre a revoir (non bloquant) :**'
    $lines += ($titleWarnings | ForEach-Object { "- $_" })
}
if ($env:GITHUB_STEP_SUMMARY) { $lines -join "`n" | Add-Content -Path $env:GITHUB_STEP_SUMMARY -Encoding utf8 }
else { $lines | ForEach-Object { Write-Host $_ } }
exit 0
