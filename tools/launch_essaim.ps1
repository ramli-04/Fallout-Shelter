param(
    [string]$GodotExe = $env:GODOT_EXE,
    [switch]$Gpu = $true,
    [switch]$Kafka
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

function Invoke-Checked([string]$Executable, [string[]]$Arguments) {
    & $Executable @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Executable $($Arguments -join ' ') failed (exit $LASTEXITCODE)." }
}

function Wait-Ready([string]$Name, [int]$Seconds, [scriptblock]$Probe) {
    $deadline = (Get-Date).AddSeconds($Seconds)
    do {
        if (& $Probe) { return }
        Start-Sleep -Seconds 2
    } while ((Get-Date) -lt $deadline)
    throw "$Name did not become ready within $Seconds seconds."
}

function Get-DockerEngine {
    # Docker writes diagnostic text to stderr while Desktop is starting.
    $ErrorActionPreference = 'Continue'
    & $docker info --format '{{.OSType}}' 2>$null
}

function Get-Health([string]$Uri) {
    try { Invoke-RestMethod -Uri $Uri -TimeoutSec 3 }
    catch { $null }
}

function Initialize-LocalPython {
    $localPython = Join-Path $root '.venv/Scripts/python.exe'
    if (!(Test-Path -LiteralPath $localPython)) {
        Write-Host 'Setting up local Python for map and population generation...'
        $pyLauncher = Get-Command py.exe -ErrorAction SilentlyContinue
        if ($pyLauncher) {
            Invoke-Checked $pyLauncher.Source @('-3.12', '-m', 'venv', '.venv')
        } else {
            $python = (Get-Command python.exe -ErrorAction Stop).Source
            Invoke-Checked $python @('-m', 'venv', '.venv')
        }
    }
    New-Item -ItemType File -Path (Join-Path $root '.venv/.gdignore') -Force | Out-Null
    $requirements = Get-FileHash -LiteralPath 'ai_service/requirements.txt'
    $stamp = Join-Path $root '.venv/requirements.sha256'
    if (!(Test-Path -LiteralPath $stamp) -or (Get-Content -LiteralPath $stamp -Raw).Trim() -ne $requirements.Hash) {
        Invoke-Checked $localPython @('-m', 'pip', 'install', '-r', 'ai_service/requirements.txt')
        Set-Content -LiteralPath $stamp -Value $requirements.Hash
    }
}

Push-Location $root
try {
    if (!$GodotExe) {
        $command = Get-Command godot.exe, godot4.exe -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($command) { $GodotExe = $command.Source }
        else {
            $GodotExe = Get-ChildItem -LiteralPath (Join-Path $env:USERPROFILE 'Downloads/godot') `
                -Filter 'Godot_v4*-stable_win64.exe' -File -ErrorAction SilentlyContinue |
                Sort-Object LastWriteTime -Descending | Select-Object -First 1 -ExpandProperty FullName
        }
    }
    if (!$GodotExe -or !(Test-Path -LiteralPath $GodotExe -PathType Leaf)) {
        throw 'Godot 4 was not found. Set GODOT_EXE or pass -GodotExe with the path to Godot.exe.'
    }
    $GodotExe = (Resolve-Path -LiteralPath $GodotExe).Path
    $docker  = (Get-Command docker.exe -ErrorAction Stop).Source
    Initialize-LocalPython
    $compose = @('compose', '-f', 'compose.yaml')
    if ($Gpu) { $compose += @('-f', 'compose.gpu.yaml') }
    if ($Kafka) { $compose += @('-f', 'compose.kafka.yaml') }

    $engine = Get-DockerEngine
    if (!$engine) {
        Write-Host 'Starting Docker Desktop...'
        if (!(Get-Process -Name 'Docker Desktop' -ErrorAction SilentlyContinue)) {
            $desktop = Join-Path $env:ProgramFiles 'Docker/Docker/Docker Desktop.exe'
            Start-Process -FilePath $desktop -WindowStyle Hidden
        }
        Wait-Ready 'Docker Desktop' 120 { Get-DockerEngine }
        $engine = Get-DockerEngine
    }
    if ($engine -ne 'linux') { throw 'Switch Docker Desktop to Linux containers and reopen BEFORE  ZERO.exe.' }

    Write-Host 'Starting Ollama...'
    Invoke-Checked $docker ($compose + @('up', '-d', '--wait', '--wait-timeout', '150', 'ollama'))
    $groups = Get-Content -LiteralPath 'config/llm_groups.json' -Raw | ConvertFrom-Json
    $models = $groups.PSObject.Properties.Value |
        Where-Object { $_.provider -eq 'ollama' } | Select-Object -ExpandProperty model -Unique
    $installed = Invoke-Checked $docker ($compose + @('exec', '-T', 'ollama', 'ollama', 'list')) |
        ForEach-Object { ($_ -split '\s+')[0] }
    foreach ($model in $models) {
        if ($model -notin $installed) {
            Write-Host "Downloading $model..."
            Invoke-Checked $docker ($compose + @('exec', '-T', 'ollama', 'ollama', 'pull', $model))
        }
    }

    Write-Host 'Building and starting the AI service...'
    $services = @('ai-service')
    if ($Kafka) { $services += 'kafka' }
    Invoke-Checked $docker ($compose + @('up', '-d', '--build', '--wait', '--wait-timeout', '150') + $services)
    Wait-Ready 'AI service' 90 {
        $health = Get-Health 'http://127.0.0.1:8765/health'
        $health.status -eq 'CONNECTED' -and (!$Kafka -or $health.kafka -eq 'CONNECTED')
    }

    Write-Host 'Starting OpenJev traffic AI...'
    $toolRoot = New-Item -ItemType Directory -Path (Join-Path $root '.tools') -Force
    New-Item -ItemType File -Path (Join-Path $toolRoot.FullName '.gdignore') -Force | Out-Null
    $openjevConfig = Get-Content -LiteralPath 'config/openjev.json' -Raw | ConvertFrom-Json
    $openjevEndpoint = [Uri]$openjevConfig.endpoint
    $openjevHealth = $openjevEndpoint.GetLeftPart([System.UriPartial]::Authority) + '/health'
    if ((Get-Health $openjevHealth).status -ne 'ok') {
        $openjev = Join-Path $PSScriptRoot 'openjev.ps1'
        if (!(Test-Path -LiteralPath '.tools/openjev/venv/Scripts/python.exe')) { & $openjev install }
        if (!(Test-Path -LiteralPath '.tools/openjev/checkpoint/model.safetensors')) { & $openjev download }
        & $openjev start
        try { Wait-Ready 'OpenJev' 300 { (Get-Health $openjevHealth).status -eq 'ok' } }
        catch { throw "$($_.Exception.Message) See .tools/openjev/server-error.log." }
    }

    Write-Host 'Importing Godot assets...'
    $import = Start-Process -FilePath $GodotExe -ArgumentList '--headless', '--import' `
        -WorkingDirectory $root -WindowStyle Hidden -PassThru -Wait
    if ($import.ExitCode -ne 0) { throw "Godot import failed (exit $($import.ExitCode))." }

    Write-Host 'Opening BEFORE  ZERO...'
    Start-Process -FilePath $GodotExe -WorkingDirectory $root
}
catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 1
}
finally { Pop-Location }
