param([Parameter(Mandatory)][string]$Version)

$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
$bundle = 'build\windows\x64\runner\Release'
foreach ($file in 'Qawaemi.exe', 'flutter_windows.dll', 'pdfium.dll', 'data\app.so', 'data\flutter_assets\assets\templates.json') {
    if (!(Test-Path (Join-Path $bundle $file))) {
        throw "Missing Windows application file: $file"
    }
}

# Ship the matching Microsoft redistributable DLLs beside the executable.
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$visualStudio = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
$runtime = Get-ChildItem "$visualStudio\VC\Redist\MSVC\*\x64\Microsoft.VC*.CRT" -Directory |
    Where-Object { $_.Parent.Parent.Name -match '^\d+\.\d+\.\d+$' } |
    Sort-Object { [version]$_.Parent.Parent.Name } -Descending |
    Select-Object -First 1
if (!$runtime) { throw 'Visual C++ x64 runtime is missing.' }
Copy-Item "$($runtime.FullName)\*.dll" -Destination $bundle

$compiler = "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe"
if (!(Test-Path $compiler)) {
    choco install innosetup --yes --no-progress
    if ($LASTEXITCODE -ne 0) { throw 'Inno Setup installation failed.' }
}
& $compiler /Qp "/DAppVersion=$Version" tool\windows_installer.iss
if ($LASTEXITCODE -ne 0) { throw 'Installer compilation failed.' }
