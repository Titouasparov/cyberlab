windows_service
===============

Creates and starts a dummy Windows service: a real service binary that starts, stops and does nothing in
between. It is only there so that the lab has a service (name, account, ACL...).

The binary is compiled on the target from `files/DummyService.cs`, with the C# compiler of the .NET
Framework (`csc.exe`, present on every Windows): nothing is downloaded. Variables: see `defaults/main.yml`.

```yaml
- name: A dummy service
  ansible.builtin.include_role:
    name: windows_service
  vars:
    service_name: MyService
    service_description: Does nothing
    service_account: NT SERVICE\MyService
    service_acl:
      - { path: C:\Services\MyService, user: BUILTIN\Users, rights: Modify }
```
