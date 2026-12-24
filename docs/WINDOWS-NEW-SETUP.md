# New Windows Codespace setup

This document covers the separate new Windows VM in the West Europe Codespace.
It does not replace the existing `windows-test` setup documented in
`CURRENT-WINDOWS-TEST-SETUP.md`.

## Fixed resources

- Compose file: `windows-new.yml` (local Codespace file; do not substitute `windows-test.yml`)
- Container: `pc-free-windows-new`
- Persistent directory: `windows-new-data/`
- Persistent Windows disk: `windows-new-data/data.qcow2`
- Web viewer: Codespace port `18006` (container port `8006`)
- RDP: Codespace port `13389` (container port `3389`)
- Compose restart policy: `no`

The new Windows installation has already booted successfully. Its data directory and
qcow2 disk are user data. Never delete, truncate, overwrite, format, move, or recreate
them as a troubleshooting shortcut. Keep the old Codespace and its Windows disk intact.

## Start and verify the new VM

From `/workspaces/PC-Free` run:

```bash
bash scripts/start-windows-new.sh
```

The helper is deliberately separate from `scripts/start-test.sh`. Before starting,
it requires the local Compose file and existing `windows-new-data/data.qcow2`.
For an existing container it verifies that `/storage` is mounted from the expected
persistent directory. It does not remove or recreate disk files. It waits for the
Windows boot log and RDP port 13389.

If the helper stops with an error, do not delete the disk or use the old test startup
script. Inspect the reported container state and logs first.

## Local PC-Free launcher

The local Windows launcher pair (`PC-Free-Connect.cmd` and `PC-Free-Connect.ps1`)
is maintained separately from the tracked legacy files under `connect/`. Its remote
startup command must invoke:

```powershell
bash /workspaces/PC-Free/scripts/start-windows-new.sh
```

It must target the West Europe Codespace and create private port forwards for remote
18006 to local 18006 and remote 13389 to local 13389. Do not use the legacy
`scripts/start.sh` or `scripts/start-test.sh` for this VM.

The tracked `connect/PC-Free-Connect.ps1` is an older static-Codespace launcher and is
not the user's separately maintained local launcher. Do not copy it over the local
launcher pair.
