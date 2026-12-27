# Isobar: DanLan storage server

## Network identity

- Hostname: isobar
- Current IP address: 10.11.26.37
- Physical location: rack

## Verified access

NFS exports:

- isobar:/srv/nfs/anode
- isobar:/srv/nfs/cathode

Client mount points:

- /mnt/anode
- /mnt/cathode

NFS is working from isotope.

## Interactive access

- SSH port 22 responds.
- SSH as dantopa currently reports an invalid user.
- HTTP and HTTPS administration attempts failed.
- Historical records reference SMB Documents and Music shares.
- Current interactive administrator access remains unresolved.

## Configuration references

- mount-isobar-nfs.sh
- export-isobar-nfs.sh
- deduplication_warehouse_ingestion_methods.md

## Precautions

Do not reset the NAS or reconfigure working storage exports
while recovering the administrative access method.

Do not store passwords in Git.
