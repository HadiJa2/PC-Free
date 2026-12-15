# PC-Free - Windows 10 in GitHub Codespaces | Run Windows 10 Free in Browser

Run a complete Windows 10 environment in your browser using Docker and GitHub Codespaces. Free, fast, and no installation required.

> **Codespaces persistence note:** The tested setup stores the Windows installation in the persistent workspace at `windows-data/`, while Docker's runtime may be recreated after a Codespace stop. Follow the [Codespaces persistence and recovery guide](docs/CODESPACES-PERSISTENCE.md) before stopping or resuming a Codespace. Use [`windows10.example.yml`](windows10.example.yml) and [`.env.example`](.env.example) as safe templates.

[![GitHub stars](https://img.shields.io/github/stars/jephersonRD/pc-free?style=social)](https://github.com/jephersonRD/pc-free/stargazers)
[![GitHub forks](https://img.shields.io/github/forks/jephersonRD/pc-free?style=social)](https://github.com/jephersonRD/pc-free/network/members)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Docker](https://img.shields.io/badge/docker-%230db7ed.svg?style=flat&logo=docker&logoColor=white)](https://www.docker.com/)
[![Windows 10](https://img.shields.io/badge/Windows-10-0078D6?style=flat&logo=windows&logoColor=white)](https://www.microsoft.com/windows)

**[🇪🇸 Español](#español)** • **[🚀 Quick Start](#quick-start-run-windows-10-in-5-minutes)** • **[📖 Documentation](#documentation)** • **[🐛 Report Bug](https://github.com/jephersonRD/pc-free/issues)**

![Windows 10 Desktop in Browser](./images/windows10-desktop.png)

---

## What is PC-Free?

PC-Free is an open-source project that lets you run Windows 10 directly in your web browser using GitHub Codespaces and Docker. No local installation, no powerful hardware required, completely free.

### Key Benefits

- ✅ **100% Free** - No hidden costs or subscriptions
- ✅ **Browser-Based** - Access Windows from any device
- ✅ **5-Minute Setup** - Deploy Windows 10 in minutes
- ✅ **No PC Required** - Run Windows without owning a Windows PC
- ✅ **Docker Container** - Isolated, secure, and portable
- ✅ **Persistent Data** - Your files and apps survive restarts
- ✅ **Open Source** - MIT licensed, community-driven

---

## Table of Contents

- [Features](#features)
- [Use Cases](#use-cases---when-to-use-pc-free)
- [Quick Start](#quick-start-run-windows-10-in-5-minutes)
- [System Requirements](#system-requirements)
- [Installation Guide](#guía-rápida)
- [Usage Instructions](#usage-instructions)
- [Configuration Options](#configuration-options)
- [FAQ](#frequently-asked-questions-faq)
- [Troubleshooting](#troubleshooting-common-issues)
- [Contributing](#contributing)
- [License](#license)

---



## Comparison: PC-Free vs Alternatives

Compare PC-Free with other Windows cloud solutions:

| Feature | PC-Free | Azure Virtual Desktop | AWS WorkSpaces | Local VM |
|---------|---------|----------------------|----------------|----------|
| **Monthly Cost** | ✅ $0 (Free) | ❌ $31-100+ | ❌ $25-75+ | ✅ $0 (Free) |
| **Setup Time** | ⚡ 5 minutes | ⏱️ 30+ minutes | ⏱️ 30+ minutes | ⏱️ 15-30 minutes |
| **Hardware Required** | ✅ None | ✅ None | ✅ None | ❌ Powerful PC needed |
| **Browser Access** | ✅ Yes | ✅ Yes | ✅ Yes | ⚠️ Limited |
| **Open Source** | ✅ Yes | ❌ No | ❌ No | ⚠️ Partial |
| **Data Persistence** | ✅ Yes | ✅ Yes | ✅ Yes | ✅ Yes |

---

## Quick Start: Run Windows 10 in 5 Minutes

> **Current tested Codespaces test-VM setup:** use the [current Windows test VM and launcher runbook](docs/CURRENT-WINDOWS-TEST-SETUP.md). It documents the active `windows-test-data/` disk, local `windows-test.yml`/`.env`, the lightweight scratch-disk layout, and the current PC-Free2 one-click launcher. The older persistence and lightweight launcher guides are historical for this setup.

### Method 1: One-Click GitHub Codespaces (Recommended)

The fastest way to get Windows 10 running in your browser:

1. **Fork this repository** - Click "Fork" button at top right
2. **Open Codespace** - Click "Code" → "Codespaces" → "Create codespace on main"
3. **Wait for setup** - Environment loads automatically (~2 minutes)
4. **Follow the Guía Rápida below**

### Method 2: Manual Docker Setup

For local Docker installation, see the complete guide below.

---

## Guía Rápida

For the tested GitHub Codespaces setup, use the maintained templates:

- [Compose configuration template](windows10.example.yml)
- [Environment template](.env.example)
- [Full Codespaces persistence, shutdown, and recovery guide](docs/CODESPACES-PERSISTENCE.md)
- [One-click launcher for the lightweight Codespace test](docs/LIGHTWEIGHT-CODESPACE-LAUNCHER.md)

Create private local configuration files with:

```bash
cp .env.example .env
cp windows10.example.yml windows10.yml
chmod 600 .env
```

Edit `.env` with your own Windows credentials. Never commit `.env` or the Windows disk directory.

> **Important:** The Windows disk must be mounted from the persistent workspace using `./windows-data:/storage`. Do not use the old named-volume or `/tmp` disk examples for this Codespaces configuration.
 
---

## System Requirements

### For GitHub Codespaces (Recommended)

- GitHub account (free tier supported)
- Modern web browser (Chrome 90+, Firefox 88+, Edge 90+, Safari 14+)
- 10GB+ available Codespace storage
- Stable internet connection (2 Mbps+ recommended)

### For Local Docker Installation

- Docker Engine 20.10 or higher
- 20GB+ free disk space
- 8GB+ RAM (16GB recommended)
- KVM support (Linux hosts) or Hyper-V (Windows hosts)
- Operating System: Linux, macOS, or Windows 10/11 Pro

---

## Usage Instructions

### Start Windows Environment

Start or recreate the Windows container using the persistent workspace disk:

```bash
bash scripts/start.sh
```

The helper validates `.env` and Compose configuration, then waits for a success message generated after this start. It never deletes `windows-data/`. You can also use `docker compose -f windows10.yml up -d` directly.

### Stop Windows Environment

First shut Windows down from inside the guest (Start → Power → Shut down). Then run:

```bash
bash scripts/stop.sh --windows-shutdown-confirmed
```

The confirmation flag is deliberate: Docker stopping a container is not the same as requesting a Windows guest shutdown. The helper will refuse to stop the container without that confirmation.

### Restart Windows

Restart the container (useful after freezes):

```bash
docker restart windows
```

### View Container Logs

Monitor Windows container activity:

```bash
docker logs -f windows
```

For a read-only resource snapshot while Windows is slow, run `bash scripts/measure.sh`.

Press Ctrl+C to exit log view.

### Remove the container (keep Windows data)

If you only intend to recreate the container, do not use `down -v`. Stop/remove the container without deleting the bind-mounted `windows-data/` directory. Read the [persistence and recovery guide](docs/CODESPACES-PERSISTENCE.md) first.

**⚠️ Data-loss warning:** Never run `docker compose down -v`, delete `windows-data/`, or remove its disk image unless you intentionally want to erase the Windows installation.

---

## Configuration Options

### Customize System Resources

Edit `windows10.yml` to adjust resources:

```yaml
environment:
  VERSION: "10"              # Windows version (10 or 11)
  RAM_SIZE: "3G"            # Tested on a 2-vCPU / 8-GB Codespace
  CPU_CORES: "2"            # Do not exceed the Codespace vCPU count
  DISK_SIZE: "64G"          # Virtual disk size
  USERNAME: ${WINDOWS_USERNAME}
  PASSWORD: ${WINDOWS_PASSWORD}
```

### Switch to Windows 11

Change Windows version in environment:

```yaml
environment:
  VERSION: "11"  # Windows 11
```

### Enable RDP Access

Add RDP port mapping for native Remote Desktop:

```yaml
ports:
  - "8006:8006"    # Web interface (noVNC)
  - "3389:3389"    # RDP protocol
```

Connect using RDP client: `localhost:3389`

### Adjust Performance Settings

The tested template uses `RAM_SIZE: "3G"` and `CPU_CORES: "2"` on a 2-vCPU / 8-GB Codespace. Do not allocate more CPU cores or memory to the guest than the Codespace can provide. Run `bash scripts/measure.sh` while Windows is slow and compare the results with a normal period before changing resources. Higher performance may require a larger Codespaces machine and may consume free usage hours faster.

`LOSSY: "Y"` affects the web/noVNC viewer encoding; it does not improve RDP performance.

---

## Screenshots

### Windows 10 Desktop Interface
![Windows 10 Desktop](./images/windows10-desktop.png)

### Windows 11 Alternative
![Windows 11 About](./images/windows11-about.png)

### Browser-Based Access
![Browser Interface](./images/browser-interface.png)

---

## Frequently Asked Questions (FAQ)

### How long does Windows take to boot?

- **Initial boot**: 5-10 minutes (downloading Windows image)
- **Subsequent boots**: 2-3 minutes

### Can I install additional software?

Yes! Installed software and files persist on the Windows virtual disk stored in the workspace bind mount, including after the tested Codespace stop/resume cycle.

### Does this work on GitHub free tier?

Yes! GitHub free tier includes 60 hours/month of Codespaces, which is sufficient for regular testing and development work.

### Can I use this for gaming?

Limited. Codespaces don't have GPU acceleration. Light, older games may work, but modern 3D games won't run well.

### Is this legal to use?

Yes, provided you have a valid Windows license. This uses official Windows installation methods. Check Microsoft's licensing terms for your use case.

### How secure is this setup?

Your Windows environment runs in an isolated Docker container within your GitHub Codespace. Keep forwarded ports private and use the authenticated GitHub CLI tunnel for RDP.

### Can I access my files from outside?

In the tested Codespaces setup, Windows files and applications persist because the guest disk is stored in the workspace directory and bind-mounted at `/storage`. Docker containers and images may need to be recreated after a Codespace stop.

### What internet speed do I need?

Minimum 2 Mbps for basic usage. 5+ Mbps recommended for smooth experience. Initial setup requires downloading ~4GB Windows image.

---

## Troubleshooting Common Issues

### Windows Container Won't Start

Check Docker logs for errors:

```bash
docker logs windows
```

Verify KVM access (Linux):

```bash
ls -la /dev/kvm
```

### Slow Performance Issues

1. Run `bash scripts/measure.sh` during the slowdown and save the output
2. Compare CPU, memory PSI, and IO PSI with a normal period
3. Try RDP rather than the web viewer if the web viewer is sluggish
4. If host and container resources show little pressure, investigate the RDP tunnel, local network, and client device; low resource use alone does not prove a network bottleneck

### Cannot Access Port 8006

1. Open the Codespaces **Ports** tab.
2. Open port 8006 using its private forwarded URL (do not make it public).
3. If the port is not listed, use the Ports tab to forward 8006.
4. Check firewall settings if using local Docker.

### Storage Full Error

Inspect disk usage before considering any cleanup:

```bash
df -h /workspaces /tmp
docker system df
```

`windows-data/` contains the Windows installation. Never delete it. Avoid broad cleanup commands such as `docker system prune -a` unless you understand exactly what will be removed. See the [Codespaces persistence guide](docs/CODESPACES-PERSISTENCE.md) first.

### Container Keeps Restarting

Check if KVM is available:

```bash
# Linux
ls -l /dev/kvm

# If not available, may need to enable KVM in BIOS
```

### Black Screen in Remote Desktop After Startup

RDP can become reachable before Windows has finished booting and displaying its desktop. Do not accept/complete the RDP connection just because the port is available.

1. Open the web/noVNC console and wait until the full Windows desktop is visible.
2. Only then accept/complete the connection in Microsoft Remote Desktop (Windows App).
3. If the web desktop is not ready, keep waiting there; do not restart Windows solely because RDP became available early.
4. Follow the [RDP startup sequence](docs/CODESPACES-PERSISTENCE.md#wait-for-the-web-desktop-before-accepting-the-rdp-session) for details.

---

## Roadmap - Upcoming Features

- [x] Windows 10 support
- [x] Docker Compose setup
- [x] Web interface (noVNC)
- [x] Persistent storage volumes
- [x] Windows 11 support
- [ ] One-click installer script
- [ ] GPU passthrough (local Docker)
- [ ] Audio support improvement
- [ ] Clipboard synchronization
- [ ] Pre-configured Windows templates
- [ ] Multiple Windows instances
- [ ] Automated backup system
- [ ] Performance optimization guide

[Vote for features →](https://github.com/jephersonRD/pc-free/discussions)

---

## Contributing

Contributions are welcome! Help improve PC-Free:

1. **Fork** the project repository
2. **Create** feature branch: `git checkout -b feature/AmazingFeature`
3. **Commit** changes: `git commit -m 'Add AmazingFeature'`
4. **Push** to branch: `git push origin feature/AmazingFeature`
5. **Open** a Pull Request

See [CONTRIBUTING.md](CONTRIBUTING.md) for detailed guidelines.

### Ways to Contribute

- 🐛 Report bugs and issues
- 💡 Suggest new features
- 📝 Improve documentation
- 🔧 Submit bug fixes
- ⭐ Star and share the project

---

## Community & Support

- 💬 [GitHub Discussions](https://github.com/jephersonRD/pc-free/discussions) - Ask questions
- 🐛 [Issue Tracker](https://github.com/jephersonRD/pc-free/issues) - Report bugs
- ⭐ [Star this repo](https://github.com/jephersonRD/pc-free) - Show support
- 👤 Follow [@jephersonRD](https://github.com/jephersonRD) for updates

---

## Documentation

- 📖 [Full Documentation](https://github.com/jephersonRD/pc-free/wiki)
- 🚀 [Advanced Setup Guide](https://github.com/jephersonRD/pc-free/wiki/Advanced-Setup)
- 🔧 [Troubleshooting Guide](https://github.com/jephersonRD/pc-free/wiki/Troubleshooting)
- 🎯 [Best Practices](https://github.com/jephersonRD/pc-free/wiki/Best-Practices)

---

## License

Distributed under the MIT License. See [LICENSE](LICENSE) file for more information.

---

## Acknowledgments

Special thanks to:

- [dockurr/windows](https://github.com/dockurr/windows) - Docker Windows image
- [GitHub Codespaces](https://github.com/features/codespaces) - Cloud development environment
- All our [amazing contributors](https://github.com/jephersonRD/pc-free/graphs/contributors)

---

## Support the Project

If PC-Free helped you, consider:

- ⭐ **Starring** this repository
- 🐦 **Sharing** on social media
- 📝 **Writing** a blog post about it
- 🤝 **Contributing** code or documentation

---

## 🇪🇸 Español

### Inicio Rápido en Español

1. Haz fork del repositorio
2. Abre en Codespace
3. Sigue la Guía Rápida arriba
4. Accede al puerto 8006

[Ver documentación completa →](https://github.com/jephersonRD/pc-free/wiki)

---

<div align="center">

**⭐ Star this repo if you found it helpful!**

Made with ❤️ for developers who need Windows without owning a PC

[⬆ Back to top](#pc-free---windows-10-in-github-codespaces--run-windows-10-free-in-browser)

</div>
