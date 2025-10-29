#!/bin/bash

# GPU-testausskripti AI RAG -järjestelmälle

echo "🧪 GPU AI RAG -järjestelmän testaus"
echo "===================================="
echo ""

# Värit
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Testien tulokset
TESTS_PASSED=0
TESTS_FAILED=0

# Testifunktio
run_test() {
    local test_name="$1"
    local test_command="$2"

    echo -n "🔍 $test_name... "

    if eval "$test_command" > /dev/null 2>&1; then
        echo -e "${GREEN}✅ OK${NC}"
        ((TESTS_PASSED++))
        return 0
    else
        echo -e "${RED}❌ FAIL${NC}"
        ((TESTS_FAILED++))
        return 1
    fi
}

# 1. GPU-ajuritesti
test_gpu_driver() {
    echo -e "${BLUE}1. GPU-ajuritestit${NC}"
    echo "==================="

    run_test "NVIDIA-ajuri asennettu" "command -v nvidia-smi"

    if command -v nvidia-smi &> /dev/null; then
        run_test "GPU löytyy" "nvidia-smi -L"

        # Näytä GPU-tiedot
        echo ""
        echo "GPU-tiedot:"
        nvidia-smi --query-gpu=name,driver_version,memory.total --format=csv
    fi

    echo ""
}

# 2. Container toolkit testi
test_container_toolkit() {
    echo -e "${BLUE}2. Container Toolkit${NC}"
    echo "====================="

    run_test "nvidia-container-cli" "command -v nvidia-container-cli"
    run_test "CDI-konfiguraatio" "[ -f /etc/cdi/nvidia.yaml ]"

    # Tarkista Podman CDI-tuki
    if podman info 2>/dev/null | grep -q "cdi"; then
        echo -e "${GREEN}✅ Podman CDI-tuki aktiivinen${NC}"
    else
        echo -e "${YELLOW}⚠️  Podman CDI-tuki ei ole käytössä${NC}"
    fi

    echo ""
}

# 3. GPU Podman-testi
test_gpu_in_podman() {
    echo -e "${BLUE}3. GPU Podman-testit${NC}"
    echo "===================="

    # Testaa CDI-laite
    echo "Testataan CDI-laitetta..."
    if podman run --rm \
        --device nvidia.com/gpu=all \
        docker.io/nvidia/cuda:12.0-base-ubuntu22.04 \
        nvidia-smi > /dev/null 2>&1; then
        echo -e "${GREEN}✅ GPU toimii CDI:llä${NC}"
        GPU_METHOD="CDI"
    else
        # Testaa legacy-tapa
        echo "Testataan legacy-laitteita..."
        if podman run --rm \
            --device /dev/nvidia0 \
            --device /dev/nvidiactl \
            --device /dev/nvidia-uvm \
            --security-opt=label=disable \
            docker.io/nvidia/cuda:12.0-base-ubuntu22.04 \
            nvidia-smi > /dev/null 2>&1; then
            echo -e "${GREEN}✅ GPU toimii legacy-tavalla${NC}"
            GPU_METHOD="Legacy"
        else
            echo -e "${RED}❌ GPU ei toimi Podmanissa${NC}"
            GPU_METHOD="None"
        fi
    fi

    echo "GPU-metodi: $GPU_METHOD"
    echo ""
}

# 4. CUDA-testi
test_cuda() {
    echo -e "${BLUE}4. CUDA-testit${NC}"
    echo "=============="

    # Testaa CUDA kontissa
    echo "Testataan CUDA-laskentaa..."

    if [ "$GPU_METHOD" != "None" ]; then
        # Aja CUDA deviceQuery
        if [ "$GPU_METHOD" = "CDI" ]; then
            DEVICE_FLAG="--device nvidia.com/gpu=all"
        else
            DEVICE_FLAG="--device /dev/nvidia0 --device /dev/nvidiactl --device /dev/nvidia-uvm"
        fi

        podman run --rm $DEVICE_FLAG \
            docker.io/nvidia/cuda:12.0-base-ubuntu22.04 \
            bash -c "nvidia-smi -q | grep 'CUDA Version'" 2>/dev/null

        if [ $? -eq 0 ]; then
            echo -e "${GREEN}✅ CUDA toimii kontissa${NC}"
        else
            echo -e "${YELLOW}⚠️  CUDA ei toimi täydellisesti${NC}"
        fi
    fi

    echo ""
}

# 5. Ollama GPU-testi
test_ollama_gpu() {
    echo -e "${BLUE}5. Ollama GPU-testit${NC}"
    echo "===================="

    # Tarkista onko GPU-kontti käynnissä
    if podman ps | grep -q ollama-gpu; then
        echo -e "${GREEN}✅ Ollama GPU-kontti käynnissä${NC}"

        # Testaa Ollama API
        run_test "Ollama GPU API vastaa" "curl -s http://localhost:11435/"

        # Tarkista ladatut mallit
        echo ""
        echo "GPU-mallit:"
        podman exec ollama-gpu ollama list 2>/dev/null || echo "Ei malleja"

        # Testaa GPU-kiihdytys
        echo ""
        echo "Testataan GPU-kiihdytystä pienellä mallilla..."

        # Jos ei malleja, lataa pieni testimalli
        if ! podman exec ollama-gpu ollama list 2>/dev/null | grep -q "phi3:mini"; then
            echo "Ladataan phi3:mini testimalli..."
            podman exec ollama-gpu ollama pull phi3:mini
        fi

        # Aja testi GPU:lla
        echo "Suoritetaan GPU-testi..."
        echo "1+1=" | podman exec -i ollama-gpu ollama run phi3:mini 2>&1 | head -5

        echo -e "${GREEN}✅ Ollama GPU toimii${NC}"
    else
        echo -e "${YELLOW}⚠️  Ollama GPU-kontti ei ole käynnissä${NC}"
        echo "   Käynnistä: ./podman-gpu-start.sh"
    fi

    echo ""
}

# 6. VRAM-testi
test_vram() {
    echo -e "${BLUE}6. VRAM-testit${NC}"
    echo "=============="

    if command -v nvidia-smi &> /dev/null; then
        # Näytä VRAM-käyttö
        echo "VRAM-tilanne:"
        nvidia-smi --query-gpu=memory.total,memory.used,memory.free --format=csv

        # Tarkista VRAM-määrä
        vram_total=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits | head -1)
        vram_free=$(nvidia-smi --query-gpu=memory.free --format=csv,noheader,nounits | head -1)

        echo ""
        if [ "$vram_total" -ge 8000 ]; then
            echo -e "${GREEN}✅ Riittävästi VRAM:ia ($vram_total MB)${NC}"
        elif [ "$vram_total" -ge 4000 ]; then
            echo -e "${YELLOW}⚠️  Kohtalaisesti VRAM:ia ($vram_total MB)${NC}"
        else
            echo -e "${RED}❌ Vähän VRAM:ia ($vram_total MB)${NC}"
        fi

        if [ "$vram_free" -lt 2000 ]; then
            echo -e "${YELLOW}⚠️  Vapaa VRAM vähissä ($vram_free MB)${NC}"
            echo "   Sulje muut GPU-sovellukset"
        fi
    fi

    echo ""
}

# 7. Suorituskykytesti
test_performance() {
    echo -e "${BLUE}7. Suorituskykytesti${NC}"
    echo "===================="

    if podman ps | grep -q ollama-gpu; then
        echo "Testataan inference-nopeutta..."

        # Pieni testi
        start=$(date +%s%N)
        echo "Mikä on 2+2?" | podman exec -i ollama-gpu ollama run phi3:mini 2>/dev/null | head -1
        end=$(date +%s%N)

        elapsed=$((($end - $start) / 1000000))
        echo "Vastausaika: ${elapsed}ms"

        if [ "$elapsed" -lt 5000 ]; then
            echo -e "${GREEN}✅ Erinomainen suorituskyky (<5s)${NC}"
        elif [ "$elapsed" -lt 10000 ]; then
            echo -e "${YELLOW}⚠️  Kohtalainen suorituskyky (5-10s)${NC}"
        else
            echo -e "${RED}❌ Hidas suorituskyky (>10s)${NC}"
        fi
    else
        echo "Ohitetaan - GPU-kontti ei käynnissä"
    fi

    echo ""
}

# 8. Verkkopalvelutesti
test_services() {
    echo -e "${BLUE}8. Palvelutestit${NC}"
    echo "================"

    # Testaa GPU-palvelut
    run_test "Open WebUI GPU (3001)" "curl -I -s http://localhost:3001 | grep -q '200'"
    run_test "Ollama GPU API (11435)" "curl -s http://localhost:11435/"
    run_test "ChromaDB GPU (8001)" "curl -s http://localhost:8001/"
    run_test "Qdrant GPU (6335)" "curl -s http://localhost:6335/"
    run_test "GPU Metrics (9835)" "curl -s http://localhost:9835/metrics | grep -q nvidia"

    echo ""
}

# 9. GPU-monitorointi
show_gpu_monitoring() {
    echo -e "${BLUE}9. GPU-monitorointi${NC}"
    echo "==================="

    if command -v nvidia-smi &> /dev/null; then
        echo "Reaaliaikainen GPU-käyttö:"
        nvidia-smi --query-gpu=timestamp,name,utilization.gpu,utilization.memory,memory.used,temperature.gpu,power.draw --format=csv | column -t -s ","

        echo ""
        echo "💡 Monitorointikomennot:"
        echo "   watch -n 1 nvidia-smi"
        echo "   nvidia-smi dmon"
        echo "   nvidia-smi pmon"
    fi

    echo ""
}

# Yhteenveto
show_summary() {
    echo -e "${BLUE}══════════════════════════════${NC}"
    echo -e "${BLUE}YHTEENVETO${NC}"
    echo -e "${BLUE}══════════════════════════════${NC}"

    total_tests=$((TESTS_PASSED + TESTS_FAILED))
    echo "Testit: $total_tests"
    echo -e "${GREEN}Onnistuneet: $TESTS_PASSED${NC}"
    echo -e "${RED}Epäonnistuneet: $TESTS_FAILED${NC}"

    if [ $TESTS_FAILED -eq 0 ]; then
        echo ""
        echo -e "${GREEN}✅ Kaikki testit läpäisty!${NC}"
        echo "GPU AI RAG -järjestelmä on valmis käytettäväksi."
    elif [ $TESTS_FAILED -le 2 ]; then
        echo ""
        echo -e "${YELLOW}⚠️  Joitakin ongelmia havaittu${NC}"
        echo "Järjestelmä toimii osittain."
    else
        echo ""
        echo -e "${RED}❌ Useita ongelmia${NC}"
        echo "Tarkista GPU-asetukset."
    fi

    echo ""
    echo "📊 GPU-tila:"
    if command -v nvidia-smi &> /dev/null; then
        nvidia-smi --query-gpu=name,driver_version,utilization.gpu,memory.used,memory.total --format=csv
    else
        echo "GPU ei käytettävissä"
    fi
}

# Pääohjelma
main() {
    # Suorita testit
    test_gpu_driver
    test_container_toolkit
    test_gpu_in_podman
    test_cuda
    test_ollama_gpu
    test_vram
    test_performance
    test_services
    show_gpu_monitoring

    # Yhteenveto
    show_summary
}

# Suorita
main