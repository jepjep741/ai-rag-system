#!/bin/bash

# Värit
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo "🧪 Podman Rootless -testaus"
echo "============================"
echo ""

# Testaa Podman
echo "1. Testataan Podman..."
if podman --version > /dev/null 2>&1; then
    echo -e "${GREEN}✅ Podman asennettu: $(podman --version)${NC}"
else
    echo -e "${RED}❌ Podman ei ole asennettu${NC}"
    exit 1
fi

# Testaa rootless
echo "2. Tarkistetaan rootless-tila..."
if podman info 2>/dev/null | grep -q "rootless: true"; then
    echo -e "${GREEN}✅ Rootless-tila aktiivinen${NC}"
else
    echo -e "${YELLOW}⚠️  Rootless-tila ei ole aktiivinen${NC}"
fi

# Testaa podman-compose
echo "3. Testataan podman-compose..."
if podman-compose --version > /dev/null 2>&1; then
    echo -e "${GREEN}✅ podman-compose asennettu: $(podman-compose --version)${NC}"
else
    echo -e "${RED}❌ podman-compose ei ole asennettu${NC}"
    echo "   Asenna: pip3 install --user podman-compose"
fi

# Tarkista subuid/subgid
echo "4. Tarkistetaan käyttäjän namespace..."
if grep -q "^${USER}:" /etc/subuid && grep -q "^${USER}:" /etc/subgid; then
    echo -e "${GREEN}✅ Subuid/subgid konfiguroitu käyttäjälle ${USER}${NC}"
    echo "   Subuid: $(grep "^${USER}:" /etc/subuid)"
    echo "   Subgid: $(grep "^${USER}:" /etc/subgid)"
else
    echo -e "${RED}❌ Subuid/subgid ei konfiguroitu${NC}"
    echo "   Suorita: sudo usermod --add-subuids 100000-165535 --add-subgids 100000-165535 ${USER}"
fi

# Testaa yksinkertainen kontti
echo "5. Testataan kontin ajaminen..."
if podman run --rm docker.io/library/alpine echo "Hello from Podman" > /dev/null 2>&1; then
    echo -e "${GREEN}✅ Konttien ajaminen toimii${NC}"
else
    echo -e "${RED}❌ Konttien ajaminen epäonnistui${NC}"
fi

# Tarkista portit
echo "6. Tarkistetaan vapaat portit..."
ports=(3000 11434 8000 6333)
all_free=true

for port in "${ports[@]}"; do
    if ss -tulpn 2>/dev/null | grep -q ":$port "; then
        echo -e "${RED}❌ Portti $port on käytössä${NC}"
        all_free=false
    else
        echo -e "${GREEN}✅ Portti $port on vapaa${NC}"
    fi
done

# Tarkista data-kansio
echo "7. Tarkistetaan data-kansio..."
DATA_DIR="${HOME}/.local/share/ai-rag"
if [ -d "$DATA_DIR" ]; then
    echo -e "${GREEN}✅ Data-kansio olemassa: $DATA_DIR${NC}"
    echo "   Koko: $(du -sh $DATA_DIR 2>/dev/null | cut -f1)"
else
    echo -e "${YELLOW}⚠️  Data-kansio puuttuu, luodaan...${NC}"
    mkdir -p $DATA_DIR/{models,data,documents,chroma_data,qdrant_data}
fi

# Tarkista cgroup
echo "8. Tarkistetaan cgroup-versio..."
if [ -f "/sys/fs/cgroup/cgroup.controllers" ]; then
    echo -e "${GREEN}✅ Cgroup v2 käytössä (suositeltu)${NC}"
else
    echo -e "${YELLOW}⚠️  Cgroup v1 käytössä (toimii, mutta v2 suositellaan)${NC}"
fi

# Tarkista systemd --user
echo "9. Tarkistetaan systemd --user..."
if systemctl --user status > /dev/null 2>&1; then
    echo -e "${GREEN}✅ Systemd --user toimii${NC}"
else
    echo -e "${YELLOW}⚠️  Systemd --user ei toimi kunnolla${NC}"
fi

# Yhteenveto
echo ""
echo "======================================="
if [ "$all_free" = true ] && grep -q "^${USER}:" /etc/subuid; then
    echo -e "${GREEN}✅ Järjestelmä valmis Podman-käyttöön!${NC}"
    echo ""
    echo "Seuraavat vaiheet:"
    echo "1. Käynnistä järjestelmä: ./podman-start.sh"
    echo "2. Hallitse järjestelmää: ./podman-manage.sh"
else
    echo -e "${YELLOW}⚠️  Joitakin ongelmia havaittu${NC}"
    echo ""
    echo "Korjaa ongelmat ja aja testi uudelleen."
fi
echo "======================================="