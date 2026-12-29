# Builds a character from a turnaround picture. Commands: prepare | trace | look | build | verify | board   (see SKILL.md)
param([Parameter(Mandatory=$true)][ValidateSet('prepare','trace','look','build','verify','board')][string]$Do,
      [Parameter(Mandatory=$true)][string]$Name, [Parameter(Mandatory=$true)][string]$Dir, [string]$Image, [string]$Pixelorama)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
Add-Type -Path "$PSScriptRoot\cutout.cs" -ReferencedAssemblies System.Drawing, System.IO.Compression, System.IO.Compression.FileSystem, System.Core
$Dir=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Dir); New-Item -ItemType Directory -Force $Dir | Out-Null
$pic="$Dir\design.png"; $txt="$Dir\$Name.txt"; $tpl="$PSScriptRoot\pxo_template.json"; $ex=Join-Path (Split-Path $PSScriptRoot) 'examples\onyx\onyx.txt'

function New-Board($sheet,$cols,$cells,$per,$path){
  $z=2; $i=New-Object Drawing.Bitmap $sheet; $rows=[Math]::Ceiling($cells.Count/$per); $v=New-Object Drawing.Bitmap ([int](124*$z*$per)),([int](92*$z*$rows)); $g=[Drawing.Graphics]::FromImage($v)
  $g.Clear([Drawing.Color]::FromArgb(110,120,135)); $g.InterpolationMode='NearestNeighbor'; $g.PixelOffsetMode='Half'; $n=0
  foreach($k in $cells){ $r=New-Object Drawing.Rectangle ([int](($n%$per)*124*$z)),([int]([Math]::Floor($n/$per)*92*$z)),([int](124*$z)),([int](92*$z)); $g.DrawImage($i,$r,(($k%$cols)*192+58),([Math]::Floor($k/$cols)*160+40),124,92,'Pixel'); $n++ }
  $v.Save($path); $g.Dispose(); $v.Dispose(); $i.Dispose() }

switch($Do){
  'prepare' {
    if(-not $Image){ throw 'prepare needs -Image' }; if(Test-Path $txt){ throw "$txt already exists; prepare would replace the outlines" }
    $raw="$Dir\_raw.png"; Add-Type -AssemblyName PresentationCore,WindowsBase   # also reads .webp and .jpg
    $fs=[IO.File]::OpenRead((Resolve-Path $Image).ProviderPath); try{ $d=[Windows.Media.Imaging.BitmapDecoder]::Create($fs,'PreservePixelFormat','OnLoad'); $e=New-Object Windows.Media.Imaging.PngBitmapEncoder; $e.Frames.Add($d.Frames[0]); $w=[IO.File]::Create($raw); $e.Save($w); $w.Close() } finally { $fs.Close() }
    $msg=[Cutout]::Prepare($raw,$pic); [IO.File]::Delete($raw); $msg; if($msg -like 'found*'){ exit 1 }
    [Cutout]::Guess($ex,$pic,$txt); [Cutout]::Trace($txt,$pic,"$Dir\trace"); "wrote $txt and $Dir\trace\*.png" }
  'trace' { [Cutout]::Trace($txt,$pic,"$Dir\trace"); "wrote $Dir\trace\*.png" }
  { $_ -in 'look','build' } {
    [Cutout]::Run($Dir,$Name,$txt,$pic,$tpl,($Do -eq 'build'))
    New-Board "$Dir\${Name}_battle_sheet.png" 12 (0,4,8,11,14,20,22,26,28,29,30,34,37,40,41,42,44,48,51,55,56,57,62,64,66,70,71,73,75,78,79,81,84,87,90,93,96,98,100,102,107,108,112,118,120,123,126,128,133) 7 "$Dir\preview_battle.png"
    $c=@(); foreach($q in 0..7){ foreach($f in 0,8,12,23,40,46,60,71){ $c+=$q*72+$f } }; New-Board "$Dir\${Name}_8dir_sheet.png" 36 $c 8 "$Dir\preview_8dir.png" }
  'board' { # board piece: rows down left right up; columns idle 4, walk 6, strike 4; same height on the board as the 55 px sheets
    $i=New-Object Drawing.Bitmap "$Dir\${Name}_8dir_sheet.png"; $v=New-Object Drawing.Bitmap 1204,344; $g=[Drawing.Graphics]::FromImage($v); $g.InterpolationMode='NearestNeighbor'; $g.PixelOffsetMode='Half'; $row=0
    foreach($d in 0,6,2,4){ $col=0; foreach($f in 0,2,4,6,8,10,12,14,16,18,36,39,42,44){ $k=$d*72+$f; $r=New-Object Drawing.Rectangle ([int]($col*86)),([int]($row*86)),86,86; $g.DrawImage($i,$r,(($k%36)*192+53),([Math]::Floor($k/36)*160+47),86,86,'Pixel'); $col++ }; $row++ }
    $g.Dispose(); $v.Save("$Dir\${Name}_sheet.png"); $v.Dispose(); $i.Dispose(); "wrote $Dir\${Name}_sheet.png" }
  'verify' {
    if(-not $Pixelorama){ throw 'verify needs -Pixelorama <path to Pixelorama.exe>' }
    Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition 'using System.Drawing; using System.Drawing.Imaging; public static class PxCmp { static int[] G(string f,out int w){ using(var a=new Bitmap(f)){ w=a.Width; var d=a.LockBits(new Rectangle(0,0,a.Width,a.Height),ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb); var r=new int[a.Width*a.Height]; System.Runtime.InteropServices.Marshal.Copy(d.Scan0,r,0,r.Length); a.UnlockBits(d); return r; } } public static string Go(string s,string t,int c,int off){ int wa,wb; var a=G(s,out wa); var b=G(t,out wb); int n=wa/192,bad=0; for(int i=0;i<n;i++){int k=i+off; for(int y=0;y<160;y++)for(int x=0;x<192;x++){int p=a[y*wa+i*192+x],q=b[(k/c*160+y)*wb+k%c*192+x]; if((p>>24)!=(q>>24)||((p>>24)!=0&&p!=q))bad++;}} return "frames="+n+" diff="+bad; } }'
    $tmp=Join-Path ([IO.Path]::GetTempPath()) "cutout_$PID"; New-Item -ItemType Directory $tmp | Out-Null; $k=0
    # Each run gets its own empty profile: runs that share the real one overwrite your shortcuts, settings and backups
    $real=$env:APPDATA; try { $jobs=foreach($n in 'S','SE','E','NE','N','NW','W','SW','battle'){ $src=if($n -eq 'battle'){"$Dir\${Name}_battle.pxo"}else{"$Dir\8dir\${Name}_$n.pxo"}; $env:APPDATA="$tmp\profile_$n"; New-Item -ItemType Directory $env:APPDATA | Out-Null; $p=Start-Process $Pixelorama -ArgumentList '--headless','--quit','--','--export','--spritesheet','--output',"`"$tmp\$n.png`"","`"$src`"" -PassThru -WindowStyle Hidden -RedirectStandardOutput "$tmp\$n.log" -RedirectStandardError "$tmp\$n.err"; @{n=$n;p=$p;out="$tmp\$n.png"} } } finally { $env:APPDATA=$real }
    # --quit closes Pixelorama after the export; after 60 seconds stop only the processes started here
    $sw=[Diagnostics.Stopwatch]::StartNew(); while($sw.Elapsed.TotalSeconds -lt 60 -and ($jobs|Where-Object{-not $_.p.HasExited})){ Start-Sleep -Milliseconds 400 }
    foreach($j in $jobs){ if(-not $j.p.HasExited){ Stop-Process -Id $j.p.Id; $j.p.WaitForExit() }; $r=if(-not (Test-Path $j.out)){'no export'}elseif($j.n -eq 'battle'){[PxCmp]::Go($j.out,"$Dir\${Name}_battle_sheet.png",12,0)}else{[PxCmp]::Go($j.out,"$Dir\${Name}_8dir_sheet.png",36,$k*72)}; "$($j.n): $r"; $k++ }
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
}