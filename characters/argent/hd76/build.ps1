# Builds idle_walk_sheet.png, <name>_8dir_sheet.png, <name>_battle_sheet.png, the .pxo files and gif/. Same frame order as Onyx.
param([string]$Name='argent')
$ErrorActionPreference='Stop'; Add-Type -AssemblyName System.Drawing; $here=$PSScriptRoot
$root=Split-Path (Split-Path (Split-Path $here)); $sk="$root\.claude\skills\pixel-character-hd\scripts"   # only its GIF and .pxo writers are used
Add-Type -Path "$here\still.cs","$here\anim.cs","$here\battle.cs","$here\side.cs","$here\turn.cs","$sk\cutout.cs" -ReferencedAssemblies System.Drawing,System.Core,System.IO.Compression,System.IO.Compression.FileSystem
[Still]::BuildAll("$here\design_original.png","$here\still_patch.txt",$here,$Name,"$sk\pxo_template.json")
