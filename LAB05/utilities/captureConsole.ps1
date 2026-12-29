# Only capture the dedicated MATLAB process and its MATLAB child window.
$ErrorActionPreference='Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
$env:TEMP="$pwd\cache"
$env:TMP=$env:TEMP
Add-Type -AssemblyName System.Drawing
Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class LabWindow {
 [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint flags);
 [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h,out Rect r);
 [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h,ref Point p);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern IntPtr WindowFromPoint(Point p);
 [DllImport("user32.dll")] public static extern IntPtr GetAncestor(IntPtr h,uint flags);
 public struct Point {public int x,y;}
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h,int n);
 [DllImport("user32.dll")] public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr n);
 public struct Rect {public int left,top,right,bottom;}
}
"@
$tag=[guid]::NewGuid().ToString('N')
[void][LabWindow]::SetThreadDpiAwarenessContext([IntPtr](-4))
$env:MATLAB_PREFDIR="$pwd\cache\prefs$tag"
New-Item -ItemType Directory $env:MATLAB_PREFDIR|Out-Null
$code="try,addpath('utilities','agents');for k=1:3,clc;pause(0.8);consoleEvidence(k);drawnow;pause(1);fclose(fopen(sprintf('cache/$tag%d.ready',k),'w'));pause(12);end;catch er,disp(er.message);end;exit"
$p=Start-Process -FilePath (Get-Command matlab).Source -ArgumentList "-nosplash -nodesktop -r `"$code`"" -WorkingDirectory $pwd -PassThru
for($k=1;$k -le 3;$k++){
 $until=(Get-Date).AddSeconds(110)
 while (!(Test-Path "cache/$tag$k.ready") -and (Get-Date) -lt $until){Start-Sleep -Milliseconds 500}
 if (!(Test-Path "cache/$tag$k.ready")){Write-Output 'No MATLAB ready marker';break}
 Start-Sleep -Seconds 1

 $new=Get-CimInstance Win32_Process -Filter "Name='MATLAB.exe'" | Where-Object { $_.CommandLine -like "*$tag*" -or $_.ParentProcessId -eq $p.Id }
 $grand=Get-CimInstance Win32_Process -Filter "Name='MATLAB.exe'"|Where-Object {$_.ParentProcessId -in $new.ProcessId}
 $q=Get-Process MATLAB|Where-Object {($_.Id -in $grand.ProcessId -or $_.Id -in $new.ProcessId -or $_.Id -eq $p.Id) -and $_.MainWindowTitle -eq "MATLAB Command Window"}|Select-Object -First 1
 Write-Output "launcher $($p.Id) child $($new.ProcessId) active $($q.Id)"
 if(!$q){Write-Output 'No dedicated Command Window handle';continue}
 [void][LabWindow]::ShowWindow($q.MainWindowHandle,3)
 Start-Sleep -Milliseconds 500
 $r=New-Object LabWindow+Rect
 [void][LabWindow]::GetClientRect($q.MainWindowHandle,[ref]$r)
 $bitmap=[Drawing.Bitmap]::new([math]::Min(1060,$r.right-20),[math]::Min(420,$r.bottom-20))
 $g=[Drawing.Graphics]::FromImage($bitmap)

 $h=$q.MainWindowHandle
 [void][LabWindow]::SetForegroundWindow($h)
 Start-Sleep -Seconds 4
 [void][LabWindow]::SetForegroundWindow($h)
 $pt=New-Object LabWindow+Point
 [void][LabWindow]::ClientToScreen($h,[ref]$pt)
 $ok=[LabWindow]::GetForegroundWindow() -eq $h
 $p2=New-Object LabWindow+Point
 for($x=2;$x -lt $bitmap.Width;$x+=24){for($y=2;$y -lt $bitmap.Height;$y+=24){
  $p2.x=$pt.x+$x;$p2.y=$pt.y+$y
  if([LabWindow]::GetAncestor([LabWindow]::WindowFromPoint($p2),2) -ne $h){$ok=$false}
 }}
 if($ok){$g.CopyFromScreen($pt.x,$pt.y,0,0,$bitmap.Size)}
 $g.Dispose()
 if($ok){$bitmap.Save("$pwd\cache\Console$k.png",[Drawing.Imaging.ImageFormat]::Png)}
 $bitmap.Dispose()
 Write-Output "Captured panel $k $ok"
}





