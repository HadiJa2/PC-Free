# New Windows Codespace launcher

This launcher targets only the new West Europe Codespace `cautious-palm-tree-xr4x64x5rpgpcpjgp` and the new Windows VM.

## Files
- `connect/PC-Free-Connect-New.cmd`
- `connect/PC-Free-Connect-New.ps1`
- `scripts/start-windows-new.sh`

Copy the CMD and PS1 files to the same folder on the local Windows computer, then run the CMD file. The launcher requires GitHub CLI authenticated with Codespaces scope and Microsoft Remote Desktop.

The remote helper is deliberately separate from `scripts/start-test.sh`: it uses `windows-new.yml`, container `pc-free-windows-new`, and the existing `windows-new-data/data.qcow2` disk. It refuses to start if the compose file, data directory, or qcow2 disk is absent, and checks the existing container's `/storage` mount before reusing it.

Ports: Web Viewer 18006, RDP 13389. The older Codespace and its disk are not selected, modified, or deleted by this launcher.

## Important
The local launcher pair currently used on the PC is maintained outside the repository. This new pair is provided separately so the existing local files and old tracked launcher are not overwritten. Do not use the legacy `connect/PC-Free-Connect.ps1` for this new VM.
