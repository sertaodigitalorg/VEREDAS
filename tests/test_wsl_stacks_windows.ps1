$ErrorActionPreference = 'Stop'
$root = Join-Path ([IO.Path]::GetTempPath()) ("veredas issue9 " + [guid]::NewGuid())
$scripts = Join-Path $root 'scripts'
$bin = Join-Path $root 'fake bin'
$trace = Join-Path $root 'trace.txt'
$environmentFile = Join-Path $root 'bash-env.sh'
$stacks = @('VEREDAS-Core', 'VEREDAS-Edge', 'VEREDAS-PWA')
$variables = @('WSLENV', 'BASH_ENV', 'TEST_BIN', 'TEST_TRACE', 'TEST_FAIL')
$previous = @{}
foreach ($name in $variables) {
  $previous[$name] = [Environment]::GetEnvironmentVariable($name, 'Process')
}

try {
  New-Item -ItemType Directory -Path $scripts, $bin | Out-Null
  Copy-Item (Join-Path $PSScriptRoot '..\scripts\wsl-stacks.ps1') $scripts
  Copy-Item (Join-Path $PSScriptRoot '..\scripts\wsl-stacks.sh') $scripts
  foreach ($name in $stacks) {
    $stack = Join-Path $root $name
    New-Item -ItemType Directory -Path $stack | Out-Null
    [IO.File]::WriteAllText((Join-Path $stack 'docker-compose.yml'), "services: {}`n")
  }
  $docker = Join-Path $bin 'docker'
  [IO.File]::WriteAllText($docker, "#!/bin/sh`nprintf '%s|%s\n' `"`${PWD##*/}`" `"`$*`" >> `"`$TEST_TRACE`"`n[ `"`${TEST_FAIL:-0}`" != 1 ]`n")
  [IO.File]::WriteAllText($environmentFile, "export PATH=`"`$TEST_BIN`:`$PATH`"`n")
  $env:WSLENV = 'BASH_ENV/p:TEST_BIN/p:TEST_TRACE/p:TEST_FAIL'
  $env:BASH_ENV = $environmentFile
  $env:TEST_BIN = $bin
  $env:TEST_TRACE = $trace
  $env:TEST_FAIL = '0'

  $wslBin = & wsl.exe -d Ubuntu --exec wslpath -a -u ($bin.Replace('\', '/'))
  if ($LASTEXITCODE -ne 0) { throw 'WSL path conversion failed' }
  & wsl.exe -d Ubuntu --exec chmod +x "$wslBin/docker"
  if ($LASTEXITCODE -ne 0) { throw 'Unable to prepare fake docker' }

  $wrapper = Join-Path $scripts 'wsl-stacks.ps1'
  & powershell.exe -NoProfile -File $wrapper status
  if ($LASTEXITCODE -ne 0) { throw 'PowerShell wrapper failed' }
  $calls = @(Get-Content -LiteralPath $trace)
  $expected = @('VEREDAS-Core|compose ps -a', 'VEREDAS-Edge|compose ps -a', 'VEREDAS-PWA|compose ps -a')
  if (($calls -join "`n") -ne ($expected -join "`n")) { throw "Unexpected calls: $calls" }

  $env:TEST_FAIL = '1'
  & powershell.exe -NoProfile -File $wrapper status
  if ($LASTEXITCODE -eq 0) { throw 'PowerShell wrapper swallowed the stack failure' }
  Write-Output 'PowerShell WSL wrapper: 2 checks passed.'
}
finally {
  foreach ($name in $variables) {
    [Environment]::SetEnvironmentVariable($name, $previous[$name], 'Process')
  }
  foreach ($name in $stacks) {
    $stack = Join-Path $root $name
    $compose = Join-Path $stack 'docker-compose.yml'
    if (Test-Path -LiteralPath $compose) { Remove-Item -LiteralPath $compose }
    if (Test-Path -LiteralPath $stack) { Remove-Item -LiteralPath $stack }
  }
  foreach ($file in @($docker, $environmentFile, $trace, (Join-Path $scripts 'wsl-stacks.ps1'), (Join-Path $scripts 'wsl-stacks.sh'))) {
    if ($file -and (Test-Path -LiteralPath $file)) { Remove-Item -LiteralPath $file }
  }
  foreach ($dir in @($bin, $scripts, $root)) {
    if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir }
  }
}
