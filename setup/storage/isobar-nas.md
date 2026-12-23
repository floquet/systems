# Isobar — DanLan NAS

December 23, 2026

## Mission

Central storage, preservation, deduplication and distribution
of scientific material across DanLan.

Isobar is a storage server, not a development workstation.

## Hardware and operating system

| Property | Value |
|---|---|
| Hostname | isobar |
| IP address | 10.11.26.37 |
| OS | ReadyNAS OS 6.10.8 |
| Architecture | armv7l |
| RAM | 496 MiB |
| Swap | 510 MiB |

## Storage

| Device | Mount | Capacity | Used |
|---|---|---:|---:|
| /dev/md0 | / | 3.7 GiB | 790 MiB |
| /dev/sda3 | /mnt/anode | 2.7 TiB | 159 GiB |
| /dev/sdb3 | /mnt/cathode | 2.7 TiB | 73 MiB |

## Storage infrastructure: NFS

Server exports:

- /srv/nfs/anode
- /srv/nfs/cathode

Client mount points:

- /mnt/anode
- /mnt/cathode

The recovered Mathematica warehouse is located at:

    /srv/nfs/anode/warehouse/nb-warehouse/

## Standard DanLan access

    ssh isobar

The local Linux account dantopa was created with:

- UID: 1000
- GID: 1000
- Shell: /bin/bash
- Home: /home/dantopa

Public-key authentication from isomer was established
using its existing general-purpose Ed25519 key.

Passwordless login was verified.

The colored Bash prompt follows the DanLan convention:
green username and hostname, cyan working directory.

Administrative access:

    su -

Alternatively:

    ssh root@isobar

Credentials reside exclusively in 1Password.

## ReadyNAS web administration

    https://10.11.26.37/admin

Username: admin

The local administrator password was changed successfully.
HTTPS authentication with the new password still requires
verification.

The web interface was unavailable because apache2.service
had been masked. Unmasking and starting Apache restored
HTTP and HTTPS listeners.

However, readynasd.service is also masked. Consequently,
the web management interface reports that it is offline.

The management daemon was deliberately left masked to avoid
interfering with the custom ext4 and NFS storage architecture.

Apache was last observed running. Its eventual disposition
remains a separate administrative decision.

Do not reset the NAS or indiscriminately reactivate its
original management services.

## Systems reporting

The canonical systems repository remains on the development
and administration machines.

Existing tools include:

- probes/recorder.sh
- probes/record-system.sh
- probes/hardware/probe-hardware.sh

The workstation recorder assumes a modern Ubuntu environment,
sudo, development tools and hardware inspection utilities.

Isobar has limited memory and an older ARM environment.
Git was not found in its executable path.

Rather than install a redundant software environment on
the NAS, collect reports remotely through SSH and preserve
them in the standard reporting hierarchy.

A future NAS-specific probe should record:

- Operating system and firmware
- CPU architecture and memory
- Storage capacity and mount identities
- Disk health
- NFS exports
- Service status
- Uptime and system load

Reports should be lightweight, read-only and centrally
collected. Do not include passwords or secret-bearing
environment variables.

## DanLan division of labor

- isomer: development and scientific computing
- isotope: historical recovery and bulk processing
- isotone: additional computation and collection ingestion
- isobar: permanent storage and distribution

## Configuration references

- mount-isobar-nfs.sh
- export-isobar-nfs.sh
- deduplication_warehouse_ingestion_methods.md

## Governing principles

The warehouse preserves.
The library organizes.
The database remembers.

Standardize access and reporting.
Specialize computational roles.
