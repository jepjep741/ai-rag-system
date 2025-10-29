# AI RAG System - Complete Documentation

A fully local AI RAG (Retrieval-Augmented Generation) system with multiple deployment options.

## 🌐 Available Languages / Kielet

- [English Documentation](README-EN.md)
- [Suomenkielinen dokumentaatio](README.md)

## 🚀 Deployment Options

This project includes three deployment configurations:

### 1. Docker Version
Standard Docker deployment for general use.
- [English Guide](README-EN.md)
- [Finnish Guide](README.md)

### 2. Rootless Podman Version
Enhanced security with rootless containers, no root privileges required.
- [English Guide](README-PODMAN-EN.md)
- [Finnish Guide](README-PODMAN.md)

### 3. GPU-Accelerated Version
NVIDIA GPU acceleration for 5-10x faster performance.
- [English Guide](README-GPU-EN.md)
- [Finnish Guide](README-GPU.md)

## 📋 Quick Comparison

| Feature | Docker | Podman Rootless | GPU Version |
|---------|--------|-----------------|-------------|
| Root privileges | Required | Not required | Not required |
| Security | Standard | Enhanced | Enhanced |
| Performance | 1x | 1x | 5-10x |
| GPU support | No | Optional | Yes |
| Memory usage | Standard | Standard | Higher |
| Complexity | Simple | Moderate | Advanced |

## 🎯 Which Version Should I Choose?

- **Docker Version**: If you want the simplest setup and already have Docker installed
- **Podman Rootless**: If security is a priority and you don't want to run containers as root
- **GPU Version**: If you have an NVIDIA GPU and need maximum performance

## 📦 Main Features

- ✅ **Fully Local** - All data stays on your machine
- ✅ **Privacy First** - No cloud dependencies
- ✅ **RAG Capability** - Query your own documents
- ✅ **Modern UI** - Clean web interface
- ✅ **Multiple Models** - Support for various LLMs
- ✅ **Vector Search** - ChromaDB and Qdrant support

## 🚀 Quick Start

### Docker
```bash
./start.sh
# Open http://localhost:3000
```

### Podman Rootless
```bash
./podman-start.sh
# Open http://localhost:3000
```

### GPU Version
```bash
./podman-gpu-start.sh
# Open http://localhost:3001
```

## 📂 Project Structure

```
ai-rag-system/
├── Docker Files
│   ├── docker-compose.yml
│   ├── docker-compose.prod.yml
│   ├── start.sh
│   ├── stop.sh
│   └── manage.sh
├── Podman Files
│   ├── podman-compose.yml
│   ├── podman-setup.sh
│   ├── podman-start.sh
│   ├── podman-stop.sh
│   └── podman-manage.sh
├── GPU Files
│   ├── podman-compose-gpu.yml
│   ├── gpu-setup.sh
│   ├── gpu-models.sh
│   ├── gpu-test.sh
│   ├── podman-gpu-start.sh
│   └── podman-gpu-stop.sh
├── Documentation
│   ├── README-EN.md         (Docker - English)
│   ├── README.md            (Docker - Finnish)
│   ├── README-PODMAN-EN.md  (Podman - English)
│   ├── README-PODMAN.md     (Podman - Finnish)
│   ├── README-GPU-EN.md     (GPU - English)
│   └── README-GPU.md        (GPU - Finnish)
└── Utilities
    ├── document_processor.py
    ├── quick-test.sh
    └── .env
```

## 🛠️ Components

- **Ollama** - Local LLM runtime
- **Open WebUI** - Web interface for interaction
- **ChromaDB** - Vector database for document storage
- **Qdrant** - Alternative vector database
- **Podman/Docker** - Container runtime

## 📊 System Requirements

### Minimum
- 8GB RAM
- 20GB disk space
- 4 CPU cores
- Linux/macOS/Windows (WSL2)

### Recommended
- 16GB RAM
- 50GB disk space
- 8 CPU cores
- NVIDIA GPU with 8GB+ VRAM (for GPU version)

## 🔒 Security Features

- Local deployment - no external API calls
- Rootless container option (Podman)
- No telemetry or data collection
- Configurable authentication
- Network isolation

## 📝 License

MIT License - See LICENSE file for details

## 🤝 Contributing

Contributions are welcome! Please read the contributing guidelines before submitting PRs.

## 📧 Support

For issues and questions:
- Open an issue on GitHub
- Check existing documentation
- Review troubleshooting guides in respective README files

## 🙏 Acknowledgments

- Ollama team for the local LLM runtime
- Open WebUI developers
- ChromaDB and Qdrant teams
- Podman/Docker communities

---

**Choose your preferred deployment method from the documentation links above to get started!**