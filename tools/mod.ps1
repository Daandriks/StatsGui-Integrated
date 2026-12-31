<#
.SYNOPSIS
Builds, tests and installs Stats GUI Integrated.

  build      Creates build\StatsGui-Integrated_<version>.zip from the last commit.
  test       Starts Factorio in a separate environment (.test) with only this mod and flib.
  install    Backs up the saves and mod settings, adds the mod to Factorio and disables the original Stats GUI.
  uninstall  Removes the mod from Factorio and enables the original Stats GUI again if it was enabled before.

No existing mods or saves are removed or overwritten.
#>
param(
  [Parameter(Mandatory)][ValidateSet("build", "test", "install", "uninstall")][string]$Action,
  [string]$FactorioData = "$env:APPDATA\Factorio",
  [string]$BackupRoot = "$env:USERPROFILE\FactorioMods\backups"
)
$ErrorActionPreference = "Stop"

$root = Split-Path $PSScriptRoot
$name = "StatsGui-Integrated"
$original = "StatsGui"
$mods = Join-Path $FactorioData "mods"
$listPath = Join-Path $mods "mod-list.json"
$statePath = Join-Path $BackupRoot "install-state.json"

function Assert-FactorioClosed {
  if (Get-Process factorio -ErrorAction SilentlyContinue) { throw "Close Factorio first." }
}

function Write-Json($path, $value) {
  [IO.File]::WriteAllText($path, (ConvertTo-Json $value -Depth 10), (New-Object Text.UTF8Encoding $false))
}

function Read-ModList { Get-Content $listPath -Raw -Encoding UTF8 | ConvertFrom-Json }

function Set-ModEnabled($list, $mod, $enabled) {
  $entry = $list.mods | Where-Object { $_.name -eq $mod }
  if ($entry) { $entry.enabled = $enabled }
  else { $list.mods = @($list.mods) + [pscustomobject]@{ name = $mod; enabled = $enabled } }
}

function New-Package {
  if (git -C $root status --porcelain) { Write-Warning "There are uncommitted changes, these are not included." }
  $version = ((git -C $root show HEAD:info.json) -join "`n" | ConvertFrom-Json).version
  $folder = "${name}_$version"
  $build = New-Item -ItemType Directory -Force (Join-Path $root "build")
  $zip = Join-Path $build.FullName "$folder.zip"
  git -C $root -c core.autocrlf=false archive --format=zip "--prefix=$folder/" -o $zip HEAD `
    info.json changelog.txt LICENSE README.md thumbnail.png `
    constants.lua control.lua data.lua groups.lua settings.lua graphics locale scripts
  if ($LASTEXITCODE -ne 0) { throw "Could not create the package." }
  Write-Host "Package: $zip"
  $zip
}

function Remove-Package($folder) {
  Get-ChildItem $folder -Filter "${name}_*.zip" | Remove-Item
}

switch ($Action) {
  "build" { New-Package | Out-Null }

  "test" {
    Assert-FactorioClosed
    $flib = Get-ChildItem $mods -Filter "flib_*.zip" | Sort-Object LastWriteTime | Select-Object -Last 1
    if (-not $flib) { throw "flib was not found in $mods." }
    $zip = New-Package
    $test = Join-Path $root ".test"
    $testMods = (New-Item -ItemType Directory -Force "$test\mods").FullName
    New-Item -ItemType Directory -Force "$test\data" | Out-Null
    Remove-Package $testMods
    Copy-Item $zip, $flib.FullName $testMods
    $ini = "[path]`nread-data=__PATH__system-read-data__`nwrite-data=$($test -replace '\\', '/')/data`n"
    if (-not (Test-Path "$test\config.ini")) { [IO.File]::WriteAllText("$test\config.ini", $ini) }
    $steam = (Get-ItemProperty "HKCU:\Software\Valve\Steam").SteamExe
    Start-Process $steam -ArgumentList "-applaunch 427520 --config `"$test\config.ini`" --mod-directory `"$testMods`""
    Write-Host "Factorio is starting via Steam. Your own mods and saves are not used."
  }

  "install" {
    Assert-FactorioClosed
    if (-not (Test-Path $listPath)) { throw "$listPath was not found." }
    $zip = New-Package

    $backup = Join-Path $BackupRoot (Get-Date -Format "yyyy-MM-dd_HHmmss")
    New-Item -ItemType Directory -Force "$backup\mods" | Out-Null
    Copy-Item $listPath, (Join-Path $mods "mod-settings.dat") "$backup\mods"
    Copy-Item (Join-Path $FactorioData "saves") $backup -Recurse
    Write-Host "Backup: $backup"

    $list = Read-ModList
    if (-not (Test-Path $statePath)) {
      $entry = $list.mods | Where-Object { $_.name -eq $original }
      Write-Json $statePath @{ original_enabled = [bool]($entry -and $entry.enabled) }
    }
    if ($list.mods | Where-Object { $_.name -eq $original }) { Set-ModEnabled $list $original $false }
    Set-ModEnabled $list $name $true
    Remove-Package $mods
    Copy-Item $zip $mods
    Write-Json $listPath $list
    Write-Host "Installed. The original Stats GUI is disabled, not removed."
  }

  "uninstall" {
    Assert-FactorioClosed
    $list = Read-ModList
    $list.mods = @($list.mods | Where-Object { $_.name -ne $name })
    if (Test-Path $statePath) {
      if ((Get-Content $statePath -Raw | ConvertFrom-Json).original_enabled) { Set-ModEnabled $list $original $true }
      Remove-Item $statePath
    }
    Remove-Package $mods
    Write-Json $listPath $list
    Write-Host "Uninstalled. Backups are kept in $BackupRoot."
  }
}
