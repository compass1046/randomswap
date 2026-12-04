#requires -Version 5.1
<#
    Build script for the "randomswap" mod (NeoForge 1.21.1, Minecraft 1.21.1).

    Usage:
        .\build.ps1                                  # compile + package
        .\build.ps1 -Install -ModsDir <mods folder>  # compile + package + install

    Optional parameters:
        -Java      path to javac.exe (default: %JAVA_HOME%\bin\javac.exe, then PATH)
        -Libraries path to the .minecraft "libraries" folder
                   (default: $env:MC_LIBRARIES, then %APPDATA%\.minecraft\libraries)
        -Output    output folder for the jar (default: .\build)

    Notes:
    - Plain javac + manual zip; no Gradle required.
    - The script is ASCII-only on purpose: Windows PowerShell 5.1 reads BOM-less
      scripts as ANSI, so non-ASCII literals would be mangled.
    - Zip entries are written with '/' separators; .NET's CreateFromDirectory
      would emit '\' and NeoForge would not find META-INF/neoforge.mods.toml.
#>
param(
    [switch]$Install,
    [string]$ModsDir,
    [string]$Java,
    [string]$Libraries,
    [string]$Output
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
Add-Type -AssemblyName System.IO.Compression

$root = $PSScriptRoot
if (-not $root) { $root = Split-Path -Parent $MyInvocation.MyCommand.Path }

$srcDir = Join-Path $root 'src\main\java'
$resDir = Join-Path $root 'src\main\resources'
if (-not $Output) { $Output = Join-Path $root 'build' }
$classDir = Join-Path $Output 'classes'
$stageDir = Join-Path $Output 'stage'
$jarName = 'randomswap-1.21.1-1.0.0.jar'
$jarPath = Join-Path $Output $jarName

# ---------------------------------------------------------------- javac
if (-not $Java) {
    if ($env:JAVA_HOME) {
        $candidate = Join-Path $env:JAVA_HOME 'bin\javac.exe'
        if (Test-Path $candidate) { $Java = $candidate }
    }
}
if (-not $Java) {
    $cmd = Get-Command javac -ErrorAction SilentlyContinue
    if ($cmd) { $Java = $cmd.Source }
}
if (-not $Java -or -not (Test-Path $Java)) {
    throw "javac not found. Install JDK 21, or pass -Java <path to javac.exe>, or set JAVA_HOME."
}

# ------------------------------------------------------------ libraries
if (-not $Libraries) {
    if ($env:MC_LIBRARIES) {
        $Libraries = $env:MC_LIBRARIES
    } elseif ($env:APPDATA -and (Test-Path (Join-Path $env:APPDATA '.minecraft\libraries'))) {
        $Libraries = Join-Path $env:APPDATA '.minecraft\libraries'
    } elseif ($env:HOME -and (Test-Path (Join-Path $env:HOME '.minecraft/libraries'))) {
        $Libraries = Join-Path $env:HOME '.minecraft/libraries'
    }
}
if (-not $Libraries -or -not (Test-Path $Libraries)) {
    throw "Minecraft libraries folder not found. Pass -Libraries <path to .minecraft/libraries> or set MC_LIBRARIES."
}

# Compile classpath: NeoForge 21.1.268 / Minecraft 1.21.1 dev jars.
# Keep the versions in sync with your local NeoForge installation.
$cpJars = @(
    'net/neoforged/neoforge/21.1.268/neoforge-21.1.268-client.jar',
    'net/minecraft/client/1.21.1-20240808.144430/client-1.21.1-20240808.144430-srg.jar',
    'net/neoforged/neoforge/21.1.268/neoforge-21.1.268-universal.jar',
    'net/neoforged/fancymodloader/loader/4.0.45/loader-4.0.45.jar',
    'net/neoforged/bus/8.0.2/bus-8.0.2.jar',
    'net/fabricmc/sponge-mixin/0.16.4+mixin.0.8.7/sponge-mixin-0.16.4+mixin.0.8.7.jar',
    'org/slf4j/slf4j-api/2.0.16/slf4j-api-2.0.16.jar',
    'net/neoforged/mergetool/2.0.0/mergetool-2.0.0-api.jar',
    'com/mojang/authlib/6.0.54/authlib-6.0.54.jar',
    'com/mojang/brigadier/1.3.10/brigadier-1.3.10.jar',
    'com/mojang/datafixerupper/8.0.16/datafixerupper-8.0.16.jar',
    'io/netty/netty-buffer/4.1.97.Final/netty-buffer-4.1.97.Final.jar',
    'io/netty/netty-common/4.1.97.Final/netty-common-4.1.97.Final.jar',
    'org/lwjgl/lwjgl/3.3.3/lwjgl-3.3.3.jar',
    'org/lwjgl/lwjgl-glfw/3.3.3/lwjgl-glfw-3.3.3.jar'
)
$cp = ($cpJars | ForEach-Object { Join-Path $Libraries ($_ -replace '/', '\') }) -join ';'
foreach ($jar in ($cp -split ';')) {
    if (-not (Test-Path $jar)) { throw "missing classpath jar: $jar" }
}

# -------------------------------------------------------------- compile
New-Item -ItemType Directory -Path $classDir -Force | Out-Null
$sources = Get-ChildItem $srcDir -Recurse -Filter *.java | ForEach-Object { $_.FullName }
Write-Output "compiling $($sources.Count) sources"
& $Java --release 21 -encoding UTF-8 -proc:none -nowarn -cp $cp -d $classDir @sources
if ($LASTEXITCODE -ne 0) { throw "javac failed with exit code $LASTEXITCODE" }

# --------------------------------------------------------------- package
New-Item -ItemType Directory -Path $stageDir -Force | Out-Null
Copy-Item (Join-Path $classDir '*') $stageDir -Recurse -Force
Copy-Item (Join-Path $resDir '*') $stageDir -Recurse -Force

$tmpJar = Join-Path $Output 'tmp-package.jar'
# FileMode.Create truncates an existing file; ZipFile::Open($p,'Create') throws if it exists.
$fs = [System.IO.File]::Open($tmpJar, [System.IO.FileMode]::Create)
$zip = New-Object System.IO.Compression.ZipArchive($fs, [System.IO.Compression.ZipArchiveMode]::Create)
try {
    Get-ChildItem $stageDir -Recurse -File | ForEach-Object {
        $rel = $_.FullName.Substring($stageDir.Length + 1).Replace('\', '/')
        [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
            $zip, $_.FullName, $rel, [System.IO.Compression.CompressionLevel]::Optimal) | Out-Null
    }
} finally {
    $zip.Dispose()
    $fs.Dispose()
}
Copy-Item $tmpJar $jarPath -Force
Write-Output ("built " + $jarPath + " (" + [math]::Round((Get-Item $jarPath).Length / 1KB, 1) + " KB)")

# --------------------------------------------------------------- install
if ($Install) {
    # Which instance to install into is never guessed: pass -ModsDir, or run the
    # script from the target version's mods folder.
    if ($ModsDir) {
        $target = $ModsDir
    } else {
        $cwd = (Get-Location).Path
        if ((Split-Path -Leaf $cwd) -ne 'mods') {
            throw "pass -ModsDir <path to the mods folder>, or run from that folder (current dir: $cwd)"
        }
        $target = $cwd
    }
    if (-not (Test-Path $target)) { throw "mods dir does not exist: $target" }
    Copy-Item $jarPath (Join-Path $target $jarName) -Force
    Write-Output ("installed to " + (Join-Path $target $jarName))
}