#!/bin/bash

# GPU-optimoidut mallit Ollamalle

echo "🎮 GPU-optimoidut Ollama-mallit"
echo "================================"
echo ""

# Värit
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Tarkista VRAM
get_vram() {
    if command -v nvidia-smi &> /dev/null; then
        vram=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits | head -1)
        echo $vram
    else
        echo 0
    fi
}

# Näytä suositellut mallit
show_recommended_models() {
    vram=$(get_vram)

    echo "💾 VRAM: ${vram} MB"
    echo ""
    echo "📚 Suositellut GPU-mallit:"
    echo ""

    # Malliluettelo VRAM-vaatimusten mukaan
    declare -A models=(
        # Nimi:VRAM-vaatimus:Kuvaus
        ["phi3:mini"]="2000:Microsoft Phi-3 Mini (3.8B) - Erittäin kevyt"
        ["llama3.2:1b"]="2000:Meta Llama 3.2 (1B) - Pienin Llama"
        ["llama3.2:3b"]="3000:Meta Llama 3.2 (3B) - Kompakti"
        ["gemma:2b"]="3000:Google Gemma (2B) - Kevyt ja nopea"
        ["mistral:7b-instruct-q4_0"]="4000:Mistral 7B Q4 - Kvantisoitu"
        ["llama3.2:latest"]="5000:Meta Llama 3.2 (7B) - Suositeltu"
        ["mistral:latest"]="5000:Mistral 7B - Tehokas"
        ["codellama:7b"]="5000:Code Llama 7B - Koodaukseen"
        ["neural-chat:7b"]="5000:Intel Neural Chat - Keskusteluun"
        ["vicuna:7b"]="5000:Vicuna 7B - Hyvä suorituskyky"
        ["zephyr:7b"]="5000:Zephyr 7B - Optimoitu chat"
        ["llama3.2:13b"]="8000:Meta Llama 3.2 (13B) - Suurempi"
        ["codellama:13b"]="8000:Code Llama 13B - Pro koodaus"
        ["mixtral:8x7b"]="26000:Mixtral 8x7B - MoE arkkitehtuuri"
        ["llama3.2:70b"]="40000:Meta Llama 3.2 (70B) - Maksimi"
        ["deepseek-coder:33b"]="20000:DeepSeek Coder 33B - Koodaus"
        ["qwen:72b"]="40000:Qwen 72B - Kiinalainen mega-malli"
    )

    # Filtteröi mallit VRAM:n mukaan
    echo -e "${GREEN}✅ Sopivat mallit:${NC}"
    for model in "${!models[@]}"; do
        IFS=':' read -r vram_req desc <<< "${models[$model]}"
        if [ "$vram" -ge "$vram_req" ]; then
            echo "  - $model ($desc)"
        fi
    done

    echo ""
    echo -e "${YELLOW}⚠️  Liian suuret mallit:${NC}"
    for model in "${!models[@]}"; do
        IFS=':' read -r vram_req desc <<< "${models[$model]}"
        if [ "$vram" -lt "$vram_req" ]; then
            echo "  - $model (vaatii ${vram_req}MB, $desc)"
        fi
    done
}

# Lataa GPU-optimoitu malli
load_gpu_model() {
    echo ""
    echo "📥 Lataa GPU-optimoitu malli"
    echo ""

    # Listaa saatavilla olevat mallit
    echo "Valitse malli:"
    echo "1) phi3:mini (2GB) - Erittäin kevyt"
    echo "2) llama3.2:3b (3GB) - Kompakti"
    echo "3) mistral:7b-q4 (4GB) - Kvantisoitu"
    echo "4) llama3.2:latest (5GB) - Suositeltu"
    echo "5) mistral:latest (5GB) - Tehokas"
    echo "6) codellama:7b (5GB) - Koodaukseen"
    echo "7) llama3.2:13b (8GB) - Suurempi"
    echo "8) mixtral:8x7b (26GB) - MoE"
    echo "9) Muu (anna nimi)"

    read -p "Valinta (1-9): " choice

    case $choice in
        1) model="phi3:mini" ;;
        2) model="llama3.2:3b" ;;
        3) model="mistral:7b-instruct-q4_0" ;;
        4) model="llama3.2:latest" ;;
        5) model="mistral:latest" ;;
        6) model="codellama:7b" ;;
        7) model="llama3.2:13b" ;;
        8) model="mixtral:8x7b" ;;
        9) read -p "Anna mallin nimi: " model ;;
        *) echo "Virheellinen valinta"; return ;;
    esac

    echo ""
    echo "Ladataan $model GPU:lle..."

    # Lataa malli GPU-konttiin
    podman exec ollama-gpu ollama pull $model

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Malli $model ladattu!${NC}"

        # Testaa GPU-kiihdytystä
        echo ""
        echo "🧪 Testataan GPU-kiihdytystä..."
        echo "Analysoidaan GPU-käyttöä..."

        # Aja testi ja näytä GPU-käyttö
        (
            echo "Kerro lyhyesti mikä on kvanttitietokone?" | \
            podman exec -i ollama-gpu ollama run $model
        ) &

        pid=$!
        sleep 2

        # Monitoroi GPU:ta testin aikana
        echo ""
        echo "GPU-käyttö testin aikana:"
        nvidia-smi --query-gpu=utilization.gpu,utilization.memory --format=csv

        wait $pid

        echo -e "${GREEN}✅ GPU-testi valmis${NC}"
    else
        echo "❌ Mallin lataus epäonnistui"
    fi
}

# Luo GPU-optimoitu Modelfile
create_gpu_modelfile() {
    echo ""
    echo "🔧 Luo GPU-optimoitu Modelfile"
    echo ""

    read -p "Anna pohjamallin nimi (esim. llama3.2:latest): " base_model
    read -p "Anna uuden mallin nimi: " new_model

    # Tarkista VRAM ja aseta parametrit
    vram=$(get_vram)

    if [ "$vram" -ge 16000 ]; then
        gpu_layers=99
        batch_size=1024
        ctx_length=8192
    elif [ "$vram" -ge 8000 ]; then
        gpu_layers=40
        batch_size=512
        ctx_length=4096
    else
        gpu_layers=20
        batch_size=256
        ctx_length=2048
    fi

    cat > /tmp/${new_model}.modelfile << EOF
FROM $base_model

# GPU-optimoinnit (VRAM: ${vram}MB)
PARAMETER num_gpu $gpu_layers
PARAMETER num_batch $batch_size
PARAMETER num_ctx $ctx_length
PARAMETER num_thread 8

# Suorituskyky
PARAMETER temperature 0.7
PARAMETER top_k 40
PARAMETER top_p 0.9
PARAMETER repeat_penalty 1.1

# GPU-kiihdytetty järjestelmäviesti
SYSTEM You are an AI assistant optimized for GPU acceleration with ${vram}MB VRAM.
EOF

    echo "Modelfile luotu: /tmp/${new_model}.modelfile"

    read -p "Luodaanko malli? (k/e): " create
    if [ "$create" = "k" ]; then
        podman exec -i ollama-gpu ollama create $new_model < /tmp/${new_model}.modelfile
        echo -e "${GREEN}✅ GPU-optimoitu malli luotu: $new_model${NC}"
    fi
}

# Vertaa CPU vs GPU suorituskykyä
benchmark_gpu() {
    echo ""
    echo "⚡ GPU vs CPU suorituskykytesti"
    echo ""

    # Valitse malli
    echo "Ladatut mallit:"
    podman exec ollama-gpu ollama list 2>/dev/null || podman exec ollama ollama list

    read -p "Anna testattava malli: " model

    # Testiprompt
    prompt="Kirjoita 100 sanan tarina tekoälystä, joka oppii pelaamaan shakkia."

    echo ""
    echo "📝 Testiprompt: $prompt"
    echo ""

    # GPU-testi (jos GPU-kontti käynnissä)
    if podman ps | grep -q ollama-gpu; then
        echo "🎮 GPU-testi alkaa..."
        start_gpu=$(date +%s)

        echo "$prompt" | podman exec -i ollama-gpu ollama run $model > /tmp/gpu_output.txt 2>&1

        end_gpu=$(date +%s)
        gpu_time=$((end_gpu - start_gpu))

        echo -e "${GREEN}GPU-aika: ${gpu_time}s${NC}"

        # Näytä GPU-käyttö
        echo "GPU-käyttö testin aikana:"
        nvidia-smi --query-gpu=utilization.gpu,utilization.memory,power.draw --format=csv
    fi

    # CPU-testi (jos CPU-kontti käynnissä)
    if podman ps | grep -q "ollama" | grep -v gpu; then
        echo ""
        echo "💻 CPU-testi alkaa..."
        start_cpu=$(date +%s)

        echo "$prompt" | podman exec -i ollama ollama run $model > /tmp/cpu_output.txt 2>&1

        end_cpu=$(date +%s)
        cpu_time=$((end_cpu - start_cpu))

        echo -e "${BLUE}CPU-aika: ${cpu_time}s${NC}"
    fi

    # Vertailu
    if [ ! -z "$gpu_time" ] && [ ! -z "$cpu_time" ]; then
        speedup=$(echo "scale=2; $cpu_time / $gpu_time" | bc)
        echo ""
        echo "📊 TULOKSET:"
        echo "============"
        echo "GPU: ${gpu_time}s"
        echo "CPU: ${cpu_time}s"
        echo -e "${GREEN}⚡ GPU on ${speedup}x nopeampi!${NC}"
    fi
}

# Näytä GPU-käyttö reaaliajassa
monitor_gpu() {
    echo "📊 GPU-monitorointi (Ctrl+C lopettaa)"
    echo ""

    watch -n 1 'nvidia-smi --query-gpu=name,utilization.gpu,utilization.memory,memory.used,memory.free,temperature.gpu,power.draw --format=csv | column -t -s ","'
}

# Päävalikko
main_menu() {
    while true; do
        echo ""
        echo -e "${BLUE}╔══════════════════════════════════════════════╗${NC}"
        echo -e "${BLUE}║${NC}     🎮 GPU-mallien hallinta                 ${BLUE}║${NC}"
        echo -e "${BLUE}╚══════════════════════════════════════════════╝${NC}"
        echo ""
        echo "1) Näytä suositellut mallit"
        echo "2) Lataa GPU-optimoitu malli"
        echo "3) Luo oma GPU-malli (Modelfile)"
        echo "4) Suorituskykytesti (GPU vs CPU)"
        echo "5) GPU-monitorointi reaaliajassa"
        echo "6) Listaa ladatut mallit"
        echo "0) Poistu"
        echo ""

        read -p "Valinta: " choice

        case $choice in
            1) show_recommended_models ;;
            2) load_gpu_model ;;
            3) create_gpu_modelfile ;;
            4) benchmark_gpu ;;
            5) monitor_gpu ;;
            6) podman exec ollama-gpu ollama list || podman exec ollama ollama list ;;
            0) exit 0 ;;
            *) echo "Virheellinen valinta" ;;
        esac

        if [ "$choice" != "5" ] && [ "$choice" != "0" ]; then
            echo ""
            read -p "Paina Enter jatkaaksesi..."
        fi
    done
}

# Suorita
main_menu