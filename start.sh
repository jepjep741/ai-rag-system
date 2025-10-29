#!/bin/bash

echo "🚀 Käynnistetään AI RAG -järjestelmä..."

# Tarkista Docker
if ! command -v docker &> /dev/null; then
    echo "❌ Docker ei ole asennettu. Asenna Docker ensin."
    exit 1
fi

if ! command -v docker-compose &> /dev/null && ! docker compose version &> /dev/null; then
    echo "❌ Docker Compose ei ole asennettu."
    exit 1
fi

# Luo tarvittavat kansiot
echo "📁 Luodaan tarvittavat kansiot..."
mkdir -p documents models data chroma_data qdrant_data qdrant_snapshots

# Käynnistä palvelut
echo "🐳 Käynnistetään Docker-kontit..."
docker-compose up -d

# Odota että Ollama käynnistyy
echo "⏳ Odotetaan Ollama-palvelun käynnistymistä..."
sleep 10

# Lataa mallit
echo "📥 Ladataan kielimallit..."
docker exec ollama ollama pull llama3.2:latest
docker exec ollama ollama pull nomic-embed-text:latest

echo "✅ Järjestelmä käynnistetty!"
echo ""
echo "📌 Palvelut:"
echo "   - Open WebUI: http://localhost:3000"
echo "   - Ollama API: http://localhost:11434"
echo "   - ChromaDB: http://localhost:8000"
echo "   - Qdrant: http://localhost:6333"
echo ""
echo "📂 Lisää dokumentteja kansioon: ./documents/"
echo "💡 Voit lisätä dokumentteja Open WebUI:n kautta tai suoraan documents-kansioon"