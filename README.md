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
| Full rebuild from a clean VM | All six playbooks pass, core tests repeated | [log](evidence/07-rebuild.txt) |

## What I learned

- **"Success" does not mean your data is backed up.** The first backup job
  succeeded with 0 files because the shares were still empty. Only a restore
  test proves a backup.
- **A power cut can quietly break later backups.** The interrupted job left a
  lock behind, so cleanup and integrity checks stopped running. The script now
  clears stale locks, and failures trigger an alert.
- **A cleanup job needs limits.** My first disk guard could have deleted all
  older recordings when an unrelated file filled the disk. It now refuses.

## Run it

Needs an Ubuntu 24.04 VM reachable over SSH as `nas-lab`, with a sudo user
named `labadmin` and four empty virtio disks with the serials `data1`, `data2`,
`backup` and `cctv`.

```bash
cd ansible
cp secrets.example.yml secrets.yml   # then edit it
for p in 0*.yml; do ansible-playbook "$p" -e @secrets.yml; done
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
- This is not a Synology system. See the [Synology mapping](docs/synology-mapping.md).

## Documents

- [Client handover](docs/handover.md)
- [Synology mapping](docs/synology-mapping.md)
