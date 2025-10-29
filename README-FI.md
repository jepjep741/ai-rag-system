# AI RAG -järjestelmä

Paikallinen AI RAG (Retrieval-Augmented Generation) -järjestelmä, joka käyttää Ollama-kielimallia ja Open WebUI:ta.

## Ominaisuudet

- **Ollama**: Paikallinen LLM (Large Language Model) -palvelu
- **Open WebUI**: Moderni web-käyttöliittymä
- **ChromaDB & Qdrant**: Vektoritietokannat dokumenttien hakuun
- **RAG-toiminnallisuus**: Hae tietoa omista dokumenteistasi
- **Täysin paikallinen**: Kaikki data pysyy omalla koneellasi

## Vaatimukset

- Docker ja Docker Compose
- Vähintään 8GB RAM-muistia (suositus 16GB)
- 20GB vapaata levytilaa

## Asennus ja käynnistys

### Nopea käynnistys

```bash
# Käynnistä järjestelmä
./start.sh

# Tai käytä hallintaskriptiä
./manage.sh
```

### Manuaalinen käynnistys

```bash
# Käynnistä kontit
docker-compose up -d

# Lataa kielimallit
docker exec ollama ollama pull llama3.2:latest
docker exec ollama ollama pull nomic-embed-text:latest
```

## Käyttö

### 1. Avaa Open WebUI
Mene selaimella osoitteeseen: http://localhost:3000

### 2. Lisää dokumentteja
Voit lisätä dokumentteja kahdella tavalla:

**Tapa 1: Kopioi tiedostot documents-kansioon**
```bash
cp omat-dokumentit/* ./documents/
```

**Tapa 2: Käytä Open WebUI:ta**
- Klikkaa "Documents" tai "Knowledge" -osiota
- Lataa tiedostoja käyttöliittymän kautta

### 3. Kysy kysymyksiä
Kun dokumentit on lisätty, voit kysyä niistä kysymyksiä chatissa.

## Tuetut tiedostomuodot

- PDF (.pdf)
- Tekstitiedostot (.txt, .md, .rst)
- Word-dokumentit (.docx, .doc)
- HTML (.html, .htm)
- JSON (.json)
- CSV (.csv)

## Kielimallit

### Oletusmallit
- **llama3.2:latest**: Yleistarkoituksellinen malli (3.2B parametria)
- **mistral:latest**: Tehokas keskikokoinen malli (7B parametria)
- **nomic-embed-text**: Embedding-malli dokumenttien vektorointiin

### Lisää malleja

```bash
# Codellama ohjelmointi
docker exec ollama ollama pull codellama:7b

# Suomenkielinen malli (jos saatavilla)
docker exec ollama ollama pull finnish-gpt:latest

# Pienempi malli (vähemmän muistia)
docker exec ollama ollama pull phi3:mini
```

## Hallintaskripti

Käytä `./manage.sh` skriptiä helppoon hallintaan:

- Käynnistä/pysäytä järjestelmä
- Näytä lokit
- Lataa uusia malleja
- Lisää dokumentteja
- Varmuuskopioi data

## Konfigurointi

### Muokkaa .env tiedostoa

```bash
# Vaihda portteja tarvittaessa
WEBUI_PORT=3000
CHROMA_PORT=8000

# Muuta RAG-asetuksia
RAG_CHUNK_SIZE=1500
RAG_TOP_K=5
```

### Resurssirajoitukset

Muokkaa `docker-compose.yml` tiedostossa:

```yaml
deploy:
  resources:
    limits:
      memory: 8G  # Muuta tarpeen mukaan
```

## Vianmääritys

### Ollama ei käynnisty
```bash
# Tarkista lokit
docker-compose logs ollama

# Varmista että portti on vapaa
sudo lsof -i :11434
```

### Muisti loppuu
- Käytä pienempiä malleja (3B tai 7B)
- Kasvata Docker-muistirajoitusta
- Sulje muut ohjelmat

### Dokumentit eivät näy
```bash
# Tarkista tiedostojen oikeudet
ls -la documents/

# Käynnistä uudelleen
docker-compose restart open-webui
```

## Varmuuskopiointi

```bash
# Varmuuskopioi kaikki data
./manage.sh
# Valitse 9 (Varmuuskopioi data)

# Tai manuaalisesti
tar -czf backup_$(date +%Y%m%d).tar.gz documents/ data/ chroma_data/
```

## Poistaminen

```bash
# Pysäytä ja poista kontit
docker-compose down -v

# Poista kaikki data (VAROITUS!)
rm -rf models/ data/ documents/ chroma_data/ qdrant_data/
```

## Turvallisuus

- Järjestelmä on tarkoitettu paikalliseen käyttöön
- Älä avaa portteja internettiin ilman autentikointia
- Voit ottaa käyttöön kirjautumisen muuttamalla `WEBUI_AUTH=true`

## Lisätietoja

- [Ollama dokumentaatio](https://ollama.ai/docs)
- [Open WebUI dokumentaatio](https://docs.openwebui.com)
- [ChromaDB dokumentaatio](https://docs.trychroma.com)

## Ongelmatilanteet ja tuki

Jos kohtaat ongelmia:
1. Tarkista Docker-lokit: `docker-compose logs`
2. Varmista että kaikki portit ovat vapaana
3. Tarkista että sinulla on riittävästi muistia ja levytilaa