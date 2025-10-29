#!/bin/bash

echo "🛑 Pysäytetään GPU AI RAG -järjestelmä..."

# Pysäytä GPU-kontit
podman-compose -f podman-compose-gpu.yml down

# Näytä GPU-muistin vapautuminen
if command -v nvidia-smi &> /dev/null; then
    echo ""
    echo "GPU-muisti vapautettu:"
    nvidia-smi --query-gpu=memory.used,memory.free --format=csv
fi

echo "✅ GPU-järjestelmä pysäytetty!"
echo ""
echo "💾 Data säilytetty: ${HOME}/.local/share/ai-rag-gpu/"