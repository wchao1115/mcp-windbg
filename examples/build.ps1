# This script needs an MSVC developer environment (cl.exe plus INCLUDE/LIB/Windows SDK).
# If it's not already active, we try to bootstrap it automatically using vswhere + VsDevCmd.

function Initialize-MsvcEnv {
    if ((Get-Command cl.exe -ErrorAction SilentlyContinue) -and $env:INCLUDE) {
        return
    }

    $vswhere = Join-Path ${env:ProgramFiles(x86)} "Microsoft Visual Studio\Installer\vswhere.exe"
    if (-not (Test-Path $vswhere)) {
        throw "vswhere.exe not found at '$vswhere'. Install Visual Studio or Build Tools for Visual Studio."
    }

    $installationPath = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
    if (-not $installationPath) {
        throw "No Visual Studio installation with C++ tools found. Install the 'Desktop development with C++' workload."
    }

    $vsDevCmd = Join-Path $installationPath "Common7\Tools\VsDevCmd.bat"
    if (-not (Test-Path $vsDevCmd)) {
        throw "VsDevCmd.bat not found at '$vsDevCmd'."
    }

    Write-Host "Initializing MSVC environment via $vsDevCmd ..."

        $cmd = 'call "' + $vsDevCmd + '" -no_logo -arch=amd64 -host_arch=amd64 >nul & set'
    cmd.exe /s /c $cmd |
        ForEach-Object {
            if ($_ -match '^(?<name>[^=]+)=(?<value>.*)$') {
                $name = $matches['name']
                $value = $matches['value']
                Set-Item -Path "env:$name" -Value $value
            }
        }

    if (-not (Get-Command cl.exe -ErrorAction SilentlyContinue)) {
        throw "MSVC initialization ran, but cl.exe is still not available."
    }
    if (-not $env:INCLUDE) {
        throw "MSVC initialization ran, but INCLUDE is still empty."
    }
}

$examplesDir = Split-Path -Parent $MyInvocation.MyCommand.Definition

$buildDir = "build"
$outDir = Join-Path $buildDir "out"

Initialize-MsvcEnv

# Ensure output directories exist
New-Item -ItemType Directory -Path $buildDir -Force | Out-Null
New-Item -ItemType Directory -Path $outDir -Force | Out-Null

# Build all .cpp files in examples directory
Get-ChildItem -Path $examplesDir -Filter *.cpp | ForEach-Object {
    $base = $_.BaseName
    $src = $_.FullName
    $obj = Join-Path $buildDir ($base + ".obj")
    $exe = Join-Path $outDir ($base + ".exe")
    Write-Host "Building $src -> $exe ..."
    cl.exe /nologo /Zi /O2 /MT /DNDEBUG /EHsc /Fo:$obj /Fe:$exe $src /link /INCREMENTAL:NO
}
Write-Host "Done."
