#!/bin/bash

echo "🧪 AI RAG -järjestelmän pikatesti"
echo "================================="
echo ""

# Tarkista Docker
echo "1. Tarkistetaan Docker..."
if docker --version > /dev/null 2>&1; then
    echo "✅ Docker asennettu: $(docker --version)"
else
    echo "❌ Docker ei ole asennettu!"
    exit 1
fi

# Tarkista Docker Compose
echo "2. Tarkistetaan Docker Compose..."
if docker-compose --version > /dev/null 2>&1; then
    echo "✅ Docker Compose asennettu: $(docker-compose --version)"
elif docker compose version > /dev/null 2>&1; then
    echo "✅ Docker Compose (plugin) asennettu: $(docker compose version)"
else
    echo "❌ Docker Compose ei ole asennettu!"
    exit 1
fi

# Tarkista portit
echo "3. Tarkistetaan vapaat portit..."
ports=(3000 11434 8000 6333)
all_free=true

for port in "${ports[@]}"; do
    if lsof -Pi :$port -sTCP:LISTEN -t >/dev/null 2>&1; then
        echo "❌ Portti $port on käytössä!"
        all_free=false
    else
        echo "✅ Portti $port on vapaa"
    fi
done

if [ "$all_free" = false ]; then
    echo ""
    echo "⚠️ Jotkut portit ovat käytössä. Pysäytä kyseiset palvelut tai muuta portteja .env-tiedostossa."
fi

# Tarkista muisti
echo "4. Tarkistetaan järjestelmäresurssit..."
total_mem=$(free -g | awk '/^Mem:/{print $2}')
echo "   Muisti yhteensä: ${total_mem}GB"

if [ "$total_mem" -lt 8 ]; then
    echo "⚠️ Suositus: Vähintään 8GB muistia. Käytä pieniä malleja."
elif [ "$total_mem" -lt 16 ]; then
    echo "✅ Muisti riittävä perusmallille (7B parametria)"
else
    echo "✅ Muisti riittävä suuremmille malleille"
fi

# Tarkista levytila
echo "5. Tarkistetaan levytila..."
available_space=$(df -h . | awk 'NR==2 {print $4}')
echo "   Vapaa levytila: $available_space"

# Luo esimerkkidokumentti
echo "6. Luodaan esimerkkidokumentti..."
mkdir -p documents

cat > documents/esimerkki.txt << 'EOF'
AI RAG -järjestelmän testidokumentti

Tämä on esimerkkidokumentti, jota voit käyttää testataksesi RAG-toiminnallisuutta.

RAG (Retrieval-Augmented Generation) yhdistää tiedonhaun ja generatiivisen AI:n.
Järjestelmä voi:
- Hakea tietoa dokumenteista
- Vastata kysymyksiin dokumenttien pohjalta
- Yhdistää tietoa useista lähteistä

Testikysymyksiä:
1. Mitä RAG tarkoittaa?
2. Mitä järjestelmä voi tehdä?
3. Miten RAG toimii?

Tämä dokumentti on tallennettu paikallisesti ja käsitellään täysin yksityisesti.
EOF

echo "✅ Esimerkkidokumentti luotu: documents/esimerkki.txt"

echo ""
echo "🎉 Järjestelmä on valmis käynnistettäväksi!"
echo ""
echo "Seuraavat vaiheet:"
echo "1. Käynnistä järjestelmä: ./start.sh"
echo "2. Odota että mallit latautuvat (voi kestää 5-10 min)"
echo "3. Avaa selaimella: http://localhost:3000"
echo "4. Testaa kysymällä: 'Mitä RAG tarkoittaa?'"