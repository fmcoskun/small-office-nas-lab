# Synology mapping

How this lab would translate to Synology DSM 7. **This table is based on
documentation. I have not tested it on Synology hardware.**

| In this lab | On Synology DSM |
|---|---|
| Btrfs RAID1 | Storage Manager: SHR or RAID 1 with a Btrfs volume |
| Subvolumes, groups, ACLs | Shared folders, groups and Windows ACL permissions |
| Samba, SMB3 only | Control Panel > File Services > SMB |
| Btrfs snapshots | Snapshot Replication |
| restic | Hyper Backup with client-side encryption |
| MediaMTX recorder | Surveillance Station |
| Age and disk limits for recordings | Retention settings per camera |
| Docker Compose | Container Manager |
| UFW, fail2ban | Firewall, Auto Block, Account Protection |
| ntfy alerts | DSM notifications |
| SSH tunnel | VPN, Tailscale or QuickConnect |

## Check before quoting a real job

- Does the model support Btrfs, snapshots and Container Manager?
- How many camera licences are included, and how many are needed?
- Are the cameras on the compatibility list?
- Is there a verified backup before any file is moved?

## Not covered by this lab

Active Backup, Synology Photos, Synology Drive, QuickConnect, DSM two-factor
sign-in and DSM updates.
