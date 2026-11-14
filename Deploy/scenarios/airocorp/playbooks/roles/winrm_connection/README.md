# winrm_connection

Scheduled task (boot trigger) that keeps a CredSSP session open from this host to
`winrm_connection_target` as `winrm_connection_user`: the password sits in the LSASS of the
target (credential looting scenario), and in clear text in the script on this host.

Prerequisites:
- client: CredSSP delegation to the target (`windows_security`, `tasks_from: winrm_credssp_client`)
- target: CredSSP server (`winrm_credssp_server`), and the user in Remote Management Users

Variables: see `defaults/main.yml`. One task per session: give each its own `winrm_connection_task_name`.
