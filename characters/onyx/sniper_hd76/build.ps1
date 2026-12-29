# Builds the three Onyx (sniper) game sheets and writes them over characters\walk, characters\battle and characters\classes.
# Run from the project folder: powershell -ExecutionPolicy Bypass -File characters/onyx/sniper_hd76/build.ps1 [-Out <other folder>]
param([string]$Out=(Split-Path (Split-Path $PSScriptRoot)))
$ErrorActionPreference='Stop'
$Out=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Out)
foreach($d in 'walk','battle','classes'){ New-Item -ItemType Directory -Force "$Out\$d" | Out-Null }
Add-Type -AssemblyName System.Drawing
Add-Type -Path "$PSScriptRoot\onyx.cs","$PSScriptRoot\battle.cs","$PSScriptRoot\field.cs","$PSScriptRoot\sheets.cs" -ReferencedAssemblies System.Drawing,System.Core
[Sheets]::Make("$PSScriptRoot\design.png",$Out)
