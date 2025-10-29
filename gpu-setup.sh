#!/bin/bash

# GPU Setup script for AI RAG with Podman

echo "🎮 NVIDIA GPU Setup for AI RAG System"
echo "======================================"
echo ""

# Värit
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Tarkista NVIDIA ajuri
check_nvidia_driver() {
    echo "1. Tarkistetaan NVIDIA-ajuri..."

    if command -v nvidia-smi &> /dev/null; then
        echo -e "${GREEN}✅ NVIDIA-ajuri asennettu${NC}"
        nvidia-smi --query-gpu=name,driver_version,memory.total --format=csv,noheader
        return 0
    else
        echo -e "${RED}❌ NVIDIA-ajuria ei löydy${NC}"
        echo "   Asenna NVIDIA-ajuri ensin:"
        echo "   Ubuntu/Debian: sudo apt install nvidia-driver-535"
        echo "   Fedora: sudo dnf install akmod-nvidia"
        echo "   Arch: sudo pacman -S nvidia"
        return 1
    fi
}

# Tarkista CUDA
check_cuda() {
    echo ""
    echo "2. Tarkistetaan CUDA..."

    if command -v nvcc &> /dev/null; then
        echo -e "${GREEN}✅ CUDA asennettu: $(nvcc --version | grep release | awk '{print $6}')${NC}"
    else
        echo -e "${YELLOW}⚠️  CUDA ei ole asennettu (valinnainen)${NC}"
        echo "   Ollama toimii ilman CUDA:a, mutta suorituskyky voi olla parempi CUDA:n kanssa"
    fi
}

# Asenna NVIDIA Container Toolkit
install_nvidia_container_toolkit() {
    echo ""
    echo "3. NVIDIA Container Toolkit..."

    # Tarkista onko jo asennettu
    if [ -f /usr/bin/nvidia-container-toolkit ]; then
        echo -e "${GREEN}✅ NVIDIA Container Toolkit on jo asennettu${NC}"
        return 0
    fi

    echo "Asennetaan NVIDIA Container Toolkit..."

    # Tunnista jakelu
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        OS=$ID
    fi

    case $OS in
        ubuntu|debian)
            # Lisää NVIDIA repository
            distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
            curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
            curl -s -L https://nvidia.github.io/libnvidia-container/$distribution/libnvidia-container.list | \
                sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
                sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list

            sudo apt-get update
            sudo apt-get install -y nvidia-container-toolkit
            ;;

        fedora|rhel|centos)
            sudo dnf config-manager --add-repo https://nvidia.github.io/libnvidia-container/stable/rpm/nvidia-container-toolkit.repo
            sudo dnf install -y nvidia-container-toolkit
            ;;

        arch)
            yay -S nvidia-container-toolkit
            ;;

        *)
            echo -e "${RED}Jakelu $OS ei tueta automaattisesti${NC}"
            echo "Asenna nvidia-container-toolkit manuaalisesti"
            return 1
            ;;
    esac

    echo -e "${GREEN}✅ NVIDIA Container Toolkit asennettu${NC}"
}

# Konfiguroi Podman GPU-tuella
configure_podman_gpu() {
    echo ""
    echo "4. Konfiguroidaan Podman GPU-tuella..."

    # Luo CDI-konfiguraatio NVIDIA GPU:lle
    if command -v nvidia-ctk &> /dev/null; then
        echo "Generoidaan CDI-spesifikaatio..."
        sudo nvidia-ctk cdi generate --output=/etc/cdi/nvidia.yaml

        if [ $? -eq 0 ]; then
            echo -e "${GREEN}✅ CDI-konfiguraatio luotu${NC}"
        else
            echo -e "${YELLOW}⚠️  CDI-konfiguraation luonti epäonnistui${NC}"
        fi
    fi

    # Tarkista CDI-tuki
    if podman info | grep -q "cdi"; then
        echo -e "${GREEN}✅ Podman CDI-tuki käytössä${NC}"
    else
        echo -e "${YELLOW}⚠️  Podman CDI-tuki ei ole käytössä${NC}"
    fi

    # Lisää käyttäjä video-ryhmään
    if ! groups $USER | grep -q video; then
        echo "Lisätään käyttäjä video-ryhmään..."
        sudo usermod -aG video $USER
        echo -e "${YELLOW}⚠️  Kirjaudu ulos ja takaisin sisään ryhmämuutoksen aktivoimiseksi${NC}"
    fi
}

# Testaa GPU Podmanissa
test_gpu_podman() {
    echo ""
    echo "5. Testataan GPU Podmanissa..."

    echo "Ajetaan NVIDIA CUDA testikontissa..."

    # Kokeile CDI-laitetta
    if podman run --rm --device nvidia.com/gpu=all docker.io/nvidia/cuda:12.0-base-ubuntu22.04 nvidia-smi &> /dev/null; then
        echo -e "${GREEN}✅ GPU toimii Podmanissa (CDI)${NC}"
        podman run --rm --device nvidia.com/gpu=all docker.io/nvidia/cuda:12.0-base-ubuntu22.04 nvidia-smi
        return 0
    fi

    # Kokeile vanhaa tapaa
    echo "Kokeillaan vanhaa device-mount tapaa..."
    if podman run --rm \
        --device /dev/nvidia0 \
        --device /dev/nvidiactl \
        --device /dev/nvidia-uvm \
        --security-opt=label=disable \
        docker.io/nvidia/cuda:12.0-base-ubuntu22.04 nvidia-smi &> /dev/null; then
        echo -e "${GREEN}✅ GPU toimii Podmanissa (legacy)${NC}"
        return 0
    else
        echo -e "${RED}❌ GPU ei toimi Podmanissa${NC}"
        return 1
    fi
}

# Luo GPU-optimoidut mallikonfiguraatiot
create_gpu_model_configs() {
    echo ""
    echo "6. Luodaan GPU-optimoidut mallikonfiguraatiot..."

    mkdir -p ${HOME}/.local/share/ai-rag-gpu/configs

    # Llama 3.2 GPU config
    cat > ${HOME}/.local/share/ai-rag-gpu/configs/llama3.2-gpu.modelfile << 'EOF'
FROM llama3.2:latest

# GPU-optimoinnit
PARAMETER num_gpu 999
PARAMETER gpu_layers 35
PARAMETER num_thread 8
PARAMETER num_batch 512
PARAMETER context_length 4096

# Suorituskykyasetukset
PARAMETER temperature 0.7
PARAMETER top_k 40
PARAMETER top_p 0.9
PARAMETER repeat_penalty 1.1

SYSTEM You are a helpful AI assistant optimized for GPU acceleration.
EOF

    # Mistral GPU config
    cat > ${HOME}/.local/share/ai-rag-gpu/configs/mistral-gpu.modelfile << 'EOF'
FROM mistral:latest

# GPU-optimoinnit
PARAMETER num_gpu 999
PARAMETER gpu_layers 40
PARAMETER num_thread 8
PARAMETER num_batch 512
PARAMETER context_length 8192

# Suorituskykyasetukset
PARAMETER temperature 0.7
PARAMETER top_k 40
PARAMETER top_p 0.9

SYSTEM You are a helpful AI assistant optimized for GPU acceleration.
EOF

    # CodeLlama GPU config
    cat > ${HOME}/.local/share/ai-rag-gpu/configs/codellama-gpu.modelfile << 'EOF'
FROM codellama:7b-instruct

# GPU-optimoinnit
PARAMETER num_gpu 999
PARAMETER gpu_layers 35
PARAMETER num_thread 8
PARAMETER num_batch 512
PARAMETER context_length 4096

# Koodiasetukset
PARAMETER temperature 0.2
PARAMETER top_k 10
PARAMETER top_p 0.95

SYSTEM You are an expert programming assistant optimized for GPU acceleration.
EOF

    echo -e "${GREEN}✅ GPU-mallikonfiguraatiot luotu${NC}"
}

# GPU-info funktio
show_gpu_info() {
    echo ""
    echo "📊 GPU-tiedot:"
    echo "=============="

    if command -v nvidia-smi &> /dev/null; then
        # GPU perustiedot
        nvidia-smi --query-gpu=index,name,driver_version,memory.total,memory.free,temperature.gpu,utilization.gpu --format=csv

        echo ""
        echo "CUDA-tiedot:"
        nvidia-smi --query-gpu=compute_cap --format=csv,noheader | head -1

        # VRAM suositukset
        vram=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits | head -1)
        echo ""
        echo "💾 VRAM: ${vram} MB"
        echo ""
        echo "📚 Suositellut mallit VRAM:n perusteella:"

        if [ "$vram" -ge 24000 ]; then
            echo "  ✅ Kaikki mallit sopivat (24GB+ VRAM)"
            echo "  - llama3.2:70b (vaatii ~40GB)"
            echo "  - mixtral:8x7b (vaatii ~26GB)"
            echo "  - llama3.2:13b (vaatii ~8GB)"
            echo "  - mistral:7b (vaatii ~5GB)"
        elif [ "$vram" -ge 16000 ]; then
            echo "  ✅ Suuret mallit (16GB VRAM)"
            echo "  - llama3.2:13b"
            echo "  - codellama:13b"
            echo "  - mistral:7b"
        elif [ "$vram" -ge 8000 ]; then
            echo "  ✅ Keskikokoiset mallit (8GB VRAM)"
            echo "  - llama3.2:7b"
            echo "  - mistral:7b"
            echo "  - codellama:7b"
        elif [ "$vram" -ge 6000 ]; then
            echo "  ⚠️  Pienet mallit (6GB VRAM)"
            echo "  - llama3.2:3b"
            echo "  - phi3:mini"
            echo "  - mistral:7b (Q4_0)"
        else
            echo "  ⚠️  Erittäin pienet mallit (<6GB VRAM)"
            echo "  - phi3:mini"
            echo "  - llama3.2:1b"
        fi
    else
        echo -e "${RED}nvidia-smi ei käytettävissä${NC}"
    fi
}

# Pääohjelma
main() {
    echo -e "${BLUE}Tämä skripti valmistelee GPU-kiihdytetyn AI RAG -järjestelmän${NC}"
    echo ""

    # Tarkistukset
    check_nvidia_driver || exit 1
    check_cuda

    # Asennukset
    read -p "Asennetaanko NVIDIA Container Toolkit? (k/e): " install_toolkit
    if [ "$install_toolkit" = "k" ]; then
        install_nvidia_container_toolkit
    fi

    # Konfigurointi
    configure_podman_gpu

    # Testaus
    test_gpu_podman

    # Mallit
    create_gpu_model_configs

    # GPU-info
    show_gpu_info

    echo ""
    echo "========================================"
    echo -e "${GREEN}✅ GPU-valmistelut tehty!${NC}"
    echo "========================================"
    echo ""
    echo "Seuraavat vaiheet:"
    echo "1. Käynnistä GPU-versio: ./podman-gpu-start.sh"
    echo "2. Avaa selaimessa: http://localhost:3001"
    echo "3. Lataa GPU-optimoitu malli"
    echo ""
    echo "💡 Vinkki: GPU-versio käyttää portteja:"
    echo "   - Open WebUI: 3001 (CPU-versio: 3000)"
    echo "   - Ollama: 11435 (CPU-versio: 11434)"
    echo "   - ChromaDB: 8001 (CPU-versio: 8000)"
    echo "   - Qdrant: 6335 (CPU-versio: 6333)"
}

# Suorita
main