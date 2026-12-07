# Instala o organizador para o usuario atual. Nao precisa de administrador.
param(
  [string]$TaskName   = 'Organizar Downloads',
  [string]$InstallDir = (Join-Path $env:LOCALAPPDATA 'OrganizadorDownloads'),
  [string]$Path       # pasta a organizar; padrao: Downloads
)
$ErrorActionPreference = 'Stop'

if($Path){ $Path = (Resolve-Path -LiteralPath $Path).ProviderPath }

New-Item -ItemType Directory -Force $InstallDir | Out-Null
$target = Join-Path $InstallDir 'Organize-Downloads.ps1'
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Organize-Downloads.ps1') -Destination $target -Force

$arguments = '-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "{0}"' -f $target
# uma barra final precisa ser dobrada para nao escapar a aspa
if($Path){ $arguments += ' -Path "{0}"' -f ($Path -replace '\\$','\\') }

$user      = [Security.Principal.WindowsIdentity]::GetCurrent().Name
$action    = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument $arguments
$trigger   = New-ScheduledTaskTrigger -AtLogOn -User $user
$principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited
$settings  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
  -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1) `
  -MultipleInstances IgnoreNew -Hidden

if(Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue){ Stop-ScheduledTask -TaskName $TaskName }
Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force | Out-Null
Start-ScheduledTask -TaskName $TaskName

"Instalado. Tarefa '$TaskName' em execucao. Registro: $(Join-Path $InstallDir 'organizer.log')"
