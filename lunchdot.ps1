# LunchDot - floating shortcut menu. Shortcuts live in shortcuts.json next to this file.
# Steps: {"run":exe,"args":..,"dir":..,"admin":true}  {"wait":ms}  {"type":text}  {"key":"enter" | "ctrl+shift+t"}
# Usage: lunchdot.ps1            -> show the bubble
#        lunchdot.ps1 -Run NAME  -> run one shortcut and exit (no UI)
param([string]$Run)

Add-Type -AssemblyName PresentationFramework, System.Windows.Forms
Add-Type -ReferencedAssemblies System.Windows.Forms -TypeDefinition @'
using System; using System.Collections.Generic; using System.Runtime.InteropServices; using System.Threading;
namespace LunchDot {
public static class Input {
    [StructLayout(LayoutKind.Sequential)] struct MOUSEINPUT { public int dx, dy; public uint data, flags, time; public IntPtr extra; }
    [StructLayout(LayoutKind.Sequential)] struct KEYBDINPUT { public ushort vk, scan; public uint flags, time; public IntPtr extra; }
    [StructLayout(LayoutKind.Explicit)] struct UNION { [FieldOffset(0)] public MOUSEINPUT mi; [FieldOffset(0)] public KEYBDINPUT ki; }
    [StructLayout(LayoutKind.Sequential)] struct INPUT { public uint type; public UNION u; }
    [DllImport("user32.dll", SetLastError = true)] static extern uint SendInput(uint n, INPUT[] inputs, int size);

    static void Send(ushort vk, ushort scan, uint flags) {
        var i = new INPUT { type = 1 };
        i.u.ki = new KEYBDINPUT { vk = vk, scan = scan, flags = flags };
        SendInput(1, new[] { i }, Marshal.SizeOf(typeof(INPUT)));
    }
    // Unicode injection: independent of the active keyboard layout (Hebrew/English).
    public static void Type(string text) {
        foreach (char c in text) {
            if (c == '\n') { Tap(0x0D, 0); continue; }
            if (c == '\r') continue;
            Send(0, c, 4); Send(0, c, 4 | 2);
            Thread.Sleep(4);
        }
    }
    static void Tap(ushort vk, uint ext) { Send(vk, 0, ext); Send(vk, 0, ext | 2); }
    static readonly HashSet<ushort> Extended = new HashSet<ushort> { 0x21,0x22,0x23,0x24,0x25,0x26,0x27,0x28,0x2D,0x2E };
    public static ushort ParseKey(string p) {
        p = p.Trim();
        if (p.Length == 1 && char.IsLetterOrDigit(p[0])) return (ushort)char.ToUpperInvariant(p[0]);
        switch (p.ToLowerInvariant()) { case "esc": return 0x1B; case "del": return 0x2E; case "ctrl": return 0x11; case "control": return 0x11;
                                        case "shift": return 0x10; case "alt": return 0x12; case "win": return 0x5B; }
        return (ushort)(System.Windows.Forms.Keys)Enum.Parse(typeof(System.Windows.Forms.Keys), p, true);
    }
    public static void Key(string combo) {
        var keys = new List<ushort>();
        foreach (var p in combo.Split('+')) keys.Add(ParseKey(p));
        foreach (var k in keys) Send(k, 0, Extended.Contains(k) ? 1u : 0u);
        for (int j = keys.Count - 1; j >= 0; j--) Send(keys[j], 0, (Extended.Contains(keys[j]) ? 1u : 0u) | 2);
    }
}}
'@

$here  = $PSScriptRoot
$cfg   = Join-Path $here 'shortcuts.json'
$state = Join-Path $here 'position.json'
$log   = Join-Path $here 'lunchdot.log'

$runner = {
    param($steps, $log, $popup)
    $x = { param($s) [Environment]::ExpandEnvironmentVariables([string]$s) }
    $s = $null
    try {
        foreach ($s in $steps) {
            if ($s.run) {
                $a = @{ FilePath = (& $x $s.run) }
                if ($s.args) { $a.ArgumentList = (& $x $s.args) }
                if ($s.dir)  { $a.WorkingDirectory = (& $x $s.dir) }
                # Under a headless console, Start-Process fails (0xffffffff) for console apps like powershell.exe / wt.exe,
                # but cmd.exe launches fine - so cmd's start is the fallback, and the only route for admin.
                # Elevated windows ignore typed keys from us (UIPI): admin commands go in args, not type/key.
                $viaCmd = @{ FilePath = 'cmd.exe'; WindowStyle = 'Hidden'; ErrorAction = 'Stop'
                             ArgumentList = '/c start "" "{0}" {1}' -f $a.FilePath, $a.ArgumentList }
                if ($a.WorkingDirectory) { $viaCmd.WorkingDirectory = $a.WorkingDirectory }
                if ($s.admin) { Start-Process @viaCmd -Verb RunAs }
                else { try { Start-Process @a -ErrorAction Stop } catch { Start-Process @viaCmd } }
            }
            elseif ($null -ne $s.wait) { Start-Sleep -Milliseconds ([int]$s.wait) }
            elseif ($null -ne $s.type) { [LunchDot.Input]::Type((& $x $s.type)) }
            elseif ($s.key)            { [LunchDot.Input]::Key($s.key) }
        }
    } catch {
        $msg = "$(Get-Date -f s)  step: $($s | ConvertTo-Json -Compress)`r`n$($_ | Out-String)"
        Add-Content -Path $log -Value $msg -Encoding UTF8
        if ($popup) { [System.Windows.MessageBox]::Show($msg, 'LunchDot') | Out-Null } else { Write-Error $msg }
    }
}

# Trailing commas are forgiven ("},  ]") - easy to leave behind when adding shortcuts.
function Get-Shortcuts { ((Get-Content $cfg -Raw -Encoding UTF8) -replace ',(\s*[\]}])', '$1' | ConvertFrom-Json).shortcuts }

if ($Run) {
    $sc = Get-Shortcuts | Where-Object name -eq $Run
    if (-not $sc) { throw "No shortcut named '$Run' in $cfg" }
    & $runner $sc.steps $log $false
    return
}

# One bubble at a time.
$created = $false
$mutex = New-Object Threading.Mutex($true, 'LunchDot.SingleInstance', [ref]$created)
if (-not $created) { return }

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        Width="72" Height="72" WindowStyle="None" AllowsTransparency="True" Background="Transparent"
        Topmost="True" ShowInTaskbar="False" ResizeMode="NoResize" Cursor="Hand">
  <Grid Name="Root" Opacity="0.85">
    <Ellipse Margin="8" Stroke="#B0FFFFFF" StrokeThickness="1">
      <Ellipse.Fill>
        <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
          <GradientStop Color="#66FFFFFF" Offset="0"/>
          <GradientStop Color="#2A9FC8FF" Offset="0.55"/>
          <GradientStop Color="#40203050" Offset="1"/>
        </LinearGradientBrush>
      </Ellipse.Fill>
      <Ellipse.Effect><DropShadowEffect BlurRadius="14" ShadowDepth="2" Opacity="0.35"/></Ellipse.Effect>
    </Ellipse>
    <Ellipse Margin="16,12,16,34">
      <Ellipse.Fill>
        <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
          <GradientStop Color="#B0FFFFFF" Offset="0"/>
          <GradientStop Color="#00FFFFFF" Offset="1"/>
        </LinearGradientBrush>
      </Ellipse.Fill>
    </Ellipse>
    <TextBlock Text="&#x203A;_" FontFamily="Consolas" FontSize="20" FontWeight="Bold" Foreground="White"
               HorizontalAlignment="Center" VerticalAlignment="Center" Margin="0,4,0,0">
      <TextBlock.Effect><DropShadowEffect BlurRadius="4" ShadowDepth="0" Opacity="0.6"/></TextBlock.Effect>
    </TextBlock>
  </Grid>
</Window>
'@
$win  = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$root = $win.FindName('Root')
$win.Add_MouseEnter({ $root.Opacity = 1 })
$win.Add_MouseLeave({ $root.Opacity = 0.85 })

# Position: last saved, else bottom-right of the work area.
$wa = [System.Windows.SystemParameters]::WorkArea
$win.Left = $wa.Right - 96; $win.Top = $wa.Bottom - 96
if (Test-Path $state) { try { $p = Get-Content $state -Raw | ConvertFrom-Json; $win.Left = $p.Left; $win.Top = $p.Top } catch {} }

$script:jobs = New-Object System.Collections.ArrayList
function Start-Shortcut($steps) {
    # ponytail: each run gets its own runspace, never disposed; fine for a few clicks a day.
    $ps = [powershell]::Create().AddScript($runner).AddArgument($steps).AddArgument($log).AddArgument($true)
    [void]$script:jobs.Add($ps); [void]$ps.BeginInvoke()
}

function New-Item2($header, $action) {
    $mi = New-Object System.Windows.Controls.MenuItem
    $mi.Header = $header; $mi.Add_Click($action); $mi
}

function Show-Menu {
    $menu = New-Object System.Windows.Controls.ContextMenu
    try {
        foreach ($sc in Get-Shortcuts) {
            $mi = New-Item2 $sc.name { Start-Shortcut $this.Tag.steps }
            $mi.Tag = $sc; [void]$menu.Items.Add($mi)
        }
    } catch { [void]$menu.Items.Add((New-Item2 "shortcuts.json error: $(($_.Exception.Message -split ':')[0])" {})) }
    [void]$menu.Items.Add((New-Object System.Windows.Controls.Separator))
    [void]$menu.Items.Add((New-Item2 'Edit shortcuts' {
        $npp = "$env:ProgramFiles\Notepad++\notepad++.exe"
        if (Test-Path $npp) { Start-Process $npp "`"$cfg`"" } else { Start-Process notepad.exe "`"$cfg`"" }
    }))
    [void]$menu.Items.Add((New-Item2 'Exit' { $win.Close() }))
    $menu.PlacementTarget = $win
    $menu.IsOpen = $true
}

# Click = menu, drag = move (and remember the spot).
$win.Add_MouseLeftButtonDown({
    $x0 = $win.Left; $y0 = $win.Top
    $win.DragMove()
    if ([math]::Abs($win.Left - $x0) -lt 3 -and [math]::Abs($win.Top - $y0) -lt 3) { Show-Menu }
    else { @{ Left = $win.Left; Top = $win.Top } | ConvertTo-Json | Set-Content $state }
})
$win.Add_MouseRightButtonUp({ Show-Menu })

[void]$win.ShowDialog()
$mutex.ReleaseMutex()
