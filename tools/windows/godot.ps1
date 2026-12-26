param(
    [ValidateSet('Setup', 'Templates', 'Editor', 'Play', 'Demo', 'Lab', 'Verify', 'Export')]
    [string]$Action = 'Editor',
    [string]$Godot = '',
    [string]$OutputDir = ''
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$projectRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$localTools = Join-Path $projectRoot '.tools'
$engineRoot = Join-Path $localTools 'godot'
$engineDir = Join-Path $engineRoot '4.6.3-stable'
$editorName = 'Godot_v4.6.3-stable_win64.exe'
$consoleName = 'Godot_v4.6.3-stable_win64_console.exe'
$baseUrl = 'https://github.com/godotengine/godot-builds/releases/download/4.6.3-stable'
$portable = [string]::IsNullOrWhiteSpace($Godot)
if ($portable) { $Godot = Join-Path $engineDir $consoleName }

function Get-VerifiedGodotArchive([string]$Name, [string]$Sha256) {
    $cache = Join-Path $engineRoot 'cache'
    New-Item -ItemType Directory -Path $cache -Force | Out-Null
    $archive = Join-Path $cache $Name
    if (!(Test-Path -LiteralPath $archive -PathType Leaf)) {
        Write-Host "Downloading $Name from the official Godot release..."
        $file = Join-Path $cache ($Name + '.' + [guid]::NewGuid() + '.part')
        Invoke-WebRequest -Uri "$baseUrl/$Name" -OutFile $file -UseBasicParsing -TimeoutSec 2400
        if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $Sha256) {
            throw "Unexpected SHA-256 for $file"
        }
        Move-Item -LiteralPath $file -Destination $archive
    } elseif ((Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash -ne $Sha256) {
        throw "Invalid cached archive. Move it aside before retrying: $archive"
    }
    return $archive
}

function Install-GodotFiles([string]$Archive, [string]$Destination, [string[]]$Entries) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    New-Item -ItemType Directory -Path $Destination -Force | Out-Null
    $zip = [System.IO.Compression.ZipFile]::OpenRead($Archive)
    try {
        foreach ($entryName in $Entries) {
            $entry = $zip.GetEntry($entryName)
            if (!$entry) { throw "Missing archive entry: $entryName" }
            $target = Join-Path $Destination $entry.Name
            if (Test-Path -LiteralPath $target) {
                if ((Get-Item -LiteralPath $target).Length -ne $entry.Length) {
                    throw "Unexpected existing file. Move it aside before retrying: $target"
                }
                continue
            }
            [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $target)
        }
    } finally { $zip.Dispose() }
}

if ($Action -eq 'Setup' -and $portable) {
    $archive = Get-VerifiedGodotArchive "$editorName.zip" 'e39986a178d585ce7ac198fb8de6ea436366dc0cc00e594810c2e3e104c04b90'
    Install-GodotFiles $archive $engineDir @($editorName, $consoleName)
    $marker = Join-Path $engineDir '_sc_'
    if (!(Test-Path -LiteralPath $marker)) { New-Item -ItemType File -Path $marker | Out-Null }
}
if (!(Test-Path -LiteralPath $Godot -PathType Leaf)) {
    throw 'Run tools\windows\godot.ps1 Setup or provide -Godot with an existing Godot 4.6 console executable.'
}
$Godot = (Resolve-Path -LiteralPath $Godot).ProviderPath
$templates = Join-Path $engineDir 'editor_data\export_templates\4.6.3.stable'
if ($Action -eq 'Templates') {
    if (!$portable) { throw 'Use the template manager of the specified Godot installation.' }
    $archive = Get-VerifiedGodotArchive 'Godot_v4.6.3-stable_export_templates.tpz' '3fbe2c0e2dec9d537ab9ec97bcf8da91dcf23357fc51f67092dd068d839290a8'
    Install-GodotFiles $archive $templates @(
        'templates/version.txt', 'templates/windows_release_x86_64.exe', 'templates/windows_release_x86_64_console.exe',
        'templates/windows_debug_x86_64.exe', 'templates/windows_debug_x86_64_console.exe'
    )
    Write-Host "Windows templates ready in $templates"
    exit 0
}

function Invoke-ProjectGodot([string[]]$Arguments) {
    & $Godot --path $projectRoot @Arguments
    if ($LASTEXITCODE -ne 0) { throw "Godot failed ($LASTEXITCODE): $Arguments" }
}

$previousAppData = $env:APPDATA
if ($portable) {
    $env:APPDATA = (New-Item -ItemType Directory -Path (Join-Path $localTools 'appdata') -Force).FullName
}
try {
    if ($Action -in 'Setup', 'Verify', 'Export') {
        Invoke-ProjectGodot @('--headless', '--import')
    }
    switch ($Action) {
        'Editor' { Invoke-ProjectGodot @('--editor') }
        'Play'   { Invoke-ProjectGodot @() }
        'Demo'   { Invoke-ProjectGodot @('--', '--demo') }
        'Lab'    { Invoke-ProjectGodot @('--', '--lab') }
        'Verify' {
            foreach ($suite in 'verify', 'verify_bridge') {
                Invoke-ProjectGodot @('--headless', '--fixed-fps', '60', '--script', "res://tests/$suite.gd")
            }
        }
        'Export' {
            if ($portable -and !(Test-Path -LiteralPath (Join-Path $templates 'windows_release_x86_64.exe'))) {
                throw 'Run tools\windows\godot.ps1 Templates before exporting.'
            }
            if (!$OutputDir) { $OutputDir = Join-Path $projectRoot 'dist\Windows' }
            $dest = (New-Item -Path $OutputDir -ItemType Directory -Force).FullName
            $game = Join-Path $dest 'StarfleetDrift.exe'
            Invoke-ProjectGodot @('--headless', '--script', 'res://tools/bake_sfx.gd')
            Invoke-ProjectGodot @('--headless', '--import')
            Invoke-ProjectGodot @('--headless', '--export-release', 'Windows Desktop', $game)
            Invoke-ProjectGodot @('--headless', '--script', 'res://tools/windows/notices.gd', '--', $dest)
            Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Quickstart.txt') -Destination $dest
            foreach ($file in 'StarfleetDrift.exe', 'StarfleetDrift.pck', 'CREDITS.txt', 'Quickstart.txt') {
                if ((Get-Item -LiteralPath (Join-Path $dest $file)).Length -eq 0) { throw "Empty output: $file" }
            }
            Write-Host "Built $game"
        }
    }
} finally { $env:APPDATA = $previousAppData }
