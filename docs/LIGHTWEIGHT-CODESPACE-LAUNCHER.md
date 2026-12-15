> **Historical launcher/configuration notice:** This guide records the `reduce-disk-usage` branch and the earlier `PC-Free-Test-Connect` launcher/Codespace selection. The current workflow uses the `main` branch and the local PC-Free2 pair `PC-Free-Connect.cmd` / `PC-Free-Connect.ps1`. Use [CURRENT-WINDOWS-TEST-SETUP.md](CURRENT-WINDOWS-TEST-SETUP.md) as the current source of truth; retain this file for migration history and the scratch-disk design notes.

# PC-Free lightweight Codespace: setup, operation, and migration

This guide documents the completed migration of the Windows test VM on branch
`reduce-disk-usage`. It replaces `CODESPACES-PERSISTENCE.md` for this setup; that older
guide describes the original 2 vCPU / 3 GB configuration with Docker under `/tmp` and is
kept only for reference.

## Current environment

- **Only Codespace:** `effective-robot-96xx596475vg37w4q` (confirmed with `gh codespace list` on
  3 December 2026; no other Codespace exists in the account)
- Repository: `HadiJa2f/PC-Free`, branch: `reduce-disk-usage`
- Dev container: GitHub Codespaces default base image (no custom `image` is pinned in
  `.devcontainer/devcontainer.json`), with the `docker-in-docker` and `sshd` features
- Machine: 4 vCPU / 16 GB RAM / 32 GB workspace storage
- Windows guest allocation: 10 GB RAM and 4 vCPU
- Windows container: `pc-free-windows-test`
- Persistent guest data: `windows-test-data/` (64 GB virtual disk; about 13 GB allocated at migration)
- Docker data root: `/var/lib/docker` (on the persistent Codespace volume, not `/tmp`)
- Compose file: local `windows-test.yml` (template: `windows-test.example.yml`); credentials: local `.env`
- Web viewer Codespace port: `18006`; RDP Codespace port: `13389`

### Measured on 3 December 2026

| Item | Value |
|---|---|
| `/workspaces` | 32 GB total, 16 GB used, 15 GB free (52%) |
| `/tmp` | 118 GB total, about 105 GB free |
| Host RAM | 15 GiB total, about 12 GiB available |

Before the move, on the old `universal:2` Codespace, `/workspaces` was 92% full (28 of 32 GB used,
2.5 GB free). About 11 GB of that was the dev container image layers, not the Windows disk.

## Migration result

The complete `windows-test-data/` directory was copied from the stopped source
VM to the destination while preserving sparse-file allocation. The destination
was configured with a private `.env` (permissions 600) and a local
`windows-test.yml` configured for 10 GB RAM and 4 CPU cores.

The destination container started successfully. The Windows Boot Manager loaded
the existing disk, Windows reached the desktop, the previous files and
applications were confirmed present, and the one-click Remote Desktop launcher
successfully connected.

**There is currently no second copy of the Windows disk.** The earlier source Codespace
(`stunning-space-barnacle-qvxx4qvg76v52xpgj`) was retained after migration but no longer exists
as of 3 December 2026, and the older `ominous-parakeet-6vpp5gv797r73r6r5` was deleted before the
migration. `windows-test-data/` in this Codespace is therefore the only copy. Make an independent,
verified backup before risky operations (see "Persistence and backup").

**Storage warning:** The Windows disk has 64 GB virtual capacity but only about 13 GB is
allocated on the host, which has 32 GB in total. The guest therefore believes it has far more
space than the host can back. If the host filesystem fills up, the guest gets I/O errors and
the disk image can be damaged. See "Storage layout and limits".

**Memory note:** The host has about 15 GiB RAM. With the guest allocated 10 GB, the first
post-boot snapshot showed about 3.2 GiB available to the host. This worked during validation,
but avoid running unnecessary heavy workloads alongside Windows and monitor `free -h` /
`docker stats`. If the host becomes unstable, lower `CPU_CORES` to `3` or `RAM_SIZE` to `9G`.

## One-time local requirements

- Windows with Microsoft Remote Desktop (`mstsc.exe`)
- GitHub CLI (`gh`) installed and authenticated to the account that owns
  this Codespace
- Codespaces permission for GitHub CLI. If needed, run:
  `gh auth refresh -s codespace`

## Start Windows and connect

1. Download both `connect/PC-Free-Test-Connect.cmd` and
   `connect/PC-Free-Test-Connect.ps1` from this branch into the same folder
   on your Windows computer.
2. Run `PC-Free-Test-Connect.cmd`. Keep the PowerShell file beside it.
3. The launcher checks and starts the active destination Codespace if it is
   stopped.
4. It updates the workspace from the `reduce-disk-usage` branch and runs
   `scripts/start-test.sh`.
5. The startup helper reuses `windows-test-data/data.img`; it does not
   delete, recreate, or reinstall the Windows guest disk.
6. The launcher creates private tunnels for the web viewer
   (`http://127.0.0.1:8807/`) and RDP (`127.0.0.1:13389`), then opens
   Microsoft Remote Desktop.

Sign in to the guest as `Free-PC` using the password configured inside that
Windows installation. The launcher does not need to know or store the Windows
password; the RDP client may remember it locally. Keep the launcher/tunnel
processes running while connected.

## Ports and storage layout

| Purpose | Guest/container port | Codespace published port | Local port |
|---|---:|---:|---:|
| Web viewer | 8006 | 18006 | 8807 |
| RDP | 3389 | 13389 | 13389 |

The guest disk and related VM state are stored in
`/workspaces/PC-Free/windows-test-data/`. The Compose file is
`windows-test.yml`; credentials are held in the local `.env` file. These
local files are intentionally excluded from Git.

## Compose template

`windows-test.example.yml` is a credential-free template for the local `windows-test.yml`.
It was written from the validated configuration, so compare it with the file that is actually
in use before replacing anything:

```bash
diff windows-test.example.yml windows-test.yml
```

For a new Codespace, copy it and then create `.env` from `.env.example`:

```bash
cp windows-test.example.yml windows-test.yml
cp .env.example .env && chmod 600 .env
```

## Storage layout and limits

| Location | Size | Survives Codespace stop? | Use for |
|---|---|---|---|
| `/workspaces` (`windows-test-data/`, Windows `C:`) | 32 GB | Yes | Windows system, installed programs, data you cannot recreate |
| `/var/lib/docker` | on the 32 GB volume | Yes | Docker images (about 1 GB for `dockurr/windows`) |
| `/tmp` (scratch disk, Windows `S:`) | about 118 GB total | **No, may be cleared** | Downloads, caches, temporary files, large recreatable data |

Guidelines for the persistent volume (`/workspaces`):

- Keep at least 8 GB free. Below about 5 GB, stop large downloads and installs in Windows.
- The 64 GB virtual size is a ceiling the host cannot honor. Do not grow the guest disk and do
  not fill `C:` beyond what the host can hold.
- Free space deleted inside Windows only returns to the host if TRIM reaches the image. After
  cleaning up in Windows, run `Optimize-Volume -DriveLetter C -ReTrim -Verbose` and compare
  `sudo ls -lhs windows-test-data` before and after. Do not use `sdelete -z`: it inflates the
  sparse image to its full virtual size.
- Do not run broad Docker cleanup (`docker system prune -a`) as a way to free space; see the
  data safety rules below.

Safe cleanup inside Windows: `DISM /Online /Cleanup-Image /StartComponentCleanup /ResetBase`,
`powercfg -h off`, deleting `Windows.old` and `C:\Windows\SoftwareDistribution\Download`,
and moving downloads and caches to the scratch disk.

## Optional scratch disk (`S:`, disposable)

The template adds a second virtual disk (`DISK2_SIZE: "40G"`) stored under
`/tmp/windows-test-scratch`, mounted into the container as `/storage2`. It is sparse, so it only
uses host space as Windows writes to it. Docker creates the host directory automatically on the
first start.

**Everything on `S:` is disposable.** When `/tmp` is cleared, the container recreates an empty
scratch disk and Windows sees it as blank. Never keep the only copy of anything there.

Enable it on the existing VM:

1. Shut Windows down from the Start menu and confirm the container has exited:
   `docker inspect pc-free-windows-test --format 'Status={{.State.Status}}'`
2. Add `DISK2_SIZE: "40G"` under `environment:` and
   `- /tmp/windows-test-scratch:/storage2` under `volumes:` in the local `windows-test.yml`.
3. Start with the usual launcher (or `bash scripts/start-test.sh`), which recreates the
   container with the new disk.
4. In Windows, copy `scripts/windows/init-scratch-disk.ps1` to
   `C:\ProgramData\PC-Free\init-scratch-disk.ps1`, run it once from an elevated PowerShell and
   check that `S:` exists.
5. Register it so `S:` is recreated automatically after `/tmp` is cleared:

   ```powershell
   $action  = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument '-NoProfile -ExecutionPolicy Bypass -File C:\ProgramData\PC-Free\init-scratch-disk.ps1'
   $trigger = New-ScheduledTaskTrigger -AtStartup
   Register-ScheduledTask -TaskName 'PC-Free-InitScratchDisk' -Action $action -Trigger $trigger -User 'SYSTEM' -RunLevel Highest
   ```

6. Move only disposable things to `S:` (Downloads, Temp, browser and application caches). If you
   also move the paging file there, Windows normally falls back to a temporary paging file on
   `C:` when `S:` is missing at boot; test one restart before relying on it.

The script initializes a disk only when exactly one disk is blank (RAW) and `S:` does not
exist, so it never touches the system disk.

## Monitoring storage

`scripts/storage-check.sh` is read-only. It prints free space for `/workspaces` and `/tmp`, the
space the Windows disk files really use on the host, and memory. It exits with status 1 when
free space on `/workspaces` is below `WARN_GB` (8 GB by default):

```bash
bash scripts/storage-check.sh
WARN_GB=10 bash scripts/storage-check.sh
```

Run it before large installs or downloads, and now and then after Windows updates.

## Safe shutdown and restart behavior

The validated test container is configured with Docker restart policy
`no`. This is intentional: shutting down Windows from inside the guest must
not cause Docker to start the Windows VM again automatically.

1. Shut Windows down from inside the guest using the Windows Start menu
   (Power → Shut down).
2. In the Codespace terminal, verify the container state and restart policy:

   ```bash
   docker inspect pc-free-windows-test --format 'Status={{.State.Status}} | RestartPolicy={{.HostConfig.RestartPolicy.Name}}'
   ```

3. The expected result is:

   ```text
   Status=exited | RestartPolicy=no
   ```

4. Leave the Codespace running if you only want Windows to remain off.
   Do not stop the Codespace unless you also intend to suspend the development
   environment.

To start Windows again, run the local `PC-Free-Test-Connect.cmd` launcher.
It checks/starts the Codespace when necessary, updates the workspace branch,
runs `scripts/start-test.sh`, reuses the existing `windows-test-data/data.img`,
and waits for the guest RDP service before opening Remote Desktop.

Do not change the restart policy to `unless-stopped` for this test setup:
that policy can relaunch the container after a Windows guest shutdown.

## Persistence and backup

- Codespace `/workspaces` is the persistent location for the repository and
  `windows-test-data`.
- Docker's runtime storage is separate and may be recreated after a Codespace
  stop/resume or rebuild. Recreate the container from the existing Compose
  configuration; do not reinstall Windows if the guest disk is present.
- A backup should be made only while the Windows guest and its container are
  stopped. Verify the backup before considering it usable.
- Keep backups outside the guest-data directory and never commit virtual disks
  or credentials to Git.
- **Backup status: not done yet.** No independent copy of `data.img` exists. Check the
  Codespace retention period at https://github.com/settings/codespaces: an unused Codespace is
  deleted automatically after that period, and the Windows disk would go with it.

## Data safety rules

Never run these commands against the active destination:

- `docker compose down -v`
- `docker system prune --volumes` or `docker system prune -a --volumes`
- `docker volume prune`
- Any command that deletes `windows-test-data/` or `data.img`

Do not use Rebuild or Delete as a troubleshooting shortcut. Rebuilds can
discard files outside the persistent workspace. Do not delete this Codespace: it holds the
only copy of the Windows disk until an independent verified backup exists and the owner
explicitly decides otherwise.
