# Current PC-Free Windows test VM: installation, launcher, storage, and recovery

> **Current source of truth for the active `windows-test` Codespaces setup.**
> This guide describes the `main`-branch test VM using `windows-test.yml`,
> `windows-test-data/`, web port `18006`, and RDP port `13389`.
> It supersedes the older `CODESPACES-PERSISTENCE.md` and
> `LIGHTWEIGHT-CODESPACE-LAUNCHER.md` instructions for this specific setup.
> Those files describe earlier configurations and are retained as historical references.

Last updated: 15 December 2026.

## 1. Current architecture and verified settings

| Component | Current setting |
|---|---|
| Repository | `HadiJa2/PC-Free` |
| Active workspace | `/workspaces/PC-Free` |
| Active branch | `main` (the launcher detects the checked-out branch; it does not hard-code it) |
| Dev container | Ubuntu 24.04 base, Docker-in-Docker and SSHD features |
| Codespace machine used by the lightweight test guide | 4 vCPU / 16 GB RAM |
| Workspace storage | 32 GB |
| Windows container | `pc-free-windows-test` |
| Compose service | `windows-test` |
| Compose file | Local `windows-test.yml`; template `windows-test.example.yml` |
| Private environment file | Local `.env`; template `.env.example` |
| Persistent Windows directory | `/workspaces/PC-Free/windows-test-data/` |
| Primary Windows disk | `windows-test-data/data.img` |
| Docker data root in the documented lightweight setup | `/var/lib/docker` |
| Guest RAM / CPU | `10G` / `4` vCPU |
| Primary virtual disk limit | `64G` |
| Optional scratch disk limit | `40G` |
| Web viewer | Container port `8006`, Codespace port `18006`, local launcher port `18006` |
| RDP | Container port `3389`, Codespace port `13389`, local launcher port `13389` |
| Docker restart policy | `no` |

The lightweight migration measurements recorded on 3 December 2026 were approximately
13 GB of host allocation for the Windows directory, with 15 GB free on the 32 GB
workspace volume. A later environment snapshot also showed about 15 GB free.
These are snapshots, not guaranteed capacity: run `bash scripts/storage-check.sh`
before large Windows updates, downloads, or installations.

The Windows disk's virtual capacity is not the same as the number of bytes it consumes
on the Codespace host. Use both `ls -lh` (apparent file size) and `du -h`
(actual allocated host space) when checking it.

## 2. First-time setup in a Codespace

### 2.1 Create the Codespace

Create a Codespace for `HadiJa2/PC-Free` on `main`. The lightweight test configuration
was validated on a 4-vCPU / 16-GB machine with a 32-GB workspace. The guest is configured
for 4 vCPU and 10 GB RAM; do not use a machine with fewer than 4 vCPU or insufficient
memory for the guest plus the Linux host.

After the Codespace opens:

```bash
cd /workspaces/PC-Free
nproc
free -h
df -h /workspaces /tmp
docker info --format 'DockerRootDir={{.DockerRootDir}}'
test -e /dev/kvm && echo "KVM available"
```

For the documented layout, Docker's data root is `/var/lib/docker` on persistent
Codespace storage. If the reported Docker root differs, do not assume the storage
measurements in this guide apply; investigate before proceeding.

### 2.2 Create local-only configuration

```bash
cd /workspaces/PC-Free
cp .env.example .env
cp windows-test.example.yml windows-test.yml
chmod 600 .env
```

Edit `.env` and set non-empty values for:

- `WINDOWS_USERNAME`
- `WINDOWS_PASSWORD`

Use strong credentials. Never paste credentials into chat, commit them, or put them
in a tracked Compose file. Both `.env` and `windows-test.yml` are intentionally
ignored by Git. The repository template is safe to commit; the local copies are not.

Before the first start, confirm the required persistent directory and disk status:

```bash
ls -lah windows-test-data/
ls -lh windows-test-data/data.img
du -h windows-test-data/data.img
```

**Important:** if this is an existing Windows installation, `data.img` must already
exist. If it is missing, stop here and recover/restore the original Windows data first.
Do not start Compose expecting it to discover the old installation elsewhere; the
container may create a fresh Windows disk.

### 2.3 Compose settings

The committed `windows-test.example.yml` is the template for the local `windows-test.yml`.
Its important settings are:

- Image: `dockurr/windows`
- Service: `windows-test`
- Container name: `pc-free-windows-test`
- `VERSION: "10"`
- `RAM_SIZE: "10G"`
- `CPU_CORES: "4"`
- `DISK_SIZE: "64G"`
- `DISK2_SIZE: "40G"`
- `LOSSY: "Y"`
- Persistent bind mount: `./windows-test-data:/storage`
- Disposable scratch bind mount: `/tmp/windows-test-scratch:/storage2`
- Port mappings: `18006:8006` and `13389:3389`
- Restart policy: `"no"`

Keep the service name, container name, bind mounts, ports, and restart policy consistent
with the template. In particular, changing the service name can cause Compose to treat
the service as a different project service; changing the restart policy can cause Docker
to relaunch the VM after Windows itself has shut down.

Check the local configuration before starting:

```bash
docker compose --env-file .env -f windows-test.yml config --quiet
```

## 3. Windows data persistence: what is safe and what is disposable

There are two different disks presented to Windows:

### Persistent system disk (Windows C:)

- Host path: `/workspaces/PC-Free/windows-test-data/`
- Container mount: `/storage`
- Main image: `windows-test-data/data.img`
- Contains Windows, installed applications, user profile, and important files.
- Stored in the Codespaces workspace and intended to survive a Codespace stop/resume.
- Back up the **entire** `windows-test-data/` directory, not only a guessed subset of files.
- Never delete, truncate, overwrite, format, or move this directory as a cleanup action.

### Disposable scratch disk (Windows S:)

- Host path: `/tmp/windows-test-scratch`
- Container mount: `/storage2`
- Configured virtual capacity: `40G`
- Intended for downloads, temporary files, browser/application caches, and other recreatable data.
- `/tmp` can be cleared when a Codespace stops or is rebuilt. Treat everything on S: as disposable.
- Never keep the only copy of personal files, installers, backups, or project data on S:.

The script `scripts/windows/init-scratch-disk.ps1` is designed to initialize the scratch
disk only when S: does not exist and exactly one disk is RAW. It must not be used as a
general disk-initialization script. The documented scheduled task runs it at Windows
startup so a blank scratch disk can be initialized again after `/tmp` is recreated.
Do not manually initialize disks unless the disk identity has been positively verified.

## 4. Storage management and reducing workspace usage

The persistent workspace is limited. Keep at least **8 GB free** on `/workspaces`.
Below about **5 GB free**, stop large downloads, Windows updates, and application installs
until space has been recovered safely.

### 4.1 Check usage before changing anything

```bash
bash scripts/storage-check.sh
df -h /workspaces /tmp
docker system df
ls -lhs windows-test-data/
du -h windows-test-data/
```

`scripts/storage-check.sh` is read-only. It reports filesystem capacity, the actual
allocated size of the Windows disk files, and host memory. Its default warning threshold
is 8 GB; it exits with status 1 when free workspace space is below that threshold.

### 4.2 Move recreatable data to S:

Move only disposable/re-downloadable data to S:, for example:

- Downloads and temporary installers after installation
- Browser caches
- Application caches
- Temporary build or extraction directories
- Large files that have another verified copy

Do not move Windows system directories, the user profile, installed program directories,
or the only copy of user documents to S:.

### 4.3 Reclaim space inside Windows

After verifying what is taking space, possible cleanup actions include:

- Remove obsolete Windows update downloads from
  `C:\Windows\SoftwareDistribution\Download`.
- Remove `Windows.old` only when rollback to the previous Windows installation is no
  longer required.
- Disable hibernation with `powercfg -h off` only if hibernation is not needed.
- Run component cleanup from an elevated terminal:
  `DISM /Online /Cleanup-Image /StartComponentCleanup`.

The optional `/ResetBase` switch permanently prevents uninstalling the updates that are
currently installed. Use it only if that rollback ability is intentionally being given up.

After deleting data inside Windows, run the following in an elevated PowerShell window
to request TRIM for C::

```powershell
Optimize-Volume -DriveLetter C -ReTrim -Verbose
```

Then compare host allocation:

```bash
du -h windows-test-data/data.img
ls -lh windows-test-data/data.img
```

TRIM/reclamation depends on the guest filesystem, virtual disk, and host filesystem;
do not assume that deleting files inside Windows immediately frees the same amount
of Codespaces workspace space.

**Never run `sdelete -z` on the sparse Windows image.** Zero-filling free space can
inflate the sparse image toward its full virtual capacity and exhaust the Codespace disk.

### 4.4 Docker cleanup

Docker images and layers also consume storage. Inspect first with `docker system df`.
Do not use broad prune commands as a shortcut. In particular, do not run:

- `docker system prune -a`
- `docker system prune --volumes`
- `docker volume prune`
- `docker compose down -v`

These can remove resources needed by the VM or other work. Never remove the persistent
bind-mounted `windows-test-data/` directory.

## 5. Current one-click Windows launcher (local Windows computer)

The current launcher used in the PC-Free2 workflow is the pair:

- `PC-Free-Connect.cmd`
- `PC-Free-Connect.ps1`

Keep both files in the same folder. The CMD file invokes the PowerShell script. The
current launcher files are maintained separately from the older, tracked
`connect/PC-Free-Connect.*` files in this repository; those tracked files contain an
older static-Codespace workflow and must not be substituted for the current launcher
without deliberately reconciling the versions.

### 5.1 Local prerequisites

On the Windows computer:

1. Install GitHub CLI (`gh`).
2. Sign in to the GitHub account that owns the Codespace:

   ```powershell
   gh auth login
   gh auth refresh -s codespace
   gh auth status
   ```

3. Confirm Microsoft Remote Desktop (`mstsc.exe`) is available.
4. Keep `PC-Free-Connect.cmd` and `PC-Free-Connect.ps1` beside each other.
5. Double-click `PC-Free-Connect.cmd`. Administrator privileges are not normally required.

### 5.2 Codespace selection and startup

The current launcher:

1. Lists Codespaces belonging to `HadiJa2/PC-Free`.
2. Reuses the previously selected Codespace name saved locally at
   `%LOCALAPPDATA%\PC-Free\selected-codespace.txt`, if it still exists.
3. Automatically selects the only candidate when exactly one exists.
4. If multiple candidates exist, displays them and lets the user choose. The selection
   is saved for the next run.
5. Checks the Codespace state through GitHub.
6. Handles the shutdown/start race:
   - If the state is `ShuttingDown`, it waits for the transition instead of immediately
     issuing another start request.
   - It requests a start only after GitHub reports `Shutdown`.
   - If GitHub returns HTTP 409 / “already running”, it treats this as a possible
     concurrent state transition and checks the authoritative state again.
   - It allows up to three start attempts and waits for `Available`, with a maximum
     overall wait of about 15 minutes.
7. Stops only old `gh.exe` tunnel processes that match this selected Codespace and the
   launcher's expected port-forward commands. It does not intentionally terminate
   unrelated tunnels.

If GitHub reports an unexpected state or the Codespace does not become Available within
the timeout, the launcher stops with an error. Check the Codespaces page before retrying.

### 5.3 Safe workspace update

After the Codespace is Available, the launcher connects over SSH and:

- Verifies that the workspace origin is `HadiJa2/PC-Free`.
- Detects the currently checked-out branch instead of hard-coding a branch name.
- Refuses to update a detached HEAD.
- Refuses to pull when the working tree has uncommitted changes.
- Runs `git pull --ff-only origin <current-branch>`.

It does not stash, reset, discard, or overwrite local changes. If it reports a dirty
workspace, inspect and intentionally commit or back up those changes before running
the launcher again.

### 5.4 Windows startup and health checks

The launcher runs:

```bash
bash /workspaces/PC-Free/scripts/start-test.sh
```

The helper:

- Requires local `.env` and `windows-test.yml`.
- Checks that `WINDOWS_USERNAME` and `WINDOWS_PASSWORD` are set and not example placeholders.
- Checks `/dev/kvm`, Docker availability, and Compose configuration.
- Leaves the container untouched if `pc-free-windows-test` is already running.
- If the container is stopped, reuses `windows-test-data/data.img` when it exists.
- Does not delete or format the Windows disk.
- Waits for the container log message `Windows started successfully`.
- Waits for TCP port `13389` to respond.

If the data image is absent, the helper warns that a fresh Windows installation may begin.
For an existing installation, stop and restore the disk before proceeding; do not accept
a fresh install as a recovery method.

### 5.5 Web and RDP tunnel sequence

The launcher then:

1. Starts a private GitHub CLI tunnel from Codespace port `18006` to local port
   `18006`.
2. Checks that `http://127.0.0.1:18006/` returns an HTTP response.
3. Opens the web/noVNC viewer in the browser.
4. Waits for the RDP service to complete an X.224 protocol negotiation from inside
   the Codespace.
5. Starts a private tunnel from Codespace port `13389` to local port `13389`.
6. Starts `mstsc.exe /v:127.0.0.1:13389`.

The tunnel processes are started as hidden background `gh.exe` processes and must remain
running while using RDP. If a local port is already owned by an unrelated process, the
launcher stops rather than taking over that port.

**Important distinction:** a successful TCP or X.224 check proves that the RDP service
is responding; it does not prove that Windows has finished signing in or rendered the
desktop. If RDP shows a black or incomplete screen, wait until the full desktop is
visible in the web viewer before completing/accepting the RDP session.

### 5.6 Web viewer session prompt

During the handoff from the web viewer to native RDP, the web viewer may display a
message that another session is connecting and ask whether to forcibly close the
existing session. In the currently tested workflow, choose **No** so the RDP session can
take over. Automatic browser-window closure is **not implemented**; it is a deferred
launcher improvement and should not be assumed to happen.

On first RDP connection, Windows may also show its normal guest sign-in and certificate
confirmation prompts. These are not bypassed by the launcher.

## 6. Safe daily operation

### Start

Run `PC-Free-Connect.cmd` on the local Windows computer. It selects/starts the Codespace,
updates the clean active branch, starts Windows using the existing disk, and opens the
web viewer and RDP client.

### Shut down Windows

1. Shut Windows down from inside the guest: Start → Power → Shut down.
2. In the Codespace terminal, verify:

   ```bash
   docker inspect pc-free-windows-test --format 'Status={{.State.Status}} | RestartPolicy={{.HostConfig.RestartPolicy.Name}}'
   ```

3. Expected state after a completed guest shutdown:

   ```text
   Status=exited | RestartPolicy=no
   ```

Do not change the restart policy to `unless-stopped`; it can restart the VM after
Windows shuts down.

If you only want Windows off but want to keep the Codespace available, leave the
Codespace running. If you stop the Codespace as well, the persistent workspace disk
should remain, but the disposable `/tmp` scratch disk may be cleared.

## 7. Backup and migration rules

- The Windows guest and its container must be fully shut down before copying the disk.
- Copy the entire `windows-test-data/` directory, preserving sparse-file allocation.
- Never copy a live `data.img` while Windows is writing to it.
- Verify the destination copy (file size and preferably a checksum) before treating it
  as a backup.
- Keep at least one independent backup outside the source Codespace before deleting or
  rebuilding that Codespace.
- Do not use Git commits, Git LFS, or the repository itself as the storage location for
  the live Windows disk or `.env`.
- For a future Codespace-to-Codespace migration, copy directly between the two stopped
  Codespaces if possible; keep the source disk intact until the destination boots and
  the desktop, applications, and user files have been verified.

## 8. Known documentation/configuration drift

The following repository files still contain older settings and should not override this
guide:

1. `docs/CODESPACES-PERSISTENCE.md` documents the earlier `windows-data/` layout,
   `windows` container, Docker under `/tmp/docker-data`, and ports 8006/3389.
2. `docs/LIGHTWEIGHT-CODESPACE-LAUNCHER.md` documents a historical
   `reduce-disk-usage` branch, a different Codespace name, and a launcher named
   `PC-Free-Test-Connect`. Its storage and scratch-disk notes were used as source
   material for this current guide, but its branch/name/launcher steps are not the
   current workflow.
3. `.devcontainer/devcontainer.json` currently lists `forwardPorts: [8006]`, while
   the active Compose mapping and launcher use Codespace port 18006 for the web viewer
   and 13389 for RDP. The launcher explicitly creates the tunnels; do not infer the
   current local ports from `forwardPorts`.
4. `scripts/measure.sh` still contains legacy references to container `windows`,
   directory `windows-data/`, and port 3389. It is not yet a reliable diagnostic for
   the current `pc-free-windows-test` layout. Use `scripts/storage-check.sh` for
   read-only storage checks; inspect `docker stats pc-free-windows-test` and the
   matching container logs for current VM diagnostics.

When any of these files are updated, keep their names, service names, mount paths,
ports, and container identifiers consistent with this guide and the active Compose
configuration.

## 9. Critical data-loss warnings

Never run these against the current Windows installation unless intentionally erasing it:

- `docker compose down -v`
- `docker system prune --volumes` or `docker system prune -a --volumes`
- `docker volume prune`
- `rm -rf windows-test-data`
- `rm windows-test-data/data.img`
- `truncate`, `mkfs`, or formatting commands against the Windows disk
- Rebuild/Delete of the only Codespace as a troubleshooting shortcut

The persistent Windows disk is user data, not a disposable Docker cache. If unsure whether
a command affects `windows-test-data/`, do not run it until its target and effect have
been checked.
