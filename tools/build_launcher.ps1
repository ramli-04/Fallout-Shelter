$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$compiler = Join-Path $env:WINDIR 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
if (!(Test-Path -LiteralPath $compiler)) {
    throw 'The Windows .NET Framework 4.x C# compiler is required to build BEFORE  ZERO.exe.'
}

$executable = Join-Path $root 'BEFORE  ZERO.exe'
& $compiler /nologo /target:exe /optimize+ "/out:$executable" (Join-Path $PSScriptRoot 'EssaimLauncher.cs')
if ($LASTEXITCODE -ne 0) { throw 'Failed to compile BEFORE  ZERO.exe.' }
Write-Output $executable
