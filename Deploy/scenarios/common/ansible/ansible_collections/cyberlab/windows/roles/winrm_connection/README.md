# winrm_connection

Scheduled task (boot trigger) that keeps a CredSSP session open from this host to
`winrm_connection_target` as `winrm_connection_user`: the password sits in the LSASS of the
target (credential looting scenario), and in clear text in the script on this host.

Prerequisites:
- client: CredSSP delegation to the target (`windows_security`, `tasks_from: winrm_credssp_client`)
- target: CredSSP server (`winrm_credssp_server`), and the user in Remote Management Users
- target: the SPNs `WSMAN/<name>` and `WSMAN/<name>.<domain>` on its computer account
  (`domain_join.yaml`): without them CredSSP cannot verify its identity and refuses to delegate

The loop writes its last error next to the script, `<winrm_connection_script_path>.log`, and
removes the file once a session opens.

Variables: see `defaults/main.yml`. One task per session: give each its own `winrm_connection_task_name`.
