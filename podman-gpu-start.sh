#!/bin/bash

echo "🚀 Käynnistetään GPU-kiihdytetty AI RAG -järjestelmä..."
echo ""

# Värit
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Tarkista GPU
check_gpu() {
    echo "🎮 Tarkistetaan GPU..."

    if ! command -v nvidia-smi &> /dev/null; then
        echo -e "${RED}❌ NVIDIA-ajuria ei löydy!${NC}"
        echo "   Käytä CPU-versiota: ./podman-start.sh"
        exit 1
    fi

    # Näytä GPU-tiedot
    echo -e "${GREEN}✅ GPU löydetty:${NC}"
    nvidia-smi --query-gpu=name,memory.total,driver_version --format=csv,noheader
    echo ""

    # Tarkista VRAM
    vram=$(nvidia-smi --query-gpu=memory.free --format=csv,noheader,nounits | head -1)
    if [ "$vram" -lt 4000 ]; then
        echo -e "${YELLOW}⚠️  Vapaa VRAM: ${vram}MB - Sulje muut GPU-sovellukset${NC}"
    else
        echo -e "${GREEN}✅ Vapaa VRAM: ${vram}MB${NC}"
    fi
}

# Tarkista Podman
check_podman() {
    if ! command -v podman &> /dev/null; then
        echo -e "${RED}❌ Podman ei ole asennettu${NC}"
        exit 1
    fi

    if ! command -v podman-compose &> /dev/null; then
        echo -e "${RED}❌ podman-compose ei ole asennettu${NC}"
        exit 1
    fi
}

# Luo GPU-kansiot
create_gpu_directories() {
    echo "📁 Luodaan GPU-kansiot..."
    mkdir -p ${HOME}/.local/share/ai-rag-gpu/{models,data,documents,chroma_data,qdrant_data,qdrant_snapshots,configs}
}

# Tarkista CDI-tuki
check_cdi_support() {
    echo "🔧 Tarkistetaan GPU-tuki Podmanissa..."

    # Tarkista CDI
    if [ -f /etc/cdi/nvidia.yaml ]; then
        echo -e "${GREEN}✅ CDI-konfiguraatio löytyy${NC}"
        GPU_MODE="cdi"
    else
        echo -e "${YELLOW}⚠️  CDI ei konfiguroitu, käytetään legacy-tilaa${NC}"
        echo "   Suorita: sudo nvidia-ctk cdi generate --output=/etc/cdi/nvidia.yaml"
        GPU_MODE="legacy"
    fi
}

# Pysäytä CPU-versio jos käynnissä
stop_cpu_version() {
    echo "🛑 Tarkistetaan onko CPU-versio käynnissä..."

    # Tarkista käynnissä olevat kontit
    if podman ps | grep -q "ollama"; then
        echo "Pysäytetään CPU-versio..."
        podman-compose -f podman-compose.yml down
        echo -e "${GREEN}✅ CPU-versio pysäytetty${NC}"
    fi
}

# Käynnistä GPU-kontit
start_gpu_containers() {
    echo ""
    echo "🐳 Käynnistetään GPU-kontit..."

    # Muokkaa compose-tiedostoa GPU-tilan mukaan
    if [ "$GPU_MODE" = "cdi" ]; then
        echo "Käytetään CDI-laitteita..."
        # CDI-versio käyttää: --device nvidia.com/gpu=all
        export GPU_DEVICE_FLAG="--device nvidia.com/gpu=all"
    else
        echo "Käytetään legacy device-mountteja..."
        # Legacy käyttää suoria laitteita
        export GPU_DEVICE_FLAG=""
    fi

    # Käynnistä kontit
    podman-compose -f podman-compose-gpu.yml up -d

    if [ $? -ne 0 ]; then
        echo -e "${RED}❌ Konttien käynnistys epäonnistui${NC}"
        echo "Kokeile legacy-tilaa muokkaamalla podman-compose-gpu.yml"
        exit 1
    fi
}

# Odota palveluiden käynnistymistä
wait_for_services() {
    echo ""
    echo "⏳ Odotetaan palveluiden käynnistymistä..."

    for i in {1..30}; do
        if curl -s http://localhost:11435/ > /dev/null 2>&1; then
            echo -e "${GREEN}✅ Ollama GPU käynnistynyt!${NC}"
            break
        fi
        echo -n "."
        sleep 2
    done

    echo ""
}

# Lataa GPU-optimoitu malli
load_gpu_model() {
    echo ""
    echo "📥 Ladataan GPU-optimoitu malli..."

    # Tarkista VRAM ja valitse sopiva malli
    vram=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits | head -1)

    if [ "$vram" -ge 8000 ]; then
        MODEL="llama3.2:latest"
        echo "Ladataan $MODEL (sopii ${vram}MB VRAM)..."
    else
        MODEL="phi3:mini"
        echo "Ladataan kevyt $MODEL (${vram}MB VRAM)..."
    fi

    # Lataa malli
    podman exec ollama-gpu ollama pull $MODEL

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Malli $MODEL ladattu GPU-muistiin${NC}"

        # Testaa GPU-kiihdytystä
        echo ""
        echo "🧪 Testataan GPU-kiihdytystä..."
        echo "Hei, kerro lyhyesti mikä on GPU?" | podman exec -i ollama-gpu ollama run $MODEL --verbose 2>&1 | grep -i "gpu"

        if [ $? -eq 0 ]; then
            echo -e "${GREEN}✅ GPU-kiihdytys toimii!${NC}"
        fi
    fi
}

# Näytä GPU-monitorointi
show_gpu_stats() {
    echo ""
    echo "📊 GPU-tilastot:"
    nvidia-smi --query-gpu=utilization.gpu,utilization.memory,memory.used,memory.free,temperature.gpu --format=csv

    echo ""
    echo "🔥 GPU-monitorointi käynnissä:"
    echo "   nvidia-smi: watch -n 1 nvidia-smi"
    echo "   Metrics: http://localhost:9835/metrics"
}

# Näytä yhteenveto
show_summary() {
    echo ""
    echo "============================================="
    echo -e "${GREEN}✅ GPU AI RAG -järjestelmä käynnistetty!${NC}"
    echo "============================================="
    echo ""
    echo "🌐 KÄYTTÖLIITTYMÄT:"
    echo "   Open WebUI GPU: http://localhost:3001"
    echo "   Ollama GPU API: http://localhost:11435"
    echo "   ChromaDB: http://localhost:8001"
    echo "   Qdrant: http://localhost:6335"
    echo "   GPU Metrics: http://localhost:9835/metrics"
    echo ""
    echo "📊 RESURSSIT:"

    # Näytä kontit
    podman ps --filter "name=gpu" --format "table {{.Names}}\t{{.Status}}"

    echo ""
    echo "🎮 GPU-TILA:"
    nvidia-smi --query-gpu=name,utilization.gpu,memory.used,memory.free --format=csv

    echo ""
    echo "💡 VINKIT:"
    echo "   - GPU-versio käyttää eri portteja kuin CPU-versio"
    echo "   - Voit ajaa molempia rinnakkain"
    echo "   - Monitoroi GPU:ta: watch -n 1 nvidia-smi"
    echo "   - Hallinta: ./podman-gpu-manage.sh"
    echo ""
    echo "📂 GPU-data: ${HOME}/.local/share/ai-rag-gpu/"
}

# Pääohjelma
main() {
    echo -e "${BLUE}╔══════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║${NC}  🚀 AI RAG GPU Edition - Podman Rootless    ${BLUE}║${NC}"
    echo -e "${BLUE}╚══════════════════════════════════════════════╝${NC}"
    echo ""

    # Suorita tarkistukset
    check_gpu
    check_podman
    check_cdi_support

    # Valmistelut
    create_gpu_directories
    stop_cpu_version

    # Käynnistys
    start_gpu_containers
    wait_for_services

    # Mallit
    read -p "Ladataanko GPU-optimoitu malli? (k/e): " load_model
    if [ "$load_model" = "k" ]; then
        load_gpu_model
    fi

    # Tilastot
    show_gpu_stats

    # Yhteenveto
    show_summary
}

# Suorita
main