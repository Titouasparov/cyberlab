# remote_mouse

Installs Remote Mouse 3.007 (`files/`, the last build before 3.008 of CVE-2021-35448) so that its
GUI runs as SYSTEM on the desktop of the user who logs on, RDP sessions included. From the tray
icon, Settings > Image Transfer Folder > Change... opens a file dialog of that SYSTEM process:
typing `cmd.exe` in its address bar starts a shell as `nt authority\system`.

The service of the installer starts the GUI in one fixed session, which is not the one of an RDP
user: the role disables it, and a scheduled task run as SYSTEM at each logon
(`files/Start-RemoteMouse.ps1`) starts the GUI in the session that just opened, as `psexec -s -i`
would. The public desktop shortcut is removed: a GUI started from it runs as the user, and fails
("TCP Error") since the SYSTEM one holds the ports.

Variables: see `defaults/main.yml`.
