# AI RAG GPU Edition - Podman Rootless

GPU-accelerated version of the AI RAG system for NVIDIA GPUs.

## 🎮 Features

- **NVIDIA GPU acceleration** - Up to 10x faster inference
- **Rootless Podman** - No root privileges required
- **Parallel operation** - Run CPU and GPU versions simultaneously
- **GPU-optimized models** - Automatic VRAM management
- **Real-time monitoring** - GPU usage tracking

## 📋 Requirements

### Hardware
- NVIDIA GPU (minimum 4GB VRAM)
- 16GB RAM (32GB recommended)
- 50GB free disk space

### Software
- Linux (Ubuntu 20.04+, Fedora 35+, Debian 11+)
- NVIDIA driver 525+
- Podman 4.0+
- podman-compose

## 🚀 Quick Start

```bash
# 1. Install and test GPU support
./gpu-setup.sh

# 2. Start GPU version
./podman-gpu-start.sh

# 3. Open in browser
http://localhost:3001
```

## 🔧 Installation

### 1. NVIDIA Driver Installation

#### Ubuntu/Debian:
```bash
# Add NVIDIA PPA
sudo add-apt-repository ppa:graphics-drivers/ppa
sudo apt update

# Install driver
sudo apt install nvidia-driver-535

# Reboot
sudo reboot
```

#### Fedora:
```bash
# Add RPM Fusion
sudo dnf install https://download1.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm
sudo dnf install https://download1.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm

# Install driver
sudo dnf install akmod-nvidia
sudo reboot
```

### 2. NVIDIA Container Toolkit

```bash
# Automatic installation
./gpu-setup.sh

# OR manual:
# Ubuntu/Debian
distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
curl -s -L https://nvidia.github.io/libnvidia-container/$distribution/libnvidia-container.list | \
  sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
  sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list

sudo apt-get update
sudo apt-get install -y nvidia-container-toolkit
```

### 3. Podman CDI Configuration

```bash
# Generate CDI specification
sudo nvidia-ctk cdi generate --output=/etc/cdi/nvidia.yaml

# Verify
podman info | grep cdi
```

## 🐳 Usage

### Startup

```bash
# GPU version (ports 3001, 11435, 8001, 6335)
./podman-gpu-start.sh

# CPU version (ports 3000, 11434, 8000, 6333)
./podman-start.sh

# Both can run simultaneously!
```

### GPU Model Management

```bash
# Interactive model management
./gpu-models.sh

# Pull recommended model based on VRAM
podman exec ollama-gpu ollama pull llama3.2:latest
```

### Testing

```bash
# Full GPU test suite
./gpu-test.sh

# Quick test
nvidia-smi
podman run --rm --device nvidia.com/gpu=all nvidia/cuda:12.0-base nvidia-smi
```

## 📊 GPU Model Recommendations

| VRAM | Recommended Models | Parameters |
|------|-------------------|------------|
| 4GB | phi3:mini, llama3.2:3b | 2-3B |
| 6GB | mistral:7b-q4, llama3.2:latest | 7B Q4 |
| 8GB | llama3.2:latest, mistral:latest, codellama:7b | 7B |
| 12GB | llama3.2:13b, codellama:13b | 13B |
| 16GB | llama3.2:13b (Q8), vicuna:13b | 13B Q8 |
| 24GB | mixtral:8x7b, llama3.2:70b-q4 | MoE/70B Q4 |
| 48GB+ | llama3.2:70b | 70B |

## 🔥 GPU Optimizations

### Ollama GPU Parameters

```yaml
# podman-compose-gpu.yml
environment:
  - OLLAMA_NUM_GPU=999        # Use all GPU layers
  - OLLAMA_GPU_LAYERS=35      # Explicit layers
  - CUDA_VISIBLE_DEVICES=0    # GPU index
```

### Create Custom GPU-Optimized Model

```bash
# Modelfile
cat > llama-gpu.modelfile << EOF
FROM llama3.2:latest

PARAMETER num_gpu 999
PARAMETER num_batch 512
PARAMETER num_ctx 4096
PARAMETER temperature 0.7

SYSTEM GPU-optimized assistant
EOF

# Create model
podman exec ollama-gpu ollama create llama-gpu -f llama-gpu.modelfile
```

## 📈 Monitoring

### Real-time GPU Usage
```bash
# NVIDIA SMI
watch -n 1 nvidia-smi

# Detailed
nvidia-smi dmon

# Per-process
nvidia-smi pmon
```

### Metrics Service
```bash
# Prometheus metrics
curl http://localhost:9835/metrics

# Grafana integration
# Add datasource: http://localhost:9835
```

## ⚡ Performance Tips

### 1. VRAM Optimization
```bash
# Free VRAM
nvidia-smi --gpu-reset

# Limit batch size
PARAMETER num_batch 256  # Lower VRAM usage
```

### 2. Multi-GPU
```yaml
# Use two GPUs
environment:
  - CUDA_VISIBLE_DEVICES=0,1
```

### 3. Quantization
```bash
# Q4 models use 75% less memory
ollama pull llama3.2:7b-q4_0
```

## 🔍 Troubleshooting

### GPU Not Working

```bash
# Check driver
nvidia-smi

# Check CDI
ls -la /etc/cdi/nvidia.yaml

# Test Podman GPU
podman run --rm --device nvidia.com/gpu=all nvidia/cuda nvidia-smi
```

### Out of VRAM

```bash
# Check usage
nvidia-smi --query-gpu=memory.used,memory.free --format=csv

# Free memory
podman stop ollama-gpu
nvidia-smi --gpu-reset
```

### Slow Performance

```bash
# Check GPU utilization
nvidia-smi --query-gpu=utilization.gpu --format=csv --loop=1

# Optimize parameters
OLLAMA_NUM_BATCH=256  # Smaller batch
OLLAMA_NUM_THREAD=4   # Fewer threads
```

## 🆚 CPU vs GPU Comparison

| Feature | CPU | GPU |
|---------|-----|-----|
| Speed | 1x | 5-10x |
| Power consumption | Low | High |
| VRAM requirement | 0 | 4GB+ |
| Batch processing | Slow | Fast |
| Concurrent queries | 1-2 | 5-10 |

## 📁 File Structure

```
${HOME}/.local/share/ai-rag-gpu/
├── models/          # Ollama GPU models
├── data/            # Open WebUI data
├── documents/       # RAG documents
├── configs/         # GPU configurations
├── chroma_data/     # Vector database
└── qdrant_data/     # Alternative vector DB
```

## 🚨 Security

- Rootless Podman - no root privileges
- GPU isolation in containers
- No shared GPU resources
- Local data in user's home directory

## 🔗 Ports

| Service | CPU Version | GPU Version |
|---------|-------------|-------------|
| Open WebUI | 3000 | 3001 |
| Ollama API | 11434 | 11435 |
| ChromaDB | 8000 | 8001 |
| Qdrant | 6333 | 6335 |
| GPU Metrics | - | 9835 |

## 📚 More Information

- [NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/)
- [Ollama GPU Support](https://github.com/ollama/ollama/blob/main/docs/gpu.md)
- [Podman CDI](https://github.com/containers/podman/blob/main/docs/tutorials/gpu.md)

## ❓ FAQ

### Does it work with AMD GPUs?
Not yet. ROCm support coming in the future.

### Can I use it in WSL2?
Yes, if WSL2 supports GPU (Windows 11).

### How much faster is GPU?
Typically 5-10x faster, depending on model and GPU.

### Can it work without CDI?
Yes, legacy device-mount also works.