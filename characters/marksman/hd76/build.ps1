# Builds the three Marksman game sheets and writes them over characters\walk, characters\battle and characters\classes.
# Run from the project folder: powershell -ExecutionPolicy Bypass -File characters/marksman/hd76/build.ps1 [-Out <other folder>]
param([string]$Out=(Split-Path (Split-Path $PSScriptRoot)))
$ErrorActionPreference='Stop'; $h=$PSScriptRoot
$Out=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Out)
foreach($d in 'walk','battle','classes'){ New-Item -ItemType Directory -Force "$Out\$d" | Out-Null }
Add-Type -Path "$h\marksman.cs","$h\extra.cs","$h\battle.cs","$h\field.cs","$h\sheets.cs" -ReferencedAssemblies System.Drawing,System.IO.Compression,System.IO.Compression.FileSystem,System.Core
[Marks]::Init($h); [Marks]::Sheets($Out)
