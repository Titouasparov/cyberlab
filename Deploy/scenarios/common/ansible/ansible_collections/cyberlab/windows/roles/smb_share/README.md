# smb_share

Creates folders and shares them over SMB.

```yaml
smb_shares:
  - name: Deploy
    path: C:\Shares\Deploy
    description: Workstation deployment   # optional
    list: true                            # optional, false (default): each user only sees what they can open
    full: []                              # rights of the share, lists of accounts, all optional
    change: ["JETPARTS\\IT-Support"]
    read: [Everyone]
    ntfs:                                 # optional, rights added on the folder and its content
      - user: Everyone
        rights: ReadAndExecute
```

Windows applies the rights of the share and those of the files: an account needs both.
