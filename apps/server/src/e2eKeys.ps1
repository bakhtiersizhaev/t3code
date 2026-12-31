# Real key events through the Windows input queue. One command per line on stdin, one answer per line.
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public static class K {
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  [DllImport("user32.dll")] public static extern uint MapVirtualKey(uint c, uint t);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [StructLayout(LayoutKind.Sequential)] public struct PT { public int X; public int Y; }
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref PT p);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint x, uint y, uint d, UIntPtr e);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int w, int t, uint f);
  public static string Click(int x, int y) { var p = new PT { X = x, Y = y }; ClientToScreen(GetForegroundWindow(), ref p); SetCursorPos(p.X, p.Y); System.Threading.Thread.Sleep(40); mouse_event(2, 0, 0, 0, UIntPtr.Zero); System.Threading.Thread.Sleep(40); mouse_event(4, 0, 0, 0, UIntPtr.Zero); return p.X + "," + p.Y; }
  public static void D(byte v) { keybd_event(v, (byte)MapVirtualKey(v, 0), 0, UIntPtr.Zero); }
  public static void U(byte v) { keybd_event(v, (byte)MapVirtualKey(v, 0), 2, UIntPtr.Zero); }
  public static string Fg() { var h = GetForegroundWindow(); var s = new StringBuilder(200); GetWindowText(h, s, 200); uint p; GetWindowThreadProcessId(h, out p); return p + " " + h + " " + s; }
}
"@
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[Console]::Out.WriteLine("ready"); [Console]::Out.Flush()
while ($null -ne ($line = [Console]::In.ReadLine())) {
  try {
    $a = $line.Split(' ', 2); $v = if ($a.Length -gt 1) { $a[1] } else { '' }
    switch ($a[0]) {
      # combo <mods,...> <vk> <repeats while held> <times> <gap ms>
      'combo' { $p = $v.Split(' '); $m = @($p[0].Split(',') | % { [byte]$_ }); $k = [byte]$p[1]
        for ($t = 0; $t -lt [int]$p[3]; $t++) { $m | % { [K]::D($_) }; Start-Sleep -Milliseconds 20; [K]::D($k); for ($i = 0; $i -lt [int]$p[2]; $i++) { Start-Sleep -Milliseconds 40; [K]::D($k) }; [K]::U($k); $m | % { [K]::U($_) }; Start-Sleep -Milliseconds ([int]$p[4]) } }
      'vk' { $p = $v.Split(' '); $p[1].Split(',') | % { $c=[byte]$_; [K]::D($c); Start-Sleep -Milliseconds 15; [K]::U($c); Start-Sleep -Milliseconds ([int]$p[0]) } }
      'files' { $c = New-Object System.Collections.Specialized.StringCollection; $v.Split('|') | % { [void]$c.Add($_) }; [System.Windows.Forms.Clipboard]::SetFileDropList($c) }
      'image' { $b = [System.Drawing.Image]::FromFile($v); [System.Windows.Forms.Clipboard]::SetImage($b); $b.Dispose() }
      'click' { $p = $v.Split(' '); [void][K]::Click([int]$p[0], [int]$p[1]) }
      'clip' { [System.Windows.Forms.Clipboard]::SetText($v) }
      'pid' { $h = (Get-Process -Id ([int]$v)).MainWindowHandle; if ([K]::GetForegroundWindow() -ne $h) { [K]::D(135); [K]::U(135) }; [void][K]::SetForegroundWindow($h); [void][K]::SetWindowPos($h, [IntPtr]::Zero, 0, 0, [Math]::Min(1600, [System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Width), [Math]::Min(900, [System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Height - 40), 0x44); Start-Sleep -Milliseconds 500 }
      'screen' { $b = New-Object System.Drawing.Bitmap ([Math]::Min(1600, [System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Width)), ([Math]::Min(900, [System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Height)); $g = [System.Drawing.Graphics]::FromImage($b); $g.CopyFromScreen(0, 0, 0, 0, $b.Size); $b.Save($v, [System.Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $b.Dispose() }
      'type' { [System.Windows.Forms.SendKeys]::SendWait($v) }
      'front' { if ([K]::GetForegroundWindow() -ne [IntPtr][long]$v) { [K]::D(135); [K]::U(135) }; [void][K]::SetForegroundWindow([IntPtr][long]$v); Start-Sleep -Milliseconds 300 }
    }
    [Console]::Out.WriteLine("ok " + [K]::Fg())
  } catch { [Console]::Out.WriteLine("error " + $_) }
  [Console]::Out.Flush()
}
