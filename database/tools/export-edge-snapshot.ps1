#Requires -Version 7.0
param(
    [ValidateRange(0, 65535)]
    [int]$Port = 0,
    [switch]$Replace
)

$ErrorActionPreference = 'Stop'
$project = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
$databaseFolder = Join-Path $project 'database'
$destination = Join-Path $databaseFolder 'recipebook.db'
if ((Test-Path -LiteralPath $destination) -and -not $Replace) {
    throw 'Файл recipebook.db уже есть. Для обновления снимка запусти команду с -Replace.'
}

$cache = Join-Path $project '.dart_tool/chrome-device/Default/IndexedDB'
$packages = Join-Path $project '.dart_tool/package_config.json'
$web = Join-Path $project 'web'
if (-not (Test-Path -LiteralPath $cache -PathType Container)) {
    throw 'Запусти RecipeBook в Edge из VS Code и останови отладку, чтобы Flutter сохранил базу.'
}
foreach ($required in $packages, (Join-Path $web 'sqflite_sw.js'), (Join-Path $web 'sqlite3.wasm')) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Отсутствует файл проекта: $required"
    }
}

$origins = Get-ChildItem -LiteralPath $cache -Directory |
    Where-Object Name -Match '^http_localhost_[0-9]+\.indexeddb\.leveldb$'
$origin = if ($Port) {
    $origins | Where-Object Name -EQ "http_localhost_${Port}.indexeddb.leveldb" | Select-Object -First 1
} else {
    $preferred = $origins | Where-Object Name -EQ 'http_localhost_7357.indexeddb.leveldb' | Select-Object -First 1
    if ($preferred) { $preferred } else { $origins | Sort-Object LastWriteTime -Descending | Select-Object -First 1 }
}
if (-not $origin) {
    throw 'Для выбранного адреса пока нет сохранённой базы RecipeBook.'
}
$selectedPort = [regex]::Match($origin.Name, '^http_localhost_([0-9]+)\.').Groups[1].Value
if (netstat -ano -p tcp | Select-String -Pattern ":$selectedPort\s+\S+\s+LISTENING") {
    throw "Останови запуск Flutter на localhost:$selectedPort, затем повтори экспорт."
}

$dart = (Get-Command dart -CommandType Application | Select-Object -First 1).Source
$node = (Get-Command node -CommandType Application | Select-Object -First 1).Source
$temp = [IO.Directory]::CreateTempSubdirectory('recipebook-export-').FullName
$pending = Join-Path $databaseFolder ('.recipebook-' + [Guid]::NewGuid() + '.tmp')
try {
    $profile = Join-Path $temp 'edge-profile'
    $isolatedStore = Join-Path $profile 'Default/IndexedDB'
    New-Item -ItemType Directory -Path $isolatedStore -Force | Out-Null
    $blob = Join-Path $cache ($origin.Name.Replace('.leveldb', '.blob'))
    foreach ($source in $origin.FullName, $blob) {
        if (-not (Test-Path -LiteralPath $source -PathType Container)) { continue }
        $item = Get-Item -LiteralPath $source -Force
        if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
            (Get-ChildItem -LiteralPath $source -Force -Recurse | Where-Object {
                $_.Attributes -band [IO.FileAttributes]::ReparsePoint
            } | Select-Object -First 1)) {
            throw 'В каталоге копии базы обнаружена ссылка.'
        }
        Copy-Item -LiteralPath $source -Destination $isolatedStore -Recurse
    }

    $script = Join-Path $temp 'export.js'
    $snapshot = Join-Path $temp 'recipebook.db'
    & $dart --suppress-analytics compile js "--packages=$packages" -o $script (Join-Path $PSScriptRoot 'read_saved_database.dart')
    if ($LASTEXITCODE -ne 0) { throw 'Не удалось подготовить экспорт SQLite.' }
    & $node (Join-Path $PSScriptRoot 'export_saved_database.mjs') $selectedPort $profile $script $web $snapshot
    if ($LASTEXITCODE -ne 0) { throw 'Не удалось прочитать базу из сохранённого профиля Flutter.' }

    Copy-Item -LiteralPath $snapshot -Destination $pending
    [IO.File]::Move($pending, $destination, [bool]$Replace)
    Write-Output "Снимок из localhost:$selectedPort сохранён в $destination"
} finally {
    if (Test-Path -LiteralPath $pending -PathType Leaf) {
        Remove-Item -LiteralPath $pending -Force
    }
    if (Test-Path -LiteralPath $temp -PathType Container) {
        $resolvedTemp = (Resolve-Path -LiteralPath $temp).Path
        $tempRoot = (Resolve-Path -LiteralPath ([IO.Path]::GetTempPath())).Path
        $tempItem = Get-Item -LiteralPath $resolvedTemp -Force
        if ($resolvedTemp -eq $temp -and $tempItem.Parent.FullName -eq $tempRoot.TrimEnd([IO.Path]::DirectorySeparatorChar) -and
            $tempItem.Name.StartsWith('recipebook-export-') -and
            -not ($tempItem.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            Remove-Item -LiteralPath $resolvedTemp -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}
