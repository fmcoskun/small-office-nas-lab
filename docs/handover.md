# Handover: Office NAS

Written for the owner, not for IT staff. Example for a fictional office.

## What you have

| Folder | Who can use it |
|---|---|
| shared | Everyone |
| accounting | Accounting can edit, managers can only read |
| management | Managers only |

- Files are kept on two disks. If one disk fails, the other still has them.
- A backup runs every night at 02:00 to a separate disk.
- Cameras record all the time. Recordings are kept for 2 hours in this lab.
  Agree on the real period before going live.

## Open your files

Windows: type `\\nas-lab\shared` in File Explorer and sign in with your own name.

## If you delete a file by mistake

Stop and contact your administrator, who can restore it from a local snapshot:

```bash
sudo ls /srv/nas/.snapshots
sudo cp -a /srv/nas/.snapshots/<DATE>/accounting/<FILE> /srv/nas/accounting/
```

## Phone alerts

| Message | What to do |
|---|---|
| nas-backup basarisiz oldu (backup failed) | Contact the administrator the same day |
| cam1 kayit yapmiyor (camera not recording) | Check the camera's power and cable |
| cctv-guard basarisiz oldu (CCTV disk problem) | Contact the administrator |

No alert is not proof that all is well: alerts need power and internet.

## Regular checks

- Monthly: restore one file and open it.
- Monthly: check disk health and free space.
- Every 3 months: remove accounts of people who have left.

## Passwords

Keep the backup password in a password manager **and** on paper in a safe
place away from the NAS. Without it, the backup cannot be opened by anyone.

## Still to agree

- Off-site backup location
- Camera retention period and privacy notice
- Who receives alerts during holidays
