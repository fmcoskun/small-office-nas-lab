# Handover: Office NAS

Written for the owner, not for IT staff. Example for a fictional office.

## What you have

| Folder | Who can use it |
|---|---|
| shared | Everyone |
| accounting | Accounting can edit, managers can only read |
| management | Managers only |

- Files are kept on two disks. If one disk fails, the other still has them.
- If a disk fails, the files are safe but the shares stay closed until the
  administrator acts. Tested: see "If a disk fails" below.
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

## If a disk fails

Symptom: shares are empty or will not open, and the next nightly backup fails.
The administrator mounts the remaining disk, then replaces the failed one:

```bash
sudo mount -o degraded,noatime,compress=zstd:1 LABEL=nasdata /srv/nas
sudo btrfs filesystem show /srv/nas          # note the devid marked MISSING
sudo btrfs replace start -B <DEVID> /dev/disk/by-id/<NEW-DISK> /srv/nas
sudo btrfs balance start -dconvert=raid1,soft -mconvert=raid1,soft /srv/nas
sudo btrfs scrub start -B /srv/nas
```

## Phone alerts

| Message | What to do |
|---|---|
| nas-backup basarisiz oldu (backup failed) | Contact the administrator the same day |
| cam1 kayit yapmiyor (camera not recording) | Check the camera's power and cable |
| cctv-guard basarisiz oldu (CCTV disk problem) | Contact the administrator |
| NAS paylasimlari bagli degil (shares not available) | Contact the administrator now, staff cannot open files |
| RAID1 diskinde sorun var (disk problem) | Contact the administrator the same day, files are still safe |
| nas-lab sanal makinesi yanit vermiyor (NAS not answering) | Check the NAS is powered on, then contact the administrator |
| Duzeldi: ... (fixed) | No action needed |

No alert is not proof that all is well: alerts need power and internet.
A second watcher on the host machine reports when the NAS stops answering,
but it cannot report its own power loss. For that, an outside check service
that expects a signal after every nightly backup is recommended (see Still to agree).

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
- Whether to use an outside check service (e.g. Healthchecks.io) for the nightly backup signal
