# Mở thẻ tTVKit rồi gõ như bộ gõ (Unikey, EVKey…): gõ chữ, phím lùi, chữ có dấu gửi dạng Unicode – ô nhập phải nhận đúng.
[Console]::OutputEncoding = [Text.Encoding]::UTF8
Add-Type -TypeDefinition @'
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices; using System.Threading;
public static class K {
  [StructLayout(LayoutKind.Sequential)] struct KI { public ushort vk, scan; public uint flags, time; public IntPtr extra; }
  [StructLayout(LayoutKind.Sequential)] struct MI { public int dx, dy; public uint data, flags, time; public IntPtr extra; }
  [StructLayout(LayoutKind.Explicit)] struct U { [FieldOffset(0)] public MI mi; [FieldOffset(0)] public KI ki; }
  [StructLayout(LayoutKind.Sequential)] struct INPUT { public uint type; public U u; }
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
  delegate bool CB(IntPtr h, IntPtr l);
  [DllImport("user32.dll", SetLastError = true)] static extern uint SendInput(uint n, INPUT[] p, int size);
  [DllImport("user32.dll")] static extern bool EnumChildWindows(IntPtr h, CB c, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(CB c, IntPtr l);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr SendMessage(IntPtr h, uint m, IntPtr w, StringBuilder s);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  public static string Cls(IntPtr h) { var s = new StringBuilder(99); GetClassName(h, s, 99); return s.ToString(); }
  public static string Text(IntPtr h) { var s = new StringBuilder(5000); SendMessage(h, 0x0D, (IntPtr)5000, s); return s.ToString(); }
  public static List<IntPtr> Edits(uint pid) {
    var l = new List<IntPtr>();
    EnumWindows((w, a) => { uint p; GetWindowThreadProcessId(w, out p); if (p == pid && IsWindowVisible(w))
      EnumChildWindows(w, (c, b) => { if (Cls(c).ToUpper() == "EDIT" && IsWindowVisible(c)) l.Add(c); return true; }, IntPtr.Zero); return true; }, IntPtr.Zero);
    return l;
  }
  static void Key(ushort vk, ushort scan, uint f) {
    var a = new INPUT[1]; a[0].type = 1; a[0].u.ki.vk = vk; a[0].u.ki.scan = scan; a[0].u.ki.flags = f; SendInput(1, a, Marshal.SizeOf(typeof(INPUT)));
  }
  public static void Click(IntPtr h) {
    RECT r; GetWindowRect(h, out r); SetCursorPos((r.L + r.R) / 2, (r.T + r.B) / 2); Thread.Sleep(100);
    foreach (uint f in new uint[] { 2, 4 }) { var a = new INPUT[1]; a[0].u.mi.flags = f; SendInput(1, a, Marshal.SizeOf(typeof(INPUT))); }
    Thread.Sleep(300);
  }
  // '<' = phím lùi, chữ ASCII = phím thường, còn lại = Unicode (VK_PACKET)
  public static void Type(string s) {
    foreach (char c in s) {
      if (c == '<') { Key(8, 14, 0); Key(8, 14, 2); }
      else if (c == ' ' || (c >= 'a' && c <= 'z')) { ushort v = (ushort)Char.ToUpper(c); Key(v, 0, 0); Key(v, 0, 2); }
      else { Key(0, c, 4); Key(0, c, 6); }
      Thread.Sleep(15);
    }
    Thread.Sleep(400);
  }
}
'@
$env:TDK_DATA = "$PWD\out\ime"; New-Item -ItemType Directory -Force $env:TDK_DATA | Out-Null
$env:TDK_OPEN = 'ttvkit'
$p = Start-Process ./bin/tDesKit.exe -PassThru
try {
  $e = @()
  for ($i = 0; $i -lt 30 -and $e.Count -lt 3; $i++) { Start-Sleep 1; $e = [K]::Edits($p.Id) }
  Start-Sleep 2
  $e = [K]::Edits($p.Id)
  Write-Host "Số ô nhập đang hiện: $($e.Count)"
  if ($e.Count -lt 2) { throw 'Không mở được thẻ tTVKit' }
  $h = $e | Where-Object { [K]::Text($_) -eq '' } | Select-Object -First 1
  [K]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
  [K]::Click($h)
  # Telex "coong ty vieetj nam" như Unikey sửa chữ: lùi rồi gửi chữ có dấu
  [K]::Type('coo<<ông ty vie<<iêt<<<iệt nam')
  $t = [K]::Text($h)
  Write-Host "Ô nhập nhận được: $t"
  if ($t -ne 'công ty v' + 'iệt nam') { throw "Gõ tiếng Việt sai: '$t'" }
} finally {
  Add-Type -AssemblyName System.Windows.Forms, System.Drawing
  $b = [Windows.Forms.Screen]::PrimaryScreen.Bounds; $m = New-Object Drawing.Bitmap $b.Width, $b.Height
  [Drawing.Graphics]::FromImage($m).CopyFromScreen(0, 0, 0, 0, $m.Size); $m.Save("$PWD\out\ime.png")
  Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
}
