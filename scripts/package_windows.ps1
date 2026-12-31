param(
    [Parameter(Mandatory)][string]$BundleDirectory,
    [Parameter(Mandatory)][string]$OutputExe,
    [Parameter(Mandatory)][string]$Version
)

$ErrorActionPreference = 'Stop'
$bundle = (Resolve-Path -LiteralPath $BundleDirectory).Path
$output = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputExe)
$nsis = @("${env:ProgramFiles(x86)}/NSIS/makensis.exe", "$env:ProgramFiles/NSIS/makensis.exe") |
    Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (!$nsis) { throw 'NSIS was not found.' }

$vswhere = "${env:ProgramFiles(x86)}/Microsoft Visual Studio/Installer/vswhere.exe"
$visualStudio = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (!$visualStudio) { throw 'The MSVC desktop build tools were not found.' }
$runtime = Get-ChildItem -Path "$visualStudio/VC/Redist/MSVC/*/x64/Microsoft.VC*.CRT" -Directory |
    Where-Object { $_.Parent.Parent.Name -match '^\d+(\.\d+)+$' } |
    Sort-Object { [version]$_.Parent.Parent.Name } -Descending | Select-Object -First 1
if (!$runtime) { throw 'The x64 MSVC app-local runtime was not found.' }
foreach ($file in 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll') {
    Copy-Item -LiteralPath (Join-Path $runtime.FullName $file) -Destination $bundle
}

$uninstallerPaths = New-TemporaryFile
try {
    $entries = Get-ChildItem -LiteralPath $bundle -Recurse | Sort-Object { $_.FullName.Length } -Descending
    $commands = foreach ($entry in $entries) {
        $relative = $entry.FullName.Substring($bundle.Length + 1)
        if ($relative -notmatch '^[a-zA-Z0-9_.+\\ -]+$') {
            throw "Unsupported name in Windows bundle: $relative"
        }
        $command = if ($entry.PSIsContainer) { 'RMDir' } else { 'Delete' }
        '{0} "$INSTDIR\{1}"' -f $command, $relative
    }
    Set-Content -LiteralPath $uninstallerPaths.FullName -Value $commands -Encoding ascii
    New-Item -ItemType Directory -Force (Split-Path -Parent $output) | Out-Null
    & $nsis "/DBUNDLE_DIR=$bundle" "/DOUTPUT_EXE=$output" "/DBUILD_VERSION=$Version" `
        "/DUNINSTALL_FILES=$($uninstallerPaths.FullName)" "$PSScriptRoot/flight-app.nsi"
    if ($LASTEXITCODE -ne 0) { throw "NSIS failed with exit code $LASTEXITCODE." }
} finally {
    Remove-Item -LiteralPath $uninstallerPaths.FullName
}
