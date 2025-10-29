#!/bin/bash

echo "🚀 Käynnistetään AI RAG -järjestelmä (Rootless Podman)..."

# Tarkista Podman
if ! command -v podman &> /dev/null; then
    echo "❌ Podman ei ole asennettu. Asenna Podman ensin."
    echo "   Ubuntu/Debian: sudo apt-get install podman"
    echo "   Fedora: sudo dnf install podman"
    echo "   Arch: sudo pacman -S podman"
    exit 1
fi

# Tarkista podman-compose
if ! command -v podman-compose &> /dev/null; then
    echo "⚠️  podman-compose ei ole asennettu. Asennetaan pip:llä..."
    pip3 install --user podman-compose

    if ! command -v podman-compose &> /dev/null; then
        echo "❌ podman-compose asennus epäonnistui."
        echo "   Asenna manuaalisesti: pip3 install --user podman-compose"
        exit 1
    fi
fi

# Näytä Podman-versio
echo "📦 Podman versio: $(podman --version)"

# Aseta rootless-asetukset
echo "🔧 Konfiguroidaan rootless Podman..."

# Tarkista subuid ja subgid
if ! grep -q "^${USER}:" /etc/subuid; then
    echo "⚠️  Subuid/subgid ei konfiguroitu. Lisää seuraavat rivit:"
    echo "   sudo usermod --add-subuids 100000-165535 --add-subgids 100000-165535 ${USER}"
    echo "   Ja kirjaudu uudelleen sisään."
fi

# Luo tarvittavat kansiot käyttäjän home-hakemistoon
echo "📁 Luodaan tarvittavat kansiot..."
mkdir -p ${HOME}/.local/share/ai-rag/{models,data,documents,chroma_data,qdrant_data,qdrant_snapshots}

# Kopioi dokumentit jos on
if [ -d "./documents" ] && [ "$(ls -A ./documents)" ]; then
    echo "📄 Kopioidaan dokumentit..."
    cp -r ./documents/* ${HOME}/.local/share/ai-rag/documents/
fi

# Aseta loginctl linger (säilyttää palvelut kirjautumisen jälkeen)
echo "⚙️  Asetetaan loginctl linger..."
loginctl enable-linger ${USER}

# Tarkista cgroup v2
if [ ! -f "/sys/fs/cgroup/cgroup.controllers" ]; then
    echo "⚠️  Cgroup v2 ei ole käytössä. Suorituskyky voi olla rajoitettu."
fi

# Käynnistä pod ensin
echo "🌐 Luodaan pod..."
podman pod create --name ai-rag-pod \
    -p 3000:3000 \
    -p 11434:11434 \
    -p 8000:8000 \
    -p 6333:6333 \
    2>/dev/null || echo "Pod on jo olemassa"

# Käynnistä palvelut podman-composella
echo "🐳 Käynnistetään kontit rootless-tilassa..."
podman-compose -f podman-compose.yml up -d

# Tarkista kontit
echo "⏳ Tarkistetaan konttien tila..."
sleep 5
podman ps

# Odota Ollama-palvelun käynnistymistä
echo "⏳ Odotetaan Ollama-palvelun käynnistymistä..."
for i in {1..30}; do
    if podman exec ollama curl -s http://localhost:11434/ > /dev/null 2>&1; then
        echo "✅ Ollama käynnistynyt!"
        break
    fi
    echo -n "."
    sleep 2
done

# Lataa mallit
echo "📥 Ladataan kielimallit..."
echo "   Tämä voi kestää 5-15 minuuttia ensimmäisellä kerralla..."

podman exec ollama ollama pull llama3.2:latest || echo "⚠️  Mallin lataus epäonnistui, yritä myöhemmin uudelleen"
podman exec ollama ollama pull nomic-embed-text:latest || echo "⚠️  Embedding-mallin lataus epäonnistui"

# Näytä tila
echo ""
echo "📊 Järjestelmän tila:"
podman ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

echo ""
echo "✅ Järjestelmä käynnistetty rootless-tilassa!"
echo ""
echo "📌 Palvelut:"
echo "   - Open WebUI: http://localhost:3000"
echo "   - Ollama API: http://localhost:11434"
echo "   - ChromaDB: http://localhost:8000"
echo "   - Qdrant: http://localhost:6333"
echo ""
echo "📂 Data sijainti: ${HOME}/.local/share/ai-rag/"
echo "💡 Lisää dokumentteja: ${HOME}/.local/share/ai-rag/documents/"
echo ""
echo "🔒 Rootless-tila: Kaikki kontit toimivat käyttäjäoikeuksilla"
echo "📝 Lokit: podman-compose logs -f [palvelu]"