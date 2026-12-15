<#
.SYNOPSIS
    Genere le catalogue du depot (catalog.json) a partir des fiches et de l'historique Git.

.DESCRIPTION
    LIT    : les fiches app.json, remediation.json, config.json, script.json et l'historique Git
             (dates, auteurs, titres des commits).
    ECRIT  : catalog.json (-Output, une ligne par element), history.json (-HistoryOutput, une ligne par
             modification d'un dossier) et, dans GitHub Actions, un tableau dans le resume du run.
             Format {rows, meta} : directement lisible par le tableau de bord du catalogue.

    Une appli a variantes (ex. OpenVPN EMEA/AMER/APAC) donne une ligne par variante.
    Lance par GitHub Actions apres les controles ; le fichier est telechargeable depuis le run
    et sert de source au tableau de bord du catalogue.
#>
[CmdletBinding()]
param(
    [string] $Output = (Join-Path (Join-Path $PSScriptRoot '..') 'catalog.json'),
    [string] $HistoryOutput = (Join-Path (Join-Path $PSScriptRoot '..') 'history.json')
)
$ErrorActionPreference = 'Stop'

$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$hasGit = [bool](Get-Command git -ErrorAction SilentlyContinue)

# Memes motifs que tools/Test-Repository.ps1
$namePatterns = @{
    app           = '^(WKS|MAC)-(GBL|EMEA|AMER|APAC)-APP-[A-Za-z0-9 .+()-]+$'
    remediation   = '^SRC-(GBL|EMEA|AMER|APAC)-[A-Z]{3}-[A-Za-z0-9 ._-]+$'
    configuration = '^WKS-(GBL|EMEA|AMER|APAC)-CFG-[A-Za-z0-9 .+()-]+$'
    script        = '^WKS-(GBL|EMEA|AMER|APAC)-SCR-[A-Za-z0-9 .+()-]+$'
}

function Get-History([string] $RelativeFolder) {
    $info = [ordered]@{ last_update = $null; last_author = $null; last_title = $null; changes = 0 }
    if (-not $hasGit) { return $info }
    $last = git -C $root log -1 --format='%cI|%an|%s' -- $RelativeFolder 2>$null
    if ($last) {
        $parts = "$last".Split('|', 3)
        $info.last_update = $parts[0]
        $info.last_author = $parts[1]
        $info.last_title  = $parts[2]
    }
    $count = git -C $root rev-list --count HEAD -- $RelativeFolder 2>$null
    if ($count) { $info.changes = [int]$count }
    return $info
}

function New-CatalogRow($Kind, $Folder, $Fiche, $Variant) {
    $intuneName = $Fiche.intune_name
    $name = $Fiche.name
    $region = $null
    $detection = $Fiche.detection
    if ($Variant) {
        $intuneName = $Variant.intune_name
        $region = $Variant.region
        $name = "$($Fiche.name) ($region)"
        $detection = $Variant.detection
    }
    $history = Get-History $Folder
    $secrets = @(@($Fiche.secret_files) + @($Variant.secret_files)) | Where-Object { $_ }
    # Un script lance a la main n'a pas de nom Intune : pas de verdict de nommage
    $namingOk = $(if (-not $intuneName) { $null } else { [bool]("$intuneName" -match $namePatterns[$Kind]) })
    return [ordered]@{
        kind          = $Kind
        folder        = $Folder
        name          = $name
        intune_name   = $intuneName
        intune_name_today = $Fiche.intune_name_today
        naming_ok     = $namingOk
        status        = $(if ($Fiche.status) { $Fiche.status } else { 'actif' })
        legacy_folder = $Fiche.legacy_folder
        platform      = $(if ($Fiche.platform) { $Fiche.platform } else { 'windows' })
        type          = $(if ($Kind -eq 'app') { $Fiche.type } else { $Kind })
        version       = $Fiche.version
        assignment    = $Fiche.assignment
        region        = $region
        detection     = $(if ($detection) { $detection.type } else { $null })
        dependencies  = (@($Fiche.dependencies | Where-Object { $_ }) -join ', ')
        has_secret    = ($secrets.Count -gt 0)
        last_update   = $history.last_update
        last_author   = $history.last_author
        last_title    = $history.last_title
        changes       = $history.changes
    }
}

$items = New-Object System.Collections.Generic.List[object]

foreach ($platform in 'windows', 'macos') {
    $appsDir = Join-Path $root "$platform/apps"
    if (-not (Test-Path $appsDir)) { continue }
    foreach ($app in Get-ChildItem -Path $appsDir -Directory) {
        $fichePath = Join-Path $app.FullName 'app.json'
        if (-not (Test-Path $fichePath)) { continue }
        $fiche = Get-Content -Path $fichePath -Raw | ConvertFrom-Json
        $folder = "$platform/apps/$($app.Name)"
        $variants = @($fiche.variants | Where-Object { $_ })
        if ($variants.Count -gt 0) {
            foreach ($variant in $variants) { $items.Add((New-CatalogRow 'app' $folder $fiche $variant)) }
        }
        else {
            $items.Add((New-CatalogRow 'app' $folder $fiche $null))
        }
    }
}

$ficheNames = @{ remediation = 'remediation.json'; configuration = 'config.json'; script = 'script.json' }
foreach ($kind in 'remediation', 'configuration', 'script') {
    $dirName = "windows/$($kind)s"
    $ficheName = $ficheNames[$kind]
    $baseDir = Join-Path $root $dirName
    if (-not (Test-Path $baseDir)) { continue }
    foreach ($folder in Get-ChildItem -Path $baseDir -Directory) {
        $fichePath = Join-Path $folder.FullName $ficheName
        if (-not (Test-Path $fichePath)) { continue }
        $fiche = Get-Content -Path $fichePath -Raw | ConvertFrom-Json
        $items.Add((New-CatalogRow $kind "$dirName/$($folder.Name)" $fiche $null))
    }
}

$commit = $null
if ($hasGit) { $commit = (git -C $root rev-parse --short HEAD 2>$null) }

$generatedAt = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
$meta = @(
    [ordered]@{ label = 'Genere le'; value = $generatedAt },
    [ordered]@{ label = 'Depot'; value = "$env:GITHUB_REPOSITORY" },
    [ordered]@{ label = 'Commit'; value = "$commit" },
    [ordered]@{ label = 'Script'; value = 'tools/Build-Catalog.ps1' }
)
[ordered]@{ rows = $items; meta = $meta } | ConvertTo-Json -Depth 6 | Set-Content -Path $Output -Encoding utf8
Write-Host "Catalogue genere : $($items.Count) elements -> $Output"

# Historique : une ligne par (commit, dossier modifie)
$history = New-Object System.Collections.Generic.List[object]
if ($hasGit) {
    $current = $null
    $seen = @{}
    foreach ($line in (git -C $root log --format='@@%h|%cI|%an|%s' --name-only -- windows macos 2>$null)) {
        if ($line -like '@@*') {
            $parts = $line.Substring(2).Split('|', 4)
            $current = @{ commit = $parts[0]; date = $parts[1]; author = $parts[2]; title = $parts[3] }
            $seen = @{}
        }
        elseif ($line -and $current) {
            $segments = $line.Split('/')
            if ($segments.Count -ge 4) {
                $folder = ($segments[0..2] -join '/')
                if (-not $seen.ContainsKey($folder)) {
                    $seen[$folder] = $true
                    $history.Add([ordered]@{ commit = $current.commit; date = $current.date; author = $current.author; title = $current.title; folder = $folder })
                }
            }
        }
    }
}
[ordered]@{ rows = $history; meta = $meta } | ConvertTo-Json -Depth 6 | Set-Content -Path $HistoryOutput -Encoding utf8
Write-Host "Historique genere : $($history.Count) lignes -> $HistoryOutput"

# Tableau lisible dans le resume du run GitHub Actions (onglet Summary)
if ($env:GITHUB_STEP_SUMMARY) {
    $lines = @('## Catalogue', '', '| Element | Type | Version | Nom Intune | Derniere modification |', '| --- | --- | --- | --- | --- |')
    foreach ($item in ($items | Sort-Object { $_.kind }, { $_.name })) {
        $flag = $(if ($item.naming_ok -eq $false) { ' (hors convention)' } else { '' })
        $date = $(if ($item.last_update) { $item.last_update.Substring(0, 10) } else { '' })
        $lines += "| $($item.name) | $($item.type) | $($item.version) | $($item.intune_name)$flag | $date |"
    }
    $lines -join "`n" | Add-Content -Path $env:GITHUB_STEP_SUMMARY -Encoding utf8
}
