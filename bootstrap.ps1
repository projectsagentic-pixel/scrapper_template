# bootstrap.ps1 — clona buscador-template a una carpeta nueva y renombra el prefijo bt- por el del dominio.
# Uso:
#   pwsh bootstrap.ps1 -Target "..\buscador-X" -Prefix "x"
# Ejemplos:
#   pwsh bootstrap.ps1 -Target "..\buscador negocios" -Prefix "neg"
#   pwsh bootstrap.ps1 -Target "..\buscador licitaciones" -Prefix "lic"

param(
    [Parameter(Mandatory=$true)] [string]$Target,
    [Parameter(Mandatory=$true)] [string]$Prefix
)

$ErrorActionPreference = "Stop"

$src = $PSScriptRoot
if (-not (Test-Path $src)) { throw "No encuentro la plantilla en $src" }

$resolvedTarget = [System.IO.Path]::GetFullPath((Join-Path (Get-Location) $Target))
if (Test-Path $resolvedTarget) {
    $items = @(Get-ChildItem -Path $resolvedTarget -Force | Where-Object { $_.Name -notin @('.','..') })
    if ($items.Count -gt 0) {
        Write-Host "AVISO: la carpeta destino existe y NO está vacía: $resolvedTarget" -ForegroundColor Yellow
        Write-Host "Cancelo para no sobrescribir nada. Borra/renombra la carpeta antes de relanzar." -ForegroundColor Yellow
        exit 1
    }
} else {
    New-Item -ItemType Directory -Path $resolvedTarget | Out-Null
}

Write-Host "Copiando plantilla -> $resolvedTarget" -ForegroundColor Cyan
$exclude = @('bootstrap.ps1', '.git')
Get-ChildItem -Path $src -Force | Where-Object { $exclude -notcontains $_.Name } | ForEach-Object {
    Copy-Item -Path $_.FullName -Destination $resolvedTarget -Recurse -Force
}

Write-Host "Renombrando prefijo bt- -> $Prefix-" -ForegroundColor Cyan

# 1. renombrar contenido de archivos texto (UTF-8 sin BOM, robusto en PS 5.1)
$textExt = @('.md', '.json', '.html', '.py', '.ps1', '.txt')
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
Get-ChildItem -LiteralPath $resolvedTarget -Recurse -File -ErrorAction SilentlyContinue |
    Where-Object { $_ -ne $null -and $textExt -contains $_.Extension.ToLower() } |
    ForEach-Object {
        $path = $_.FullName
        try {
            $content = [System.IO.File]::ReadAllText($path, $utf8NoBom)
        } catch {
            return
        }
        if ([string]::IsNullOrEmpty($content)) { return }
        $new = $content `
            -replace 'buscador-template', "buscador-$Prefix" `
            -replace '\bbt-', "$Prefix-" `
            -replace '\bBT-', "$($Prefix.ToUpper())-"
        if ($new -ne $content) {
            [System.IO.File]::WriteAllText($path, $new, $utf8NoBom)
        }
    }

# 2. renombrar nombres de archivos y carpetas (de hojas a raíz)
function Rename-Tree([string]$root, [string]$from, [string]$to) {
    $items = @(Get-ChildItem -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue) |
        Where-Object { $_ -ne $null -and $_.Name -like "*$from*" } |
        Sort-Object { $_.FullName.Length } -Descending
    foreach ($it in $items) {
        try {
            $newName = $it.Name -replace [regex]::Escape($from), $to
            if ($newName -ne $it.Name) {
                Rename-Item -LiteralPath $it.FullName -NewName $newName -Force -ErrorAction Stop
            }
        } catch {
            Write-Host "Aviso: no pude renombrar $($it.FullName) -> $newName" -ForegroundColor Yellow
        }
    }
}

Rename-Tree -root $resolvedTarget -from 'bt-' -to "$Prefix-"

Write-Host "" -ForegroundColor Green
Write-Host "Listo. Tu nuevo proyecto está en:" -ForegroundColor Green
Write-Host "  $resolvedTarget" -ForegroundColor Green
Write-Host "" -ForegroundColor Green
Write-Host "Próximos pasos:" -ForegroundColor Yellow
Write-Host "  1) Edita data/config.json con los parámetros de tu dominio" -ForegroundColor Yellow
Write-Host "  2) Edita data/criterios.json con la rúbrica inicial" -ForegroundColor Yellow
Write-Host "  3) Adapta el subagente .claude/agents/$Prefix-lote-investigador.md a tu fuente real" -ForegroundColor Yellow
Write-Host "  4) Abre Claude Code dentro de la carpeta y prueba /$Prefix-status" -ForegroundColor Yellow
