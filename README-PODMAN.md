# AI RAG -järjestelmä Rootless Podmanilla

Tämä on rootless Podman-versio AI RAG -järjestelmästä. Kaikki kontit toimivat käyttäjäoikeuksilla ilman root-oikeuksia.

## 🚀 Pikaohje

```bash
# 1. Asenna ja konfiguroi Podman (jos ei vielä asennettu)
./podman-setup.sh

# 2. Käynnistä järjestelmä
./podman-start.sh

# 3. Avaa selaimessa
http://localhost:3000
```

## 📋 Vaatimukset

- Linux-käyttöjärjestelmä (Ubuntu, Fedora, Debian, Arch, openSUSE)
- Podman 4.0 tai uudempi
- podman-compose
- Python 3.8+
- 8GB RAM (suositus 16GB)
- 20GB vapaata levytilaa

## 🔧 Asennus

### Automaattinen asennus

```bash
# Suorita asennusohjelma
./podman-setup.sh
```

Skripti:
- Asentaa Podmanin ja podman-composen
- Konfiguroi rootless-asetukset
- Luo tarvittavat konfiguraatiotiedostot
- Testaa asennuksen

### Manuaalinen asennus

#### Ubuntu/Debian:
```bash
sudo apt-get update
sudo apt-get install -y podman podman-compose
```

#### Fedora:
```bash
sudo dnf install -y podman podman-compose
```

#### Arch Linux:
```bash
sudo pacman -Syu podman podman-compose
```

## 🔐 Rootless-konfigurointi

### 1. Aseta subuid/subgid
```bash
sudo usermod --add-subuids 100000-165535 --add-subgids 100000-165535 $USER
```

### 2. Kirjaudu ulos ja takaisin sisään

### 3. Varmista loginctl linger
```bash
loginctl enable-linger $USER
```

### 4. Tarkista rootless-tila
```bash
podman info | grep rootless
# rootless: true
```

## 📦 Käyttö

### Käynnistys ja pysäytys

```bash
# Käynnistä järjestelmä
./podman-start.sh

# Pysäytä järjestelmä
./podman-stop.sh

# Hallintapaneeli
./podman-manage.sh
```

### Hallintaskriptin ominaisuudet

Käytä `./podman-manage.sh` täyteen hallintaan:

- 🚀 Käynnistä/pysäytä/uudelleenkäynnistä järjestelmä
- 📊 Näytä järjestelmän tila ja resurssien käyttö
- 📜 Näytä lokit reaaliajassa
- 📥 Lataa uusia kielimalleja
- 📂 Hallitse dokumentteja
- 💾 Varmuuskopioi ja palauta data
- 🔧 Systemd-integraatio
- 🐛 Vianmääritystyökalut

## 📁 Tiedostojen sijainti

Rootless Podman tallentaa datan käyttäjän kotihakemistoon:

```
${HOME}/.local/share/ai-rag/
├── models/        # Ollama-mallit
├── data/          # Open WebUI data
├── documents/     # RAG-dokumentit
├── chroma_data/   # ChromaDB vektoritietokanta
└── qdrant_data/   # Qdrant vektoritietokanta
```

## 🔄 Systemd-integraatio

### Automaattinen käynnistys kirjautumisen yhteydessä

```bash
# Luo systemd-palvelu (podman-setup.sh tekee tämän)
systemctl --user enable ai-rag-podman.service

# Käynnistä palvelu
systemctl --user start ai-rag-podman.service

# Näytä tila
systemctl --user status ai-rag-podman.service

# Näytä lokit
journalctl --user -u ai-rag-podman.service -f
```

## 🐳 Podman vs Docker erot

### Rootless-toiminta
- Ei vaadi root-oikeuksia
- Turvallisempi - kontit toimivat käyttäjän oikeuksilla
- Ei dockr-daemonia - suora kernel-integraatio

### Komennot
```bash
# Docker -> Podman
docker ps       -> podman ps
docker images   -> podman images
docker exec     -> podman exec
docker logs     -> podman logs
```

### Verkot
Podman käyttää rootless-tilassa slirp4netns-verkkoa:
- Portit avataan käyttäjän prosessina
- Ei vaadi root-oikeuksia porttien avaamiseen > 1024

## 🔍 Vianmääritys

### Podman ei toimi

```bash
# Tarkista asennus
podman --version

# Tarkista rootless
podman info | grep rootless

# Testaa yksinkertainen kontti
podman run --rm docker.io/hello-world
```

### Subuid/subgid-ongelmat

```bash
# Tarkista asetukset
grep $USER /etc/subuid /etc/subgid

# Jos puuttuu, lisää
sudo usermod --add-subuids 100000-165535 --add-subgids 100000-165535 $USER

# Kirjaudu ulos ja sisään
```

### Porttiongelmat

```bash
# Tarkista käytössä olevat portit
ss -tulpn | grep -E "3000|11434|8000|6333"

# Vaihda portteja podman-compose.yml tiedostossa
```

### SELinux-ongelmat

```bash
# Tarkista SELinux
getenforce

# Jos Enforcing, lisää :Z volyymeihin
volumes:
  - ./data:/data:Z
```

### Muistiongelmat

```bash
# Tarkista muistin käyttö
podman stats

# Rajoita muistia podman-compose.yml:ssä
deploy:
  resources:
    limits:
      memory: 4G
```

## 🛠️ Kehittyneet asetukset

### Käytä GPU:ta (NVIDIA)

```yaml
# Lisää podman-compose.yml:ään
devices:
  - nvidia.com/gpu=all
```

### Vaihtoehtoinen verkko

```bash
# Luo custom-verkko
podman network create ai-rag-net --subnet 10.89.0.0/16

# Käytä compose-tiedostossa
networks:
  default:
    external:
      name: ai-rag-net
```

### Monitorointi

```bash
# Podman-tapahtumat
podman events

# Järjestelmän metrics
podman system df

# Konttien tilastot
podman stats
```

## 📊 Suorituskyvyn optimointi

### 1. Käytä nativeoverlay storage-driveria
```bash
# Tarkista nykyinen
podman info | grep -i storage

# Vaihda ~/.config/containers/storage.conf
[storage]
driver = "overlay"
```

### 2. Ota käyttöön buildkit
```bash
export BUILDKIT_PROGRESS=plain
```

### 3. Rajoita CPU:n käyttöä
```yaml
deploy:
  resources:
    limits:
      cpus: '2'
```

## 🔒 Turvallisuus

Rootless Podman on turvallisempi kuin Docker:

- ✅ Ei root-daemon-prosessia
- ✅ Käyttäjäkohtainen namespace-eristys
- ✅ SELinux/AppArmor-tuki
- ✅ Seccomp-suodattimet
- ✅ Ei privileged-portteja (< 1024) ilman CAP_NET_BIND_SERVICE

## 📚 Lisätietoja

- [Podman dokumentaatio](https://docs.podman.io/)
- [Rootless containers](https://github.com/containers/podman/blob/main/docs/tutorials/rootless_tutorial.md)
- [Podman Compose](https://github.com/containers/podman-compose)

## ❓ Usein kysytyt kysymykset

### Miksi Podman Dockerin sijaan?
- Ei vaadi root-oikeuksia
- Ei daemonia - turvallisempi
- Docker-yhteensopiva
- Systemd-integraatio

### Toimiiko Docker-imaget?
Kyllä! Podman on Docker-yhteensopiva ja käyttää samoja imageja.

### Voinko käyttää docker-composea?
Podman-compose on suositeltu, mutta voit käyttää myös:
```bash
podman system service --time=0 &
export DOCKER_HOST=unix://$XDG_RUNTIME_DIR/podman/podman.sock
docker-compose up
```

### Miten päivitän Podmanin?
```bash
# Ubuntu/Debian
sudo apt-get update && sudo apt-get upgrade podman

# Fedora
sudo dnf upgrade podman

# Arch
sudo pacman -Syu podman
```