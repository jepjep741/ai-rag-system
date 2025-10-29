# AI RAG GPU Edition - Podman Rootless

GPU-kiihdytetty versio AI RAG -järjestelmästä NVIDIA GPU:lle.

## 🎮 Ominaisuudet

- **NVIDIA GPU -kiihdytys** - Jopa 10x nopeampi inference
- **Rootless Podman** - Ei vaadi root-oikeuksia
- **Rinnakkainen käyttö** - CPU ja GPU versiot samaan aikaan
- **GPU-optimoidut mallit** - Automaattinen VRAM-hallinta
- **Reaaliaikainen monitorointi** - GPU-käytön seuranta

## 📋 Vaatimukset

### Laitteisto
- NVIDIA GPU (vähintään 4GB VRAM)
- 16GB RAM (suositus 32GB)
- 50GB vapaata levytilaa

### Ohjelmisto
- Linux (Ubuntu 20.04+, Fedora 35+, Debian 11+)
- NVIDIA-ajuri 525+
- Podman 4.0+
- podman-compose

## 🚀 Pikaohje

```bash
# 1. Asenna ja testaa GPU-tuki
./gpu-setup.sh

# 2. Käynnistä GPU-versio
./podman-gpu-start.sh

# 3. Avaa selaimessa
http://localhost:3001
```

## 🔧 Asennus

### 1. NVIDIA-ajurin asennus

#### Ubuntu/Debian:
```bash
# Lisää NVIDIA PPA
sudo add-apt-repository ppa:graphics-drivers/ppa
sudo apt update

# Asenna ajuri
sudo apt install nvidia-driver-535

# Käynnistä uudelleen
sudo reboot
```

#### Fedora:
```bash
# Lisää RPM Fusion
sudo dnf install https://download1.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm
sudo dnf install https://download1.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm

# Asenna ajuri
sudo dnf install akmod-nvidia
sudo reboot
```

### 2. NVIDIA Container Toolkit

```bash
# Automaattinen asennus
./gpu-setup.sh

# TAI manuaalinen:
# Ubuntu/Debian
distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
curl -s -L https://nvidia.github.io/libnvidia-container/$distribution/libnvidia-container.list | \
  sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
  sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list

sudo apt-get update
sudo apt-get install -y nvidia-container-toolkit
```

### 3. Podman CDI-konfiguraatio

```bash
# Generoi CDI-spesifikaatio
sudo nvidia-ctk cdi generate --output=/etc/cdi/nvidia.yaml

# Tarkista
podman info | grep cdi
```

## 🐳 Käyttö

### Käynnistys

```bash
# GPU-versio (portit 3001, 11435, 8001, 6335)
./podman-gpu-start.sh

# CPU-versio (portit 3000, 11434, 8000, 6333)
./podman-start.sh

# Molemmat yhtä aikaa toimii!
```

### GPU-mallien hallinta

```bash
# Interaktiivinen mallien hallinta
./gpu-models.sh

# Lataa suositeltu malli VRAM:n mukaan
podman exec ollama-gpu ollama pull llama3.2:latest
```

### Testaus

```bash
# Täysi GPU-testisarja
./gpu-test.sh

# Nopea testi
nvidia-smi
podman run --rm --device nvidia.com/gpu=all nvidia/cuda:12.0-base nvidia-smi
```

## 📊 GPU-mallisuositukset

| VRAM | Suositellut mallit | Parametrit |
|------|-------------------|------------|
| 4GB | phi3:mini, llama3.2:3b | 2-3B |
| 6GB | mistral:7b-q4, llama3.2:latest | 7B Q4 |
| 8GB | llama3.2:latest, mistral:latest, codellama:7b | 7B |
| 12GB | llama3.2:13b, codellama:13b | 13B |
| 16GB | llama3.2:13b (Q8), vicuna:13b | 13B Q8 |
| 24GB | mixtral:8x7b, llama3.2:70b-q4 | MoE/70B Q4 |
| 48GB+ | llama3.2:70b | 70B |

## 🔥 GPU-optimoinnit

### Ollama GPU-parametrit

```yaml
# podman-compose-gpu.yml
environment:
  - OLLAMA_NUM_GPU=999        # Käytä kaikki GPU-kerrokset
  - OLLAMA_GPU_LAYERS=35      # Eksplisiittiset kerrokset
  - CUDA_VISIBLE_DEVICES=0    # GPU-indeksi
```

### Luo oma GPU-optimoitu malli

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

# Luo malli
podman exec ollama-gpu ollama create llama-gpu -f llama-gpu.modelfile
```

## 📈 Monitorointi

### GPU-käyttö reaaliajassa
```bash
# NVIDIA SMI
watch -n 1 nvidia-smi

# Yksityiskohtainen
nvidia-smi dmon

# Prosessikohtainen
nvidia-smi pmon
```

### Metrics-palvelu
```bash
# Prometheus-metrics
curl http://localhost:9835/metrics

# Grafana-integraatio
# Lisää datasource: http://localhost:9835
```

## ⚡ Suorituskykyvinkejä

### 1. VRAM-optimointi
```bash
# Vapauta VRAM
nvidia-smi --gpu-reset

# Rajoita batch-kokoa
PARAMETER num_batch 256  # Pienempi VRAM-käyttö
```

### 2. Multi-GPU
```yaml
# Käytä kahta GPU:ta
environment:
  - CUDA_VISIBLE_DEVICES=0,1
```

### 3. Kvantisointi
```bash
# Q4-mallit käyttävät 75% vähemmän muistia
ollama pull llama3.2:7b-q4_0
```

## 🔍 Vianmääritys

### GPU ei toimi

```bash
# Tarkista ajuri
nvidia-smi

# Tarkista CDI
ls -la /etc/cdi/nvidia.yaml

# Testaa Podman GPU
podman run --rm --device nvidia.com/gpu=all nvidia/cuda nvidia-smi
```

### VRAM loppuu

```bash
# Tarkista käyttö
nvidia-smi --query-gpu=memory.used,memory.free --format=csv

# Vapauta muisti
podman stop ollama-gpu
nvidia-smi --gpu-reset
```

### Hidas suorituskyky

```bash
# Tarkista GPU-käyttö
nvidia-smi --query-gpu=utilization.gpu --format=csv --loop=1

# Optimoi parametrit
OLLAMA_NUM_BATCH=256  # Pienempi batch
OLLAMA_NUM_THREAD=4   # Vähemmän säikeitä
```

## 🆚 CPU vs GPU vertailu

| Ominaisuus | CPU | GPU |
|------------|-----|-----|
| Nopeus | 1x | 5-10x |
| Virrankulutus | Matala | Korkea |
| VRAM-vaatimus | 0 | 4GB+ |
| Batch-käsittely | Hidas | Nopea |
| Samanaikaiset kyselyt | 1-2 | 5-10 |

## 📁 Tiedostorakenne

```
${HOME}/.local/share/ai-rag-gpu/
├── models/          # Ollama GPU-mallit
├── data/            # Open WebUI data
├── documents/       # RAG-dokumentit
├── configs/         # GPU-konfiguraatiot
├── chroma_data/     # Vektoritietokanta
└── qdrant_data/     # Vaihtoehtoinen vektori-DB
```

## 🚨 Turvallisuus

- Rootless Podman - ei root-oikeuksia
- GPU-eristys konteissa
- Ei jaettuja GPU-resursseja
- Paikallinen data käyttäjän kotihakemistossa

## 🔗 Portit

| Palvelu | CPU-versio | GPU-versio |
|---------|------------|------------|
| Open WebUI | 3000 | 3001 |
| Ollama API | 11434 | 11435 |
| ChromaDB | 8000 | 8001 |
| Qdrant | 6333 | 6335 |
| GPU Metrics | - | 9835 |

## 📚 Lisätietoja

- [NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/)
- [Ollama GPU-tuki](https://github.com/ollama/ollama/blob/main/docs/gpu.md)
- [Podman CDI](https://github.com/containers/podman/blob/main/docs/tutorials/gpu.md)

## ❓ FAQ

### Toimiiko AMD GPU:lla?
Ei vielä. ROCm-tuki tulossa tulevaisuudessa.

### Voinko käyttää WSL2:ssa?
Kyllä, jos WSL2 tukee GPU:ta (Windows 11).

### Kuinka paljon nopeampi GPU on?
Tyypillisesti 5-10x nopeampi, riippuen mallista ja GPU:sta.

### Voiko käyttää ilman CDI:tä?
Kyllä, legacy device-mount toimii myös.