#!/bin/bash

set -e
source config/.env
export PATH=$PWD/bin:$PATH
export FABRIC_CFG_PATH=$PWD/config

echo "📺 === CREANDO CANAL ${CHANNEL_NAME} ==="

# Variables comunes
ORDERER_CA=${PWD}/organizations/ordererOrganizations/usfci.network/orderers/orderer.usfci.network/msp/tlscacerts/tlsca.usfci.network-cert.pem
CHANNEL_TX_FILE=./channel-artifacts/${CHANNEL_NAME}.tx
BLOCKFILE=./channel-artifacts/${CHANNEL_NAME}.block

# ============================================
# PASO 1: CREAR EL CANAL (desde Sunwest)
# ============================================
echo ""
echo "📋 PASO 1/4: Creando canal desde Sunwest..."

export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_LOCALMSPID="SunwestMSP"
export CORE_PEER_TLS_ROOTCERT_FILE=${PWD}/organizations/peerOrganizations/sunwest.usfci.network/peers/peer0.sunwest.usfci.network/tls/ca.crt
export CORE_PEER_MSPCONFIGPATH=${PWD}/organizations/peerOrganizations/sunwest.usfci.network/users/Admin@sunwest.usfci.network/msp
export CORE_PEER_ADDRESS=localhost:7051

peer channel create \
    -o localhost:7050 \
    -c $CHANNEL_NAME \
    -f $CHANNEL_TX_FILE \
    --outputBlock $BLOCKFILE \
    --tls \
    --cafile $ORDERER_CA

echo "✅ Canal creado: ${BLOCKFILE}"

# ============================================
# PASO 2: UNIR SUNWEST AL CANAL
# ============================================
echo ""
echo "📋 PASO 2/4: Uniendo Sunwest al canal..."

peer channel join -b $BLOCKFILE

echo "✅ Sunwest unido al canal"

# ============================================
# PASO 3: UNIR FCI AL CANAL
# ============================================
echo ""
echo "📋 PASO 3/4: Uniendo FCI al canal..."

export CORE_PEER_LOCALMSPID="FCIMSP"
export CORE_PEER_TLS_ROOTCERT_FILE=${PWD}/organizations/peerOrganizations/fci.usfci.network/peers/peer0.fci.usfci.network/tls/ca.crt
export CORE_PEER_MSPCONFIGPATH=${PWD}/organizations/peerOrganizations/fci.usfci.network/users/Admin@fci.usfci.network/msp
export CORE_PEER_ADDRESS=localhost:8051

peer channel join -b $BLOCKFILE

echo "✅ FCI unido al canal"

# ============================================
# PASO 4: UNIR GOLDMAN AL CANAL
# ============================================
echo ""
echo "📋 PASO 4/4: Uniendo Goldman al canal..."

export CORE_PEER_LOCALMSPID="GoldmanMSP"
export CORE_PEER_TLS_ROOTCERT_FILE=${PWD}/organizations/peerOrganizations/goldman.usfci.network/peers/peer0.goldman.usfci.network/tls/ca.crt
export CORE_PEER_MSPCONFIGPATH=${PWD}/organizations/peerOrganizations/goldman.usfci.network/users/Admin@goldman.usfci.network/msp
export CORE_PEER_ADDRESS=localhost:9051

peer channel join -b $BLOCKFILE

echo "✅ Goldman unido al canal"

# ============================================
# VERIFICACIÓN
# ============================================
echo ""
echo "🔍 Verificando que todos los peers estén en el canal..."
echo ""

echo "📊 Sunwest:"
export CORE_PEER_LOCALMSPID="SunwestMSP"
export CORE_PEER_TLS_ROOTCERT_FILE=${PWD}/organizations/peerOrganizations/sunwest.usfci.network/peers/peer0.sunwest.usfci.network/tls/ca.crt
export CORE_PEER_MSPCONFIGPATH=${PWD}/organizations/peerOrganizations/sunwest.usfci.network/users/Admin@sunwest.usfci.network/msp
export CORE_PEER_ADDRESS=localhost:7051
peer channel list

echo ""
echo "📊 FCI:"
export CORE_PEER_LOCALMSPID="FCIMSP"
export CORE_PEER_TLS_ROOTCERT_FILE=${PWD}/organizations/peerOrganizations/fci.usfci.network/peers/peer0.fci.usfci.network/tls/ca.crt
export CORE_PEER_MSPCONFIGPATH=${PWD}/organizations/peerOrganizations/fci.usfci.network/users/Admin@fci.usfci.network/msp
export CORE_PEER_ADDRESS=localhost:8051
peer channel list

echo ""
echo "📊 Goldman:"
export CORE_PEER_LOCALMSPID="GoldmanMSP"
export CORE_PEER_TLS_ROOTCERT_FILE=${PWD}/organizations/peerOrganizations/goldman.usfci.network/peers/peer0.goldman.usfci.network/tls/ca.crt
export CORE_PEER_MSPCONFIGPATH=${PWD}/organizations/peerOrganizations/goldman.usfci.network/users/Admin@goldman.usfci.network/msp
export CORE_PEER_ADDRESS=localhost:9051
peer channel list

echo ""
echo "✅ === CANAL CREADO Y CONFIGURADO EXITOSAMENTE ==="
echo ""
echo "⚡ Siguiente paso: Actualizar anchor peers"
echo "   ./scripts/update-anchors.sh"