#!/bin/bash

# Hallintaskripti AI RAG -järjestelmälle

show_menu() {
    echo ""
    echo "🤖 AI RAG -järjestelmän hallinta"
    echo "================================"
    echo "1) Käynnistä järjestelmä"
    echo "2) Pysäytä järjestelmä"
    echo "3) Näytä lokit"
    echo "4) Lataa uusi malli"
    echo "5) Listaa ladatut mallit"
    echo "6) Lisää dokumentteja"
    echo "7) Näytä järjestelmän tila"
    echo "8) Tyhjennä vektoritietokanta"
    echo "9) Varmuuskopioi data"
    echo "10) Palauta varmuuskopio"
    echo "0) Poistu"
    echo ""
}

start_system() {
    ./start.sh
}

stop_system() {
    ./stop.sh
}

show_logs() {
    echo "Valitse palvelu:"
    echo "1) Ollama"
    echo "2) Open WebUI"
    echo "3) ChromaDB"
    echo "4) Kaikki"
    read -p "Valinta: " service_choice

    case $service_choice in
        1) docker-compose logs -f ollama ;;
        2) docker-compose logs -f open-webui ;;
        3) docker-compose logs -f chromadb ;;
        4) docker-compose logs -f ;;
        *) echo "Virheellinen valinta" ;;
    esac
}

pull_model() {
    read -p "Anna mallin nimi (esim. codellama:7b): " model_name
    docker exec ollama ollama pull $model_name
    echo "✅ Malli $model_name ladattu!"
}

list_models() {
    echo "📋 Ladatut mallit:"
    docker exec ollama ollama list
}

add_documents() {
    echo "📂 Dokumenttikansio: ./documents/"
    echo "Voit lisätä dokumentteja seuraavilla tavoilla:"
    echo "1. Kopioi tiedostot ./documents/ kansioon"
    echo "2. Käytä Open WebUI:ta (http://localhost:3000)"
    echo ""
    read -p "Haluatko avata dokumenttikansion? (k/e): " open_folder
    if [ "$open_folder" = "k" ]; then
        xdg-open ./documents/ 2>/dev/null || open ./documents/ 2>/dev/null || echo "Avaa kansio manuaalisesti: $(pwd)/documents/"
    fi
}

show_status() {
    echo "📊 Järjestelmän tila:"
    docker-compose ps
    echo ""
    echo "💾 Levytilan käyttö:"
    du -sh models/ data/ documents/ chroma_data/ qdrant_data/ 2>/dev/null
}

clear_vectordb() {
    echo "⚠️  Tämä tyhjentää vektoritietokannan!"
    read -p "Oletko varma? (kyllä/ei): " confirm
    if [ "$confirm" = "kyllä" ]; then
        docker-compose stop chromadb qdrant
        rm -rf chroma_data/* qdrant_data/*
        docker-compose start chromadb qdrant
        echo "✅ Vektoritietokanta tyhjennetty!"
    fi
}

backup_data() {
    timestamp=$(date +%Y%m%d_%H%M%S)
    backup_dir="backups/backup_$timestamp"
    mkdir -p $backup_dir

    echo "📦 Varmuuskopioidaan..."
    cp -r documents/ $backup_dir/
    cp -r data/ $backup_dir/
    cp -r chroma_data/ $backup_dir/
    cp -r qdrant_data/ $backup_dir/

    tar -czf $backup_dir.tar.gz $backup_dir
    rm -rf $backup_dir

    echo "✅ Varmuuskopioitu: $backup_dir.tar.gz"
}

restore_backup() {
    echo "Käytettävissä olevat varmuuskopiot:"
    ls -la backups/*.tar.gz 2>/dev/null || echo "Ei varmuuskopioita"

    read -p "Anna varmuuskopion nimi: " backup_file
    if [ -f "backups/$backup_file" ]; then
        tar -xzf backups/$backup_file -C backups/
        backup_name=${backup_file%.tar.gz}

        cp -r backups/$backup_name/* ./
        rm -rf backups/$backup_name

        echo "✅ Varmuuskopio palautettu!"
    else
        echo "❌ Varmuuskopiota ei löydy"
    fi
}

# Pääsilmukka
while true; do
    show_menu
    read -p "Valitse toiminto: " choice

    case $choice in
        1) start_system ;;
        2) stop_system ;;
        3) show_logs ;;
        4) pull_model ;;
        5) list_models ;;
        6) add_documents ;;
        7) show_status ;;
        8) clear_vectordb ;;
        9) backup_data ;;
        10) restore_backup ;;
        0) echo "Heippa! 👋"; exit 0 ;;
        *) echo "Virheellinen valinta!" ;;
    esac

    if [ "$choice" != "3" ]; then
        read -p "Paina Enter jatkaaksesi..."
    fi
done