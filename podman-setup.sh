#!/bin/bash

echo "🔧 Podman Rootless -asennusohjelma AI RAG -järjestelmälle"
echo "=========================================================="
echo ""

# Värit
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Tarkista käyttöjärjestelmä
detect_os() {
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        OS=$ID
        VER=$VERSION_ID
    else
        echo -e "${RED}Käyttöjärjestelmää ei tunnistettu${NC}"
        exit 1
    fi
}

# Asenna Podman
install_podman() {
    echo "📦 Asennetaan Podman..."

    case $OS in
        ubuntu|debian)
            sudo apt-get update
            sudo apt-get install -y podman podman-compose python3-pip
            ;;
        fedora)
            sudo dnf install -y podman podman-compose
            ;;
        centos|rhel|rocky|almalinux)
            sudo dnf install -y podman python3-pip
            pip3 install --user podman-compose
            ;;
        arch|manjaro)
            sudo pacman -Syu --noconfirm podman podman-compose
            ;;
        opensuse*)
            sudo zypper install -y podman python3-pip
            pip3 install --user podman-compose
            ;;
        *)
            echo -e "${RED}Käyttöjärjestelmää $OS ei tueta automaattisesti${NC}"
            echo "Asenna Podman manuaalisesti: https://podman.io/getting-started/installation"
            exit 1
            ;;
    esac
}

# Konfiguroi rootless
configure_rootless() {
    echo "🔐 Konfiguroidaan rootless-asetukset..."

    # Tarkista ja aseta subuid/subgid
    if ! grep -q "^${USER}:" /etc/subuid; then
        echo "Asetetaan subuid/subgid käyttäjälle ${USER}..."
        sudo usermod --add-subuids 100000-165535 --add-subgids 100000-165535 ${USER}
        echo -e "${YELLOW}⚠️  Sinun täytyy kirjautua ulos ja takaisin sisään muutosten voimaantuloon!${NC}"
        NEED_RELOGIN=1
    fi

    # Aseta loginctl linger
    loginctl enable-linger ${USER}

    # Tarkista ja aseta user.max_user_namespaces
    if [ -f /proc/sys/user/max_user_namespaces ]; then
        max_ns=$(cat /proc/sys/user/max_user_namespaces)
        if [ "$max_ns" -eq 0 ]; then
            echo "Asetetaan user.max_user_namespaces..."
            echo "user.max_user_namespaces=28633" | sudo tee /etc/sysctl.d/userns.conf
            sudo sysctl -p /etc/sysctl.d/userns.conf
        fi
    fi

    # Tarkista cgroup v2
    if [ -f "/sys/fs/cgroup/cgroup.controllers" ]; then
        echo -e "${GREEN}✅ Cgroup v2 on käytössä${NC}"
    else
        echo -e "${YELLOW}⚠️  Cgroup v1 havaittu. Suositellaan päivittämistä v2:een parempaan suorituskykyyn${NC}"
    fi

    # Aseta XDG_RUNTIME_DIR
    if [ -z "$XDG_RUNTIME_DIR" ]; then
        export XDG_RUNTIME_DIR="/run/user/$(id -u)"
        echo "export XDG_RUNTIME_DIR=/run/user/$(id -u)" >> ~/.bashrc
    fi
}

# Luo Podman-konfiguraatio
create_podman_config() {
    echo "⚙️  Luodaan Podman-konfiguraatio..."

    # Luo containers.conf
    mkdir -p ${HOME}/.config/containers
    cat > ${HOME}/.config/containers/containers.conf << EOF
[containers]
# Rootless-asetukset
userns = "auto"
netns = "private"
# Turvallisuusasetukset
seccomp_profile = "/usr/share/containers/seccomp.json"
apparmor_profile = "container-default"
# Resurssirajoitukset
pids_limit = 2048
# Logging
log_driver = "journald"

[network]
default_subnet = "10.88.0.0/16"

[engine]
# Runtime
runtime = "crun"
# Verkko
network_backend = "netavark"
# Tietokannat
database_backend = "sqlite"
EOF

    # Luo storage.conf rootless-tilalle
    cat > ${HOME}/.config/containers/storage.conf << EOF
[storage]
driver = "overlay"
runroot = "/run/user/$(id -u)/containers"
graphroot = "${HOME}/.local/share/containers/storage"

[storage.options]
mount_program = "/usr/bin/fuse-overlayfs"
ignore_chown_errors = "true"

[storage.options.overlay]
mountopt = "nodev,metacopy=on"
EOF

    # Luo registries.conf
    cat > ${HOME}/.config/containers/registries.conf << EOF
unqualified-search-registries = ["docker.io", "ghcr.io", "quay.io"]

[[registry]]
location = "docker.io"
insecure = false

[[registry]]
location = "ghcr.io"
insecure = false
EOF
}

# Testaa Podman
test_podman() {
    echo "🧪 Testataan Podman-asennus..."

    # Tarkista versio
    if podman --version > /dev/null 2>&1; then
        echo -e "${GREEN}✅ Podman asennettu: $(podman --version)${NC}"
    else
        echo -e "${RED}❌ Podman ei toimi oikein${NC}"
        return 1
    fi

    # Testaa rootless
    if podman info | grep -q "rootless: true"; then
        echo -e "${GREEN}✅ Rootless-tila aktiivinen${NC}"
    else
        echo -e "${YELLOW}⚠️  Rootless-tila ei ole aktiivinen${NC}"
    fi

    # Testaa kontin ajaminen
    echo "Testataan kontin ajamista..."
    if podman run --rm docker.io/library/hello-world > /dev/null 2>&1; then
        echo -e "${GREEN}✅ Konttien ajaminen toimii${NC}"
    else
        echo -e "${RED}❌ Konttien ajaminen epäonnistui${NC}"
        return 1
    fi

    return 0
}

# Luo systemd-palvelut
create_systemd_services() {
    echo "🔄 Luodaan systemd-palvelut automaattista käynnistystä varten..."

    mkdir -p ${HOME}/.config/systemd/user

    # Luo palvelu AI RAG -järjestelmälle
    cat > ${HOME}/.config/systemd/user/ai-rag-podman.service << EOF
[Unit]
Description=AI RAG System (Rootless Podman)
Wants=network-online.target
After=network-online.target
RequiresMountsFor=%t/containers

[Service]
Type=simple
RemainAfterExit=yes
WorkingDirectory=${PWD}
ExecStart=/usr/bin/podman-compose -f podman-compose.yml up -d
ExecStop=/usr/bin/podman-compose -f podman-compose.yml down
Restart=on-failure
RestartSec=30

[Install]
WantedBy=default.target
EOF

    # Lataa ja aktivoi palvelu
    systemctl --user daemon-reload
    echo -e "${GREEN}✅ Systemd-palvelu luotu${NC}"
    echo "   Ota käyttöön: systemctl --user enable ai-rag-podman.service"
    echo "   Käynnistä: systemctl --user start ai-rag-podman.service"
}

# Pääohjelma
main() {
    echo "Tämä skripti asentaa ja konfiguroi Podmanin rootless-tilaan."
    echo ""

    # Tunnista käyttöjärjestelmä
    detect_os
    echo "🖥️  Käyttöjärjestelmä: $OS $VER"

    # Tarkista onko Podman jo asennettu
    if command -v podman &> /dev/null; then
        echo -e "${GREEN}✅ Podman on jo asennettu${NC}"
        read -p "Haluatko jatkaa konfigurointiin? (k/e): " continue_config
        if [ "$continue_config" != "k" ]; then
            exit 0
        fi
    else
        read -p "Asennetaanko Podman? (k/e): " install_answer
        if [ "$install_answer" = "k" ]; then
            install_podman
        else
            echo "Podman vaaditaan jatkamiseen."
            exit 1
        fi
    fi

    # Konfiguroi rootless
    configure_rootless

    # Luo konfiguraatiot
    create_podman_config

    # Testaa asennus
    if test_podman; then
        echo -e "${GREEN}✅ Podman on valmis käyttöön!${NC}"
    else
        echo -e "${RED}❌ Podman-asennus vaatii vianmääritystä${NC}"
        exit 1
    fi

    # Tarjoa systemd-palvelut
    read -p "Haluatko luoda systemd-palvelut automaattista käynnistystä varten? (k/e): " systemd_answer
    if [ "$systemd_answer" = "k" ]; then
        create_systemd_services
    fi

    # Loppuyhteenveto
    echo ""
    echo "======================================"
    echo -e "${GREEN}✅ Podman rootless valmis käyttöön!${NC}"
    echo "======================================"
    echo ""
    echo "Seuraavat vaiheet:"
    echo "1. Käynnistä AI RAG: ./podman-start.sh"
    echo "2. Pysäytä järjestelmä: ./podman-stop.sh"
    echo "3. Hallinta: ./podman-manage.sh"
    echo ""

    if [ "$NEED_RELOGIN" = "1" ]; then
        echo -e "${YELLOW}⚠️  TÄRKEÄÄ: Kirjaudu ulos ja takaisin sisään rootless-asetusten aktivoimiseksi!${NC}"
    fi
}

# Suorita pääohjelma
main