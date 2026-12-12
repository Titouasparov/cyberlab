# keepass

Installs KeePassXC on a Windows host from the MSI shipped in `files/` (the lab has no
internet once it is closed), and puts a shortcut on the public desktop so every profile
sees it.

When `keepass_user` / `keepass_password` are set, the role also logs on once as that
account (runas, `with_profile`, so the profile is created if needed) to:
- copy `keepass_database_src` (a path on the controller) to `keepass_database_dest`,
  relative to the profile folder of the user
- write `%APPDATA%\KeePassXC\keepassxc.ini` so KeePassXC reopens that database

Without those variables it only installs KeePassXC.

Variables: see `defaults/main.yml`.
