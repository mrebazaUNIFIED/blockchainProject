#!/bin/bash

set -e

echo "🧹 === LIMPIANDO TODO EL ENTORNO ==="

# Detener y eliminar contenedores
echo "🛑 Deteniendo contenedores..."
docker-compose -f docker/docker-compose-network.yaml down -v --remove-orphans 2>/dev/null || true
docker-compose -f docker/docker-compose-ca.yaml down -v --remove-orphans 2>/dev/null || true

# Limpiar directorios con sudo (archivos creados por Docker)
echo "🗑️  Eliminando directorios..."
if [ -d "organizations" ]; then
    sudo rm -rf organizations/
fi

if [ -d "channel-artifacts" ]; then
    sudo rm -rf channel-artifacts/
fi

# Limpiar volúmenes de Docker
echo "📦 Limpiando volúmenes de Docker..."
docker volume prune -f

echo ""
echo "✅ === LIMPIEZA COMPLETA ==="
echo "Ahora puedes ejecutar: ./scripts/network-up.sh"