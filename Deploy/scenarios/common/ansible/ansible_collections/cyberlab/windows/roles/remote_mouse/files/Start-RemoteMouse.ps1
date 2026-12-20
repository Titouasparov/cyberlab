# Run as SYSTEM at each logon: starts the Remote Mouse GUI as SYSTEM on the desktop of the
# session that just opened (RDP or console), as psexec -s -i would. One instance only: it
# holds the TCP ports of the server
param([string]$Path = 'C:\Program Files (x86)\Remote Mouse\RemoteMouse.exe')
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class SessionLauncher {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct STARTUPINFO { public int cb; public string lpReserved, lpDesktop, lpTitle;
        public int dwX, dwY, dwXSize, dwYSize, dwXCountChars, dwYCountChars, dwFillAttribute, dwFlags;
        public short wShowWindow, cbReserved2; public IntPtr lpReserved2, hStdInput, hStdOutput, hStdError; }
    [StructLayout(LayoutKind.Sequential)]
    struct PROCESS_INFORMATION { public IntPtr hProcess, hThread; public int dwProcessId, dwThreadId; }
    [DllImport("advapi32.dll", SetLastError = true)] static extern bool OpenProcessToken(IntPtr h, uint access, out IntPtr token);
    [DllImport("advapi32.dll", SetLastError = true)] static extern bool DuplicateTokenEx(IntPtr token, uint access, IntPtr attr, int level, int type, out IntPtr dup);
    [DllImport("advapi32.dll", SetLastError = true)] static extern bool SetTokenInformation(IntPtr token, int cls, ref int info, int len);
    [DllImport("advapi32.dll", SetLastError = true, CharSet = CharSet.Unicode)] static extern bool CreateProcessAsUser(IntPtr token, string app, string cmd, IntPtr pa, IntPtr ta, bool inherit, uint flags, IntPtr env, string dir, ref STARTUPINFO si, out PROCESS_INFORMATION pi);
    [DllImport("kernel32.dll")] static extern IntPtr GetCurrentProcess();
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
    public static int Start(string path, int sessionId) {
        IntPtr token, dup;
        if (!OpenProcessToken(GetCurrentProcess(), 0x02000000, out token)) throw new System.ComponentModel.Win32Exception();
        // SecurityImpersonation, TokenPrimary; TokenSessionId = 12
        if (!DuplicateTokenEx(token, 0x02000000, IntPtr.Zero, 2, 1, out dup)) throw new System.ComponentModel.Win32Exception();
        if (!SetTokenInformation(dup, 12, ref sessionId, 4)) throw new System.ComponentModel.Win32Exception();
        var si = new STARTUPINFO(); si.cb = Marshal.SizeOf(si); si.lpDesktop = "winsta0\\default";
        PROCESS_INFORMATION pi;
        if (!CreateProcessAsUser(dup, path, null, IntPtr.Zero, IntPtr.Zero, false, 0, IntPtr.Zero, System.IO.Path.GetDirectoryName(path), ref si, out pi)) throw new System.ComponentModel.Win32Exception();
        CloseHandle(pi.hThread); CloseHandle(pi.hProcess); CloseHandle(dup); CloseHandle(token);
        return pi.dwProcessId;
    }
}
'@
# The session that just opened is the one of the newest explorer.exe: wait for it
$explorer = $null
foreach ($i in 1..30) {
    $explorer = Get-CimInstance Win32_Process -Filter "Name = 'explorer.exe'" |
        Where-Object SessionId -gt 0 | Sort-Object CreationDate | Select-Object -Last 1
    if ($explorer) { break }
    Start-Sleep -Seconds 2
}
if (-not $explorer) { exit 1 }
Get-Process -Name RemoteMouse, RemoteMouseCore -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2
[void][SessionLauncher]::Start($Path, $explorer.SessionId)
