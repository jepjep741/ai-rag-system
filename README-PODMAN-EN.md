# AI RAG System with Rootless Podman

This is a rootless Podman version of the AI RAG system. All containers run with user privileges without requiring root access.

## 🚀 Quick Start

```bash
# 1. Install and configure Podman (if not already installed)
./podman-setup.sh

# 2. Start the system
./podman-start.sh

# 3. Open in browser
http://localhost:3000
```

## 📋 Requirements

- Linux operating system (Ubuntu, Fedora, Debian, Arch, openSUSE)
- Podman 4.0 or newer
- podman-compose
- Python 3.8+
- 8GB RAM (16GB recommended)
- 20GB free disk space

## 🔧 Installation

### Automatic Installation

```bash
# Run the setup script
./podman-setup.sh
```

The script will:
- Install Podman and podman-compose
- Configure rootless settings
- Create necessary configuration files
- Test the installation

### Manual Installation

#### Ubuntu/Debian:
```bash
sudo apt-get update
sudo apt-get install -y podman podman-compose
```

#### Fedora:
```bash
sudo dnf install -y podman podman-compose
```

#### Arch Linux:
```bash
sudo pacman -Syu podman podman-compose
```

## 🔐 Rootless Configuration

### 1. Set subuid/subgid
```bash
sudo usermod --add-subuids 100000-165535 --add-subgids 100000-165535 $USER
```

### 2. Log out and back in

### 3. Ensure loginctl linger
```bash
loginctl enable-linger $USER
```

### 4. Verify rootless mode
```bash
podman info | grep rootless
# rootless: true
```

## 📦 Usage

### Start and Stop

```bash
# Start the system
./podman-start.sh

# Stop the system
./podman-stop.sh

# Management panel
./podman-manage.sh
```

### Management Script Features

Use `./podman-manage.sh` for full management:

- 🚀 Start/stop/restart system
- 📊 Show system status and resource usage
- 📜 View real-time logs
- 📥 Download new language models
- 📂 Manage documents
- 💾 Backup and restore data
- 🔧 Systemd integration
- 🐛 Troubleshooting tools

## 📁 File Locations

Rootless Podman stores data in the user's home directory:

```
${HOME}/.local/share/ai-rag/
├── models/        # Ollama models
├── data/          # Open WebUI data
├── documents/     # RAG documents
├── chroma_data/   # ChromaDB vector database
└── qdrant_data/   # Qdrant vector database
```

## 🔄 Systemd Integration

### Automatic startup at login

```bash
# Create systemd service (podman-setup.sh does this)
systemctl --user enable ai-rag-podman.service

# Start service
systemctl --user start ai-rag-podman.service

# Check status
systemctl --user status ai-rag-podman.service

# View logs
journalctl --user -u ai-rag-podman.service -f
```

## 🐳 Podman vs Docker Differences

### Rootless Operation
- No root privileges required
- Safer - containers run with user privileges
- No Docker daemon - direct kernel integration

### Commands
```bash
# Docker -> Podman
docker ps       -> podman ps
docker images   -> podman images
docker exec     -> podman exec
docker logs     -> podman logs
```

### Networking
Podman uses slirp4netns networking in rootless mode:
- Ports are opened as user processes
- No root required for ports > 1024

## 🔍 Troubleshooting

### Podman Not Working

```bash
# Check installation
podman --version

# Check rootless
podman info | grep rootless

# Test simple container
podman run --rm docker.io/hello-world
```

### Subuid/subgid Issues

```bash
# Check settings
grep $USER /etc/subuid /etc/subgid

# If missing, add
sudo usermod --add-subuids 100000-165535 --add-subgids 100000-165535 $USER

# Log out and back in
```

### Port Issues

```bash
# Check ports in use
ss -tulpn | grep -E "3000|11434|8000|6333"

# Change ports in podman-compose.yml file
```

### SELinux Issues

```bash
# Check SELinux
getenforce

# If Enforcing, add :Z to volumes
volumes:
  - ./data:/data:Z
```

### Memory Issues

```bash
# Check memory usage
podman stats

# Limit memory in podman-compose.yml
deploy:
  resources:
    limits:
      memory: 4G
```

## 🛠️ Advanced Settings

### Use GPU (NVIDIA)

```yaml
# Add to podman-compose.yml
devices:
  - nvidia.com/gpu=all
```

### Custom Network

```bash
# Create custom network
podman network create ai-rag-net --subnet 10.89.0.0/16

# Use in compose file
networks:
  default:
    external:
      name: ai-rag-net
```

### Monitoring

```bash
# Podman events
podman events

# System metrics
podman system df

# Container stats
podman stats
```

## 📊 Performance Optimization

### 1. Use nativeoverlay storage driver
```bash
# Check current
podman info | grep -i storage

# Change in ~/.config/containers/storage.conf
[storage]
driver = "overlay"
```

### 2. Enable buildkit
```bash
export BUILDKIT_PROGRESS=plain
```

### 3. Limit CPU usage
```yaml
deploy:
  resources:
    limits:
      cpus: '2'
```

## 🔒 Security

Rootless Podman is more secure than Docker:

- ✅ No root daemon process
- ✅ User namespace isolation
- ✅ SELinux/AppArmor support
- ✅ Seccomp filters
- ✅ No privileged ports (< 1024) without CAP_NET_BIND_SERVICE

## 📚 More Information

- [Podman documentation](https://docs.podman.io/)
- [Rootless containers](https://github.com/containers/podman/blob/main/docs/tutorials/rootless_tutorial.md)
- [Podman Compose](https://github.com/containers/podman-compose)

## ❓ Frequently Asked Questions

### Why Podman instead of Docker?
- No root privileges required
- No daemon - more secure
- Docker-compatible
- Systemd integration

### Do Docker images work?
Yes! Podman is Docker-compatible and uses the same images.

### Can I use docker-compose?
Podman-compose is recommended, but you can also use:
```bash
podman system service --time=0 &
export DOCKER_HOST=unix://$XDG_RUNTIME_DIR/podman/podman.sock
docker-compose up
```

### How to update Podman?
```bash
# Ubuntu/Debian
sudo apt-get update && sudo apt-get upgrade podman

# Fedora
sudo dnf upgrade podman

# Arch
sudo pacman -Syu podman
```