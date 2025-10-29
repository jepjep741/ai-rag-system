#!/bin/bash

# Podman Rootless hallintaskripti AI RAG -järjestelmälle

# Värit
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Data-kansio
DATA_DIR="${HOME}/.local/share/ai-rag"

show_menu() {
    clear
    echo -e "${BLUE}╔══════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║${NC}  🤖 AI RAG Podman Rootless -hallinta        ${BLUE}║${NC}"
    echo -e "${BLUE}╚══════════════════════════════════════════════╝${NC}"
    echo ""
    echo "1)  🚀 Käynnistä järjestelmä"
    echo "2)  🛑 Pysäytä järjestelmä"
    echo "3)  🔄 Käynnistä uudelleen"
    echo "4)  📊 Näytä järjestelmän tila"
    echo "5)  📜 Näytä lokit"
    echo "6)  📥 Lataa uusi malli"
    echo "7)  📋 Listaa ladatut mallit"
    echo "8)  📂 Hallitse dokumentteja"
    echo "9)  🧹 Tyhjennä vektoritietokanta"
    echo "10) 💾 Varmuuskopioi data"
    echo "11) 📦 Palauta varmuuskopio"
    echo "12) 🔍 Tarkista Podman-konfiguraatio"
    echo "13) 🔧 Systemd-palvelujen hallinta"
    echo "14) 📈 Näytä resurssien käyttö"
    echo "15) 🐛 Vianmääritys"
    echo "0)  ❌ Poistu"
    echo ""
    echo -e "${BLUE}═══════════════════════════════════════════════${NC}"
}

start_system() {
    echo -e "${GREEN}🚀 Käynnistetään järjestelmä...${NC}"
    ./podman-start.sh
}

stop_system() {
    echo -e "${RED}🛑 Pysäytetään järjestelmä...${NC}"
    ./podman-stop.sh
}

restart_system() {
    echo -e "${YELLOW}🔄 Käynnistetään järjestelmä uudelleen...${NC}"
    ./podman-stop.sh
    sleep 3
    ./podman-start.sh
}

show_status() {
    echo -e "${BLUE}📊 Järjestelmän tila:${NC}"
    echo ""

    # Näytä kontit
    echo "Kontit:"
    podman ps --format "table {{.Names}}\t{{.Status}}\t{{.Created}}"

    echo ""
    echo "Pod-tila:"
    podman pod ps

    echo ""
    echo "Verkot:"
    podman network ls

    echo ""
    echo "Volyymit:"
    podman volume ls

    echo ""
    echo "Levytilan käyttö:"
    if [ -d "$DATA_DIR" ]; then
        du -sh $DATA_DIR/* 2>/dev/null | head -10
    fi
}

show_logs() {
    echo "Valitse palvelu:"
    echo "1) Ollama"
    echo "2) Open WebUI"
    echo "3) ChromaDB"
    echo "4) Qdrant"
    echo "5) Kaikki"
    echo "6) Podman tapahtumat"
    read -p "Valinta: " log_choice

    case $log_choice in
        1) podman logs -f ollama ;;
        2) podman logs -f open-webui ;;
        3) podman logs -f chromadb ;;
        4) podman logs -f qdrant ;;
        5) podman-compose logs -f ;;
        6) podman events --since 1h ;;
        *) echo "Virheellinen valinta" ;;
    esac
}

pull_model() {
    echo -e "${GREEN}📥 Mallien lataus${NC}"
    echo ""
    echo "Suositellut mallit:"
    echo "1) llama3.2:latest (3.2B - Nopea, pieni)"
    echo "2) mistral:latest (7B - Tasapainoinen)"
    echo "3) codellama:7b (7B - Ohjelmointiin)"
    echo "4) phi3:mini (3.8B - Erittäin pieni)"
    echo "5) mixtral:8x7b (47B - Suuri, tarkka)"
    echo "6) Muu (anna nimi)"

    read -p "Valinta: " model_choice

    case $model_choice in
        1) model_name="llama3.2:latest" ;;
        2) model_name="mistral:latest" ;;
        3) model_name="codellama:7b" ;;
        4) model_name="phi3:mini" ;;
        5) model_name="mixtral:8x7b" ;;
        6) read -p "Anna mallin nimi: " model_name ;;
        *) echo "Virheellinen valinta"; return ;;
    esac

    echo -e "${YELLOW}Ladataan mallia $model_name...${NC}"
    podman exec ollama ollama pull $model_name

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Malli $model_name ladattu!${NC}"
    else
        echo -e "${RED}❌ Mallin lataus epäonnistui${NC}"
    fi
}

list_models() {
    echo -e "${BLUE}📋 Ladatut mallit:${NC}"
    podman exec ollama ollama list
}

manage_documents() {
    echo -e "${BLUE}📂 Dokumenttien hallinta${NC}"
    echo ""
    echo "1) Näytä dokumentit"
    echo "2) Lisää dokumentti"
    echo "3) Poista dokumentti"
    echo "4) Skannaa ja validoi dokumentit"
    echo "5) Avaa dokumenttikansio"

    read -p "Valinta: " doc_choice

    case $doc_choice in
        1)
            echo "Dokumentit:"
            ls -la $DATA_DIR/documents/
            echo ""
            echo "Yhteensä: $(find $DATA_DIR/documents -type f | wc -l) tiedostoa"
            ;;
        2)
            read -p "Anna tiedoston polku: " file_path
            if [ -f "$file_path" ]; then
                cp "$file_path" $DATA_DIR/documents/
                echo -e "${GREEN}✅ Dokumentti lisätty${NC}"
            else
                echo -e "${RED}❌ Tiedostoa ei löydy${NC}"
            fi
            ;;
        3)
            ls $DATA_DIR/documents/
            read -p "Anna poistettavan tiedoston nimi: " file_name
            rm -i "$DATA_DIR/documents/$file_name"
            ;;
        4)
            python3 document_processor.py --dir $DATA_DIR/documents --validate
            ;;
        5)
            xdg-open $DATA_DIR/documents 2>/dev/null || open $DATA_DIR/documents 2>/dev/null || echo "Kansio: $DATA_DIR/documents"
            ;;
        *)
            echo "Virheellinen valinta"
            ;;
    esac
}

clear_vectordb() {
    echo -e "${YELLOW}⚠️  Tämä tyhjentää vektoritietokannan!${NC}"
    read -p "Oletko varma? (kyllä/ei): " confirm

    if [ "$confirm" = "kyllä" ]; then
        podman stop chromadb qdrant
        rm -rf $DATA_DIR/chroma_data/* $DATA_DIR/qdrant_data/*
        podman start chromadb qdrant
        echo -e "${GREEN}✅ Vektoritietokanta tyhjennetty!${NC}"
    fi
}

backup_data() {
    echo -e "${BLUE}💾 Varmuuskopiointi${NC}"

    timestamp=$(date +%Y%m%d_%H%M%S)
    backup_dir="backups/backup_$timestamp"
    mkdir -p backups

    echo "Varmuuskopioidaan..."
    tar -czf backups/backup_$timestamp.tar.gz \
        -C $DATA_DIR \
        documents data chroma_data qdrant_data 2>/dev/null

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Varmuuskopioitu: backups/backup_$timestamp.tar.gz${NC}"
        echo "Koko: $(du -h backups/backup_$timestamp.tar.gz | cut -f1)"
    else
        echo -e "${RED}❌ Varmuuskopiointi epäonnistui${NC}"
    fi
}

restore_backup() {
    echo -e "${BLUE}📦 Varmuuskopion palautus${NC}"
    echo ""
    echo "Käytettävissä olevat varmuuskopiot:"

    if [ -d "backups" ]; then
        ls -lah backups/*.tar.gz 2>/dev/null || echo "Ei varmuuskopioita"
    else
        echo "Ei varmuuskopioita"
        return
    fi

    read -p "Anna varmuuskopion nimi (esim. backup_20240101_120000.tar.gz): " backup_file

    if [ -f "backups/$backup_file" ]; then
        echo -e "${YELLOW}Palautetaan varmuuskopio...${NC}"
        tar -xzf backups/$backup_file -C $DATA_DIR
        echo -e "${GREEN}✅ Varmuuskopio palautettu!${NC}"
    else
        echo -e "${RED}❌ Varmuuskopiota ei löydy${NC}"
    fi
}

check_podman_config() {
    echo -e "${BLUE}🔍 Podman-konfiguraation tarkistus${NC}"
    echo ""

    # Podman versio
    echo "Podman versio:"
    podman --version

    # Rootless-tila
    echo ""
    echo "Rootless-tila:"
    podman info | grep -E "rootless|graphRoot|runRoot"

    # Subuid/subgid
    echo ""
    echo "Subuid/subgid:"
    grep "^${USER}:" /etc/subuid /etc/subgid 2>/dev/null || echo "Ei konfiguroitu"

    # Cgroup versio
    echo ""
    echo "Cgroup versio:"
    if [ -f "/sys/fs/cgroup/cgroup.controllers" ]; then
        echo "Cgroup v2 (suositeltu)"
    else
        echo "Cgroup v1"
    fi

    # Storage driver
    echo ""
    echo "Storage driver:"
    podman info | grep -i "storage driver"

    # Network backend
    echo ""
    echo "Network backend:"
    podman info | grep -i "network backend"
}

manage_systemd() {
    echo -e "${BLUE}🔧 Systemd-palvelujen hallinta${NC}"
    echo ""
    echo "1) Näytä palvelun tila"
    echo "2) Käynnistä palvelu"
    echo "3) Pysäytä palvelu"
    echo "4) Ota palvelu käyttöön (automaattinen käynnistys)"
    echo "5) Poista palvelu käytöstä"
    echo "6) Näytä palvelun lokit"

    read -p "Valinta: " systemd_choice

    case $systemd_choice in
        1) systemctl --user status ai-rag-podman.service ;;
        2) systemctl --user start ai-rag-podman.service ;;
        3) systemctl --user stop ai-rag-podman.service ;;
        4) systemctl --user enable ai-rag-podman.service ;;
        5) systemctl --user disable ai-rag-podman.service ;;
        6) journalctl --user -u ai-rag-podman.service -f ;;
        *) echo "Virheellinen valinta" ;;
    esac
}

show_resource_usage() {
    echo -e "${BLUE}📈 Resurssien käyttö${NC}"
    echo ""

    # CPU ja muisti
    echo "Konttien resurssien käyttö:"
    podman stats --no-stream

    echo ""
    echo "Levytilan käyttö:"
    podman system df

    echo ""
    echo "Järjestelmän muisti:"
    free -h

    echo ""
    echo "Podman-tietokannan koko:"
    du -sh ${HOME}/.local/share/containers/ 2>/dev/null
}

troubleshoot() {
    echo -e "${BLUE}🐛 Vianmääritys${NC}"
    echo ""
    echo "1) Tarkista Podman-tapahtumat"
    echo "2) Näytä virhelokit"
    echo "3) Tarkista porttien käyttö"
    echo "4) Testaa verkkoyhteyksiä"
    echo "5) Puhdista käyttämättömät resurssit"
    echo "6) Nollaa Podman-tietokanta"
    echo "7) Tarkista SELinux/AppArmor"

    read -p "Valinta: " trouble_choice

    case $trouble_choice in
        1)
            echo "Viimeisimmät tapahtumat:"
            podman events --since 1h --until now
            ;;
        2)
            echo "Virhelokit:"
            journalctl --user -xe | grep -i "podman\|container" | tail -20
            ;;
        3)
            echo "Porttien käyttö:"
            ss -tulpn | grep -E "3000|11434|8000|6333"
            ;;
        4)
            echo "Testataan verkkoyhteyksiä..."
            podman exec ollama ping -c 2 open-webui 2>/dev/null && echo "✅ Ollama -> OpenWebUI OK" || echo "❌ Ollama -> OpenWebUI FAIL"
            ;;
        5)
            echo "Puhdistetaan käyttämättömät resurssit..."
            podman system prune -a
            ;;
        6)
            echo -e "${YELLOW}⚠️ Tämä nollaa Podman-tietokannan!${NC}"
            read -p "Oletko varma? (kyllä/ei): " reset_confirm
            if [ "$reset_confirm" = "kyllä" ]; then
                podman system reset
            fi
            ;;
        7)
            echo "SELinux tila:"
            getenforce 2>/dev/null || echo "SELinux ei käytössä"
            echo ""
            echo "AppArmor tila:"
            aa-status 2>/dev/null | head -5 || echo "AppArmor ei käytössä"
            ;;
        *)
            echo "Virheellinen valinta"
            ;;
    esac
}

# Pääsilmukka
while true; do
    show_menu
    read -p "Valitse toiminto: " choice

    case $choice in
        1) start_system ;;
        2) stop_system ;;
        3) restart_system ;;
        4) show_status ;;
        5) show_logs ;;
        6) pull_model ;;
        7) list_models ;;
        8) manage_documents ;;
        9) clear_vectordb ;;
        10) backup_data ;;
        11) restore_backup ;;
        12) check_podman_config ;;
        13) manage_systemd ;;
        14) show_resource_usage ;;
        15) troubleshoot ;;
        0) echo -e "${GREEN}Heippa! 👋${NC}"; exit 0 ;;
        *) echo -e "${RED}Virheellinen valinta!${NC}" ;;
    esac

    if [[ ! "$choice" =~ ^(5|0)$ ]]; then
        echo ""
        read -p "Paina Enter jatkaaksesi..."
    fi
done