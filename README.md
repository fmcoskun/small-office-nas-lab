# Small Office NAS Lab

A small office NAS built on Ubuntu Server with Ansible, then broken on purpose
to see what survives. It covers file sharing, camera recording, encrypted
backups, monitoring and a client handover document.

All data, users and camera feeds are synthetic.

![Live view of a simulated camera](docs/cctv-live.png)

## Architecture

```mermaid
flowchart LR
  PC[Office PCs] -->|SMB3, encrypted| SMB[Samba]
  SMB --> DATA[(Btrfs RAID1)]
  DATA -->|read-only snapshots| SNAP[Local snapshots]
  SNAP -->|restic, encrypted| BK[(Backup disk)]
  C1[cam1] -->|RTSP| NVR[MediaMTX recorder]
  C2[cam2] -->|RTSP| NVR
  NVR --> CCTV[(CCTV disk)]
  ADMIN[Admin] -->|SSH tunnel| NVR
  BK -.failure.-> N[Phone alert]
  NVR -.camera down.-> N
```

## What was tested

| Scenario | Result | Evidence |
|---|---|---|
| Share access for 3 users on 3 shares, locally and over SMB | Matches the access plan | [local](evidence/02-permissions.txt), [SMB](evidence/03-smb.txt) |
| Old file moved in with its old permissions | Unreadable for staff until repaired | [log](evidence/03-smb.txt) |
| Full restore from backup | 44 of 44 files identical, including ACLs | [log](evidence/04-restore.txt) |
| Camera goes offline | Other camera keeps recording, stream reconnects by itself | [log](evidence/06-failures.txt) |
| CCTV disk fills up | Oldest recordings removed, recording continues | [log](evidence/06-failures.txt) |
| CCTV or backup disk missing | Job fails loudly, nothing written to the system disk | [log](evidence/06-failures.txt) |
| Power loss during a backup | Data intact, services restart, **next backup job failed** | [log](evidence/06-power-cut.txt) |
| Same stale lock after the fix | Lock cleared, backup and check pass | [log](evidence/06-lock-fix.txt) |
| Backup failure and camera outage | Phone alerts received | [log](evidence/06-alerts.txt) |
| Silent corruption on one RAID1 disk | Detected by checksum, repaired from the other disk | [log](evidence/08-raid-failure.txt) |
| One RAID1 disk removed | Data intact, but **the share did not mount by itself** until mounted `degraded` | [log](evidence/08-raid-failure.txt) |
| Share not mounted, RAID1 read error | Phone alert within a minute, and again when fixed | [log](evidence/08-disk-alerts.txt) |
| New disk added with `btrfs replace` | Mirror rebuilt, normal boot, 45 files and backup pass | [log](evidence/08-raid-failure.txt) |
| VM shut down completely | Watcher on the KVM host alerted after one minute, and again when it was back | [log](evidence/09-dead-man.txt) |
| Full rebuild from a clean VM | All six playbooks pass, core tests repeated | [log](evidence/07-rebuild.txt) |

## What I learned

- **A successful job is not proof of a backup.** My first backup reported
  success with 0 files, because the sample data had never been created. Now I
  trust a backup only after restoring it and comparing contents and permissions.
- **After a failure, test the next job too.** The power cut left all 44 files
  intact and every service came back, but the interrupted backup left a lock
  that stopped later cleanup and integrity checks. The script now clears stale
  locks, and a failed backup sends a phone alert.
- **Automation that deletes needs a limit.** The first disk guard could have
  removed all older recordings when an unrelated file filled the disk. It now
  checks what is using the space and refuses if recordings are not the cause.
- **Moving a file keeps its old permissions.** A file moved into a share with
  `mv` was there, but staff could not open it. Check access as a real user
  after every migration.

- **A mirror protects the data, not the service.** With one disk removed,
  every file was safe, but the share did not mount and staff would have seen
  empty folders. The only warning was the failed backup at 02:00. A one-minute
  disk check now sends the alert.

## Run it

Needs an Ubuntu 24.04 VM reachable over SSH as `nas-lab`, with a sudo user
named `labadmin` and four empty virtio disks with the serials `data1`, `data2`,
`backup` and `cctv`.

```bash
cd ansible
cp secrets.example.yml secrets.yml   # then edit it
for p in 0*.yml; do ansible-playbook "$p" -e @secrets.yml; done
```

Optional: set `healthcheck_url` in `secrets.yml` (for example a Healthchecks.io
check). The nightly backup pings it when it finishes, so a missing ping means
the backup or the whole machine is down.

The watcher in `host/` runs on the KVM host and alerts when the VM stops
answering. It needs no sudo, only `loginctl enable-linger` for the user:

```bash
bash host/install.sh user@kvm-host
```

A second run of each playbook reports `changed=0`. Comments, task names and
test output are in Turkish.

## Limits

- The cameras are FFmpeg test streams, not physical devices. Motion detection
  is not included.
- Power loss was simulated by killing the VM. This does not test the write
  cache of a physical disk.
- The backup disk is in the same machine, so it does not protect against fire
  or theft. A real office also needs an off-site copy.
- The admin user has passwordless sudo for lab convenience.
- The host watcher runs on the same machine as the VM, so it cannot report a
  host failure. The backup ping covers that only once `healthcheck_url` is set
  to an outside service; in this lab it is not set.
- This is not a Synology system. See the [Synology mapping](docs/synology-mapping.md).

## Documents

- [Client handover](docs/handover.md)
- [Synology mapping](docs/synology-mapping.md)
