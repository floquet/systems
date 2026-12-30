# Nuclide WSL recovery and reproducible reconstruction

**Date:** 2026-12-30  
**Canonical script location (isomer):** `/home/dantopa/repos-isomer/github/systems/setup/WSL`  
**Target:** Nuclide, Ubuntu 26.04 under WSL (WSL version and registered distribution name to be verified).

## Mission

Recover a usable Windows host and a reproducible Linux scientific computing environment. Make the next WSL reconstruction routine. Preserve original data before removing anything.

## Known conditions

- Windows and WSL are severely resource-constrained. Determine separately whether the pressure is RAM, swap/page files, Windows disk capacity, or the WSL virtual disk.
- GitHub, GitLab and Bitbucket pushes are currently unavailable from Nuclide. Do not assume all local work exists remotely.
- Existing setup scripts are the starting point for provisioning; do not replace their architecture.
- LaTeX needed extensive additional installation. Preserve the recipe for the working setup.
- Spack is not usable: Python 3.14 was rejected, alternative Python installations via deadsnakes did not resolve repeated clingo bootstrap failures. No usable Spack installation or configuration is expected, except possibly a URL-fetch setting.
- Approved corporate OneDrive may be available as a recovery staging area. Verify sufficient quota, sync completion, and independent retrieval; online-only files are not a verified local backup. Do not transfer company information or credentials outside authorized storage.

## Phases and verification gates

| Phase | Work | Exit criterion |
| --- | --- | --- |
| 01 | Windows and WSL reconnaissance | Identify RAM pressure, disk pressure, WSL version, registered distribution, virtual disk location and size. |
| 02 | Environment harvest | APT, LaTeX, shell, Python, compilers and custom-install inventories; recover any useful Spack settings without launching it. |
| 03 | Data and access preservation | Repositories, local-only changes, documents, setup scripts and necessary credentials preserved independently of the WSL disk. |
| 04 | Reproducible build specification | Reconcile existing scripts with inventories; stage reviewed scripts and recovery assets outside WSL. |
| 05 | WSL decommissioning | Verify backup and restorability before even considering unregistering the identified distribution; obtain explicit approval. |
| 06 | Windows reclamation | Verify recovered NTFS space and appropriate RAM/swap policy. Identify whether separate partition work is actually needed. |
| 07 | Ubuntu 26.04 rebuild and validation | Install approved distribution, provision base Linux, restore access, repositories and LaTeX; then validate Spack independently. |

Phases 01–04 do not delete or modify the source environment. Phase 01 is observation only. At every gate, inspect the evidence before proceeding.

## Phase 01 — first scripts only

1. `01-windows-reconnaissance.ps1`: run in an ordinary PowerShell terminal on Nuclide; no elevation required for the intended queries. WSL status and registration, host RAM, high-memory processes, C: capacity, WSL registry storage locations and VHDX size, existing resource limits.
2. `02-wsl-reconnaissance.sh`: run in an existing, usable WSL terminal on Nuclide. Linux release, kernel, RAM, swap, root filesystem space, CPU and high-memory processes.

Run the Windows script first. Inspect the result. If WSL cannot be opened safely, postpone the Linux script. Neither script installs software, restarts WSL, invokes Spack, reads keys or accesses the network. Output is intentionally short. Review/redact hostnames, paths and other workplace information before transferring or printing results. Scripts and logs can be staged on approved OneDrive; do not invent a OneDrive path.

## Phase 02 — recovery inventories, scripts to be developed later

- APT: manual package intent (`apt-mark showmanual`), installed dpkg package/version inventory, holds, repository/source configuration, and custom keyring requirements. Keep sources for local review; do not disclose embedded credentials. Rebuild from intent rather than blindly forcing every old dependency.
- LaTeX: identify TeX Live installation method (APT, upstream TeX Live, or mixed), executables, APT TeX packages, tlmgr inventory where applicable, TEXMF paths, custom classes/styles/fonts/BibTeX materials and configuration. Capture representative documents/build commands. Test pdfLaTeX, biber and glossary processing as appropriate.
- Shell and tools: startup files, setup scripts, PATH construction, Git configuration, compiler versions, selected Python interpreters/virtual environments and package inventories, and relevant files under /usr/local. Avoid dumping complete environments containing secrets.
- Spack: inspect existing config files, shell/setup scripts and relevant logs directly as text. Do not run Spack for harvesting. Capture the release/commit if discoverable, Python versions, and existing bootstrap failure evidence. Do not reinstall deadsnakes or change Python yet.

### Likely Spack network setting

In a user-scope `config.yaml` (commonly `~/.spack/config.yaml`):

```yaml
config:
  url_fetch_method: curl
```

This is a hypothesis, not confirmed Nuclide evidence. Also inspect any environment or site-level config and setup scripts; the original setting could be in another scope. The documented option selects Spack's URL downloader. It does not automatically fix Git transport, permissions, proxies, TLS or clingo. Use only IT-approved network settings; retain TLS and package checksum verification. Preserve corporate certificate configuration if required.

## Phase 03 — preservation independent of Git pushes

- Inventory local repositories and their remotes, branches and status for GitHub, GitLab and Bitbucket. Include worktrees, submodules, tags, stashes and local-only refs as applicable; note remote-tracking refs may be stale. Do not infer publication from local status alone.
- Preserve authorized local repository directories (including .git and untracked files) using an archive preserving Linux metadata, or suitable full-repository backups. A Git bundle alone omits working-tree changes and untracked files. Verify restoration of representative archives, counts and checksums. Do not delete any local originals.
- Preserve setup scripts, research/code and permitted documents. Do not upload to personal remotes or personal cloud accounts when corporate policy prohibits it.
- SSH: inventory public keys/fingerprints and registered services without exposing private keys. Prefer new key generation and registration if allowed; retain old keys until new access is validated. Alternatively use an IT-approved encrypted backup of ~/.ssh and restore ownership and mode (directory 0700, private keys 0600). Do not put private keys, tokens or passwords in Git, unencrypted OneDrive, printouts, scans or chat. Review known_hosts and SSH configuration separately; verify host identities when reconnecting.
- Backup staging: approved OneDrive or another IT-approved destination outside the WSL virtual disk. For synced archives, verify upload completion, retrieve an independent copy and compare SHA-256; verify readability and test restoration. OneDrive commonly still uses local disk for staging, so confirm space first.
- Attempt full WSL export to an approved independent destination if feasible, with enough space; retain it as emergency fallback, not as the clean installation recipe. Export may contain sensitive data and secrets. Verify its integrity and restorability before removal; if space or policy prevents this, require independently verified targeted backups and explicit acceptance of remaining risk.

## Phases 04–06 — no destructive actions yet

Create provisioning scripts and a reviewed restore checklist before unregistering. Preserve Windows .wslconfig values. For WSL2 the Linux filesystem normally occupies an expanding ext4.vhdx file on NTFS, not a separate physical partition. Deleting Linux files may not shrink that file automatically. Unregistering a WSL distribution permanently removes its data; never do this until the verification gate is satisfied. If Windows disk is the problem, measure the host before and after the eventual reclamation. If RAM is the problem, review WSL2 memory, swap and processor limits with IT. Do not repartition Windows or disable security controls without evidence and authorization.

## Phase 07 — reconstruction order

1. Approved WSL and Ubuntu 26.04 installation, distribution identity and host resource controls.
2. Base APT provisioning and validation, then existing shell/setup scripts.
3. SSH identities and authorized Git connectivity; repository restoration/reclone and reconciliation.
4. LaTeX restoration and representative compilation tests.
5. Spack as an independent, optional first-light milestone:
   - Select a Spack release and a Python version supported by that release, based on its documentation, not assumptions about Python 3.14.
   - Verify the selected interpreter and its environment explicitly; avoid uncontrolled accumulation of Python installations or third-party repositories.
   - Apply only the verified, approved network configuration (likely curl).
   - Test fetching and clingo bootstrap in isolation; retain evidence of the first failure.
   - Test one small package before provisioning GCC, MPI, OpenCoarrays and the full scientific stack.
6. Validate representative scientific codes. Record versioned, repeatable scripts and the results.

A functioning Ubuntu and LaTeX environment must not depend on successful Spack bootstrap.

## References

- Microsoft WSL configuration: https://learn.microsoft.com/en-us/windows/wsl/manage
- Microsoft WSL backup and migration: https://learn.microsoft.com/en-us/windows/wsl/faq
- Spack configuration reference: https://spack.readthedocs.io/en/latest/config_yaml.html

## Immediate decision

Run the Windows reconnaissance first, review its output, then decide whether WSL reconnaissance is safe. No harvest or destructive scripts have been issued yet.
