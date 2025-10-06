#!/bin/bash

set -e
source config/.env
export PATH=$PWD/bin:$PATH

echo "🚀 === INICIANDO RED USFCI CON FABRIC CA ==="
echo ""

# ============================================
# PASO 1: INICIAR FABRIC CAs
# ============================================
echo "📋 PASO 1/5: Iniciando Certificate Authorities..."
./scripts/ca-up.sh

if [ $? -ne 0 ]; then
    echo "❌ Error iniciando las CAs"
    exit 1
fi

echo ""
echo "⏳ Esperando que las CAs estén completamente listas..."
sleep 10

# ============================================
# PASO 2: REGISTRAR Y ENROLLAR IDENTIDADES
# ============================================
echo ""
echo "📋 PASO 2/5: Creando identidades (orderer, peers, admins)..."
./scripts/register-enroll.sh

if [ $? -ne 0 ]; then
    echo "❌ Error creando identidades"
    exit 1
fi

# ============================================
# PASO 3: GENERAR ARTEFACTOS DEL CANAL
# ============================================
echo ""
echo "📋 PASO 3/5: Generando artefactos del canal..."
./scripts/generate-artifacts.sh

if [ $? -ne 0 ]; then
    echo "❌ Error generando artefactos"
    exit 1
fi

# ============================================
# PASO 4: INICIAR RED DE PEERS Y ORDERER
# ============================================
echo ""
echo "📋 PASO 4/5: Iniciando red de peers y orderer..."

# Iniciar contenedores
echo "🐳 Iniciando contenedores de la red..."
docker-compose -f docker/docker-compose-network.yaml up -d

# Esperar
echo "⏳ Esperando que los contenedores estén listos..."
sleep 15

# ============================================
# PASO 5: VERIFICAR ESTADO
# ============================================
echo ""
echo "📋 PASO 5/5: Verificando estado del sistema..."
echo ""
echo "📊 Certificate Authorities:"
docker ps --filter "name=ca-" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" | head -5

echo ""
echo "📊 Red Blockchain:"
docker ps --filter "name=peer\|orderer\|couchdb" --format "table {{.Names}}\t{{.Status}}" | grep -v "ca-"

echo ""
echo "🎉 === RED INICIADA EXITOSAMENTE ==="
echo ""
echo "📍 Endpoints de CAs (para crear usuarios dinámicos):"
echo "   - Orderer CA: https://localhost:7054"
echo "   - Sunwest CA: https://localhost:8054"
echo "   - FCI CA:     https://localhost:9054"
echo "   - Goldman CA: https://localhost:10054"
echo ""
echo "📍 Endpoints de la Red:"
echo "   - Orderer: localhost:7050"
echo "   - Sunwest: localhost:7051"
echo "   - FCI:     localhost:8051"
echo "   - Goldman: localhost:9051"
echo ""
echo "👤 Crear usuarios dinámicos:"
echo "   ./scripts/create-user.sh sunwest john.doe mypassword"
echo "   ./scripts/create-user.sh fci jane.smith secretpass"
echo ""
echo "⚡ Siguiente paso: Crear el canal"
echo "   ./scripts/create-channel.sh"