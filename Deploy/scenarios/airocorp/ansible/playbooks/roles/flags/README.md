# flags

Drops the two flags of the host it runs on:

| | Windows | Linux |
|---|---|---|
| non-privileged | `C:\Users\Public\Desktop\flag.txt` | `/home/<admin_user>/flag.txt` |
| privileged | `C:\Users\Administrator\Desktop\flag.txt` | `/root/flag.txt` (mode 0600) |

The values are read from `flags_file`, written once by `cyberlab flags`: `md5(seed:group:host:level)`,
so a flag proves *which* machine was compromised and *at which privilege level*, and the flags of a
group are its own. Re-running `cyberlab flags` keeps the flags already generated.

On Windows, when the profile of the built-in Administrator does not exist yet, the role creates its
desktop and strips the inheritance: a folder created under `C:\Users` would otherwise inherit a read
ACE for `BUILTIN\Users` and the privileged flag would be readable by any user.

Variables: see `defaults/main.yml`. The host must be in `windows_hosts` or `linux_hosts` (groups of
the inventory), and `flags_file` defaults to `scenarios/<scenario>/ansible/flags_<instance>.json`,
the instance coming from `lab_instance`, set by the inventory plugin: one answer key per lab.
