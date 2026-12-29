# Embedded entry point. All arguments are provided by the native helper.
param([string]$ImageDirectory,[string]$InstallRoot,[string]$ExpectedState,[string]$ExpectedVersion)
$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
if ($PSVersionTable.PSVersion.Major -eq 5) {
    foreach ($module in 'Microsoft.PowerShell.Utility','CimCmdlets','ScheduledTasks') {
        Import-Module (Join-Path $PSHOME ('Modules\'+$module+'\'+$module+'.psd1')) -Scope Local -ErrorAction Stop
    }
}
# <module-constants>
# <$CommonCode>
# <$NestedCode>
# <$GameBody>
. ([scriptblock]::Create($CommonCode))
$GameFile=Join-Path $P3Root 'game.json'
$GameFlag=Join-Path $P3Root 'game-off.flag'
function Get-SignBlock {
    $banner=@'
# <signature>
'@
    return @($banner -split "\r?\n")
}
# <module-functions>
Sync-BoostGameModule $ExpectedState $ExpectedVersion
