#!/bin/bash

echo "🛑 Pysäytetään AI RAG -järjestelmä (Podman)..."

# Pysäytä kontit
podman-compose -f podman-compose.yml down

# Poista pod jos on
podman pod rm -f ai-rag-pod 2>/dev/null

# Näytä jäljellä olevat kontit
echo ""
echo "📊 Jäljellä olevat kontit:"
podman ps -a

echo "✅ Järjestelmä pysäytetty!"
echo ""
echo "💾 Data säilytetty: ${HOME}/.local/share/ai-rag/"