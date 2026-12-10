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

# powershell.exe -WindowStyle Hidden ainda pisca uma janela ao iniciar. Um lancador .vbs (wscript)
# roda o PowerShell com janela oculta (estilo 0) e espera ele terminar (True), assim a tarefa
# continua "em execucao" e o IgnoreNew impede instancias duplicadas.
$launcher = Join-Path $InstallDir 'Organize-Downloads.vbs'
$psArgs = '-NoProfile -ExecutionPolicy Bypass -File "{0}"' -f $target
# uma barra final precisa ser dobrada para nao escapar a aspa
if($Path){ $psArgs += ' -Path "{0}"' -f ($Path -replace '\\$','\\') }
$vbsCmd = 'powershell.exe ' + $psArgs.Replace('"','""')
Set-Content -LiteralPath $launcher -Encoding Unicode -Value @(
  'CreateObject("WScript.Shell").Run "' + $vbsCmd + '", 0, True'
)
$arguments = '//B //Nologo "{0}"' -f $launcher

$user      = [Security.Principal.WindowsIdentity]::GetCurrent().Name
$action    = New-ScheduledTaskAction -Execute 'wscript.exe' -Argument $arguments
# no logon, e a cada 5 min como rede de seguranca: se o processo morrer (logoff, kill, travamento)
# a tarefa o reinicia sozinha; MultipleInstances IgnoreNew evita duplicar quando ja esta rodando
$trigger   = @(
  (New-ScheduledTaskTrigger -AtLogOn -User $user),
  (New-ScheduledTaskTrigger -Once -At (Get-Date) -RepetitionInterval (New-TimeSpan -Minutes 5) -RepetitionDuration (New-TimeSpan -Days 3650))
)
$principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited
$settings  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
  -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1) `
  -MultipleInstances IgnoreNew -Hidden

if(Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue){ Stop-ScheduledTask -TaskName $TaskName }
Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force | Out-Null
Start-ScheduledTask -TaskName $TaskName

"Instalado. Tarefa '$TaskName' em execucao. Registro: $(Join-Path $InstallDir 'organizer.log')"
