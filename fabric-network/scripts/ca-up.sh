#!/bin/bash

set -e
source config/.env
export PATH=$PWD/bin:$PATH

echo "🏛️  === INICIANDO FABRIC CAs ==="

# ----------------------------------
# 🧹 Limpiar archivos previos
# ----------------------------------
echo "🛑 Deteniendo CAs existentes..."
docker-compose -f docker/docker-compose-ca.yaml down -v 2>/dev/null || true

echo "🧹 Limpiando certificados anteriores..."
if [ -d "organizations/peerOrganizations" ]; then
    sudo rm -rf organizations/peerOrganizations
fi
if [ -d "organizations/ordererOrganizations" ]; then
    sudo rm -rf organizations/ordererOrganizations
fi
if [ -d "organizations/fabric-ca" ]; then
    sudo rm -rf organizations/fabric-ca
fi

# ----------------------------------
# 📁 Crear estructura de directorios
# ----------------------------------
mkdir -p organizations/fabric-ca/ordererOrg
mkdir -p organizations/fabric-ca/sunwest
mkdir -p organizations/fabric-ca/fci
mkdir -p organizations/fabric-ca/goldman

# ----------------------------------
# 🐳 Iniciar CAs
# ----------------------------------
echo "🐳 Iniciando Certificate Authorities..."
docker-compose -f docker/docker-compose-ca.yaml up -d

# ----------------------------------
# ⏳ Esperar a que arranquen
# ----------------------------------
echo "⏳ Esperando que las CAs estén listas..."
sleep 5

# ----------------------------------
# 📊 Mostrar estado
# ----------------------------------
echo "📊 Estado de las CAs:"
docker ps --filter "name=ca-" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

echo ""
echo "✅ === CAs INICIADAS EXITOSAMENTE ==="
echo ""
echo "📍 Endpoints de las CAs:"
echo "   - OrdererOrg CA: https://localhost:7054"
echo "   - Sunwest CA:    https://localhost:8054"
echo "   - FCI CA:        https://localhost:9054"
echo "   - Goldman CA:    https://localhost:10054"
echo ""
echo "🔑 Credenciales por defecto:"
echo "   - Usuario: admin"
echo "   - Password: adminpw"
echo ""
echo "⚡ Siguiente paso: ejecutar ./scripts/register-enroll.sh"
