param([Parameter(Mandatory)][string]$Version)

$ErrorActionPreference = 'Stop'
$setup = "build\installer\Qawaemi-v$Version-Windows-x64-Setup.exe"
$target = Join-Path $env:RUNNER_TEMP 'Qawaemi Smoke Test'
$process = Start-Process -FilePath $setup -ArgumentList "/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /DIR=""$target""" -Wait -PassThru
if ($process.ExitCode -ne 0) { throw "Setup failed: $($process.ExitCode)" }

$app = Start-Process -FilePath "$target\Qawaemi.exe" -WorkingDirectory $target -PassThru
$database = Join-Path $env:APPDATA 'Qawaemi\Qawaemi\exam_lists.db'
try {
    for ($attempt = 0; $attempt -lt 45; $attempt++) {
        Start-Sleep -Seconds 1
        $app.Refresh()
        if ($app.HasExited) { throw "App exited during startup: $($app.ExitCode)" }
        if ($app.MainWindowHandle -and (Test-Path $database) -and (Get-Item $database).Length -gt 0) {
            Write-Host 'Installed application opened its window and initialized SQLite.'
            return
        }
    }
    throw 'The installed app did not open a window and initialize its database.'
} finally {
    if (!$app.HasExited) {
        $null = $app.CloseMainWindow()
        if (!$app.WaitForExit(5000)) { $app.Kill() }
    }
}
