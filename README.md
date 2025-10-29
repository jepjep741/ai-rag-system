# AI RAG System

Local AI RAG (Retrieval-Augmented Generation) system using Ollama language model and Open WebUI.

## Features

- **Ollama**: Local LLM (Large Language Model) service
- **Open WebUI**: Modern web interface
- **ChromaDB & Qdrant**: Vector databases for document retrieval
- **RAG functionality**: Query information from your own documents
- **Fully local**: All data stays on your machine

## Requirements

- Docker and Docker Compose
- Minimum 8GB RAM (16GB recommended)
- 20GB free disk space

## Installation and Startup

### Quick Start

```bash
# Start the system
./start.sh

# Or use the management script
./manage.sh
```

### Manual Startup

```bash
# Start containers
docker-compose up -d

# Pull language models
docker exec ollama ollama pull llama3.2:latest
docker exec ollama ollama pull nomic-embed-text:latest
```

## Usage

### 1. Open the Web UI
Navigate to: http://localhost:3000

### 2. Add Documents
You can add documents in two ways:

**Method 1: Copy files to documents folder**
```bash
cp my-documents/* ./documents/
```

**Method 2: Use Open WebUI**
- Click on "Documents" or "Knowledge" section
- Upload files through the interface

### 3. Ask Questions
Once documents are added, you can ask questions about them in the chat.

## Supported File Formats

- PDF (.pdf)
- Text files (.txt, .md, .rst)
- Word documents (.docx, .doc)
- HTML (.html, .htm)
- JSON (.json)
- CSV (.csv)

## Language Models

### Default Models
- **llama3.2:latest**: General-purpose model (3.2B parameters)
- **mistral:latest**: Powerful medium-sized model (7B parameters)
- **nomic-embed-text**: Embedding model for document vectorization

### Add More Models

```bash
# Codellama for programming
docker exec ollama ollama pull codellama:7b

# Smaller model (less memory)
docker exec ollama ollama pull phi3:mini
```

## Management Script

Use `./manage.sh` for easy management:

- Start/stop system
- View logs
- Download new models
- Add documents
- Backup data

## Configuration

### Edit .env file

```bash
# Change ports if needed
WEBUI_PORT=3000
CHROMA_PORT=8000

# Modify RAG settings
RAG_CHUNK_SIZE=1500
RAG_TOP_K=5
```

### Resource Limits

Edit `docker-compose.yml`:

```yaml
deploy:
  resources:
    limits:
      memory: 8G  # Adjust as needed
```

## Troubleshooting

### Ollama Won't Start
```bash
# Check logs
docker-compose logs ollama

# Ensure port is free
sudo lsof -i :11434
```

### Out of Memory
- Use smaller models (3B or 7B)
- Increase Docker memory limit
- Close other applications

### Documents Not Visible
```bash
# Check file permissions
ls -la documents/

# Restart
docker-compose restart open-webui
```

## Backup

```bash
# Backup all data
./manage.sh
# Select 9 (Backup data)

# Or manually
tar -czf backup_$(date +%Y%m%d).tar.gz documents/ data/ chroma_data/
```

## Uninstall

```bash
# Stop and remove containers
docker-compose down -v

# Remove all data (WARNING!)
rm -rf models/ data/ documents/ chroma_data/ qdrant_data/
```

## Security

- System is intended for local use
- Don't expose ports to internet without authentication
- Enable login by setting `WEBUI_AUTH=true`

## More Information

- [Ollama documentation](https://ollama.ai/docs)
- [Open WebUI documentation](https://docs.openwebui.com)
- [ChromaDB documentation](https://docs.trychroma.com)

## Troubleshooting and Support

If you encounter issues:
1. Check Docker logs: `docker-compose logs`
2. Ensure all ports are available
3. Verify sufficient memory and disk space