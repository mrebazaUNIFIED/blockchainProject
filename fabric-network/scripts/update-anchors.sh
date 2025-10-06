#!/bin/bash

set -e
source config/.env
export PATH=$PWD/bin:$PATH
export FABRIC_CFG_PATH=$PWD/config

echo "⚓ === ACTUALIZANDO ANCHOR PEERS ==="

ORDERER_CA=${PWD}/organizations/ordererOrganizations/usfci.network/orderers/orderer.usfci.network/msp/tlscacerts/tlsca.usfci.network-cert.pem

# ============================================
# SUNWEST ANCHOR PEER
# ============================================
echo ""
echo "📋 Actualizando anchor peer de Sunwest..."

export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_LOCALMSPID="SunwestMSP"
export CORE_PEER_TLS_ROOTCERT_FILE=${PWD}/organizations/peerOrganizations/sunwest.usfci.network/peers/peer0.sunwest.usfci.network/tls/ca.crt
export CORE_PEER_MSPCONFIGPATH=${PWD}/organizations/peerOrganizations/sunwest.usfci.network/users/Admin@sunwest.usfci.network/msp
export CORE_PEER_ADDRESS=localhost:7051

peer channel update \
    -o localhost:7050 \
    -c $CHANNEL_NAME \
    -f ./channel-artifacts/SunwestMSPanchors.tx \
    --tls \
    --cafile $ORDERER_CA

echo "✅ Anchor peer de Sunwest actualizado"

# ============================================
# FCI ANCHOR PEER
# ============================================
echo ""
echo "📋 Actualizando anchor peer de FCI..."

export CORE_PEER_LOCALMSPID="FCIMSP"
export CORE_PEER_TLS_ROOTCERT_FILE=${PWD}/organizations/peerOrganizations/fci.usfci.network/peers/peer0.fci.usfci.network/tls/ca.crt
export CORE_PEER_MSPCONFIGPATH=${PWD}/organizations/peerOrganizations/fci.usfci.network/users/Admin@fci.usfci.network/msp
export CORE_PEER_ADDRESS=localhost:8051

peer channel update \
    -o localhost:7050 \
    -c $CHANNEL_NAME \
    -f ./channel-artifacts/FCIMSPanchors.tx \
    --tls \
    --cafile $ORDERER_CA

echo "✅ Anchor peer de FCI actualizado"

# ============================================
# GOLDMAN ANCHOR PEER
# ============================================
echo ""
echo "📋 Actualizando anchor peer de Goldman..."

export CORE_PEER_LOCALMSPID="GoldmanMSP"
export CORE_PEER_TLS_ROOTCERT_FILE=${PWD}/organizations/peerOrganizations/goldman.usfci.network/peers/peer0.goldman.usfci.network/tls/ca.crt
export CORE_PEER_MSPCONFIGPATH=${PWD}/organizations/peerOrganizations/goldman.usfci.network/users/Admin@goldman.usfci.network/msp
export CORE_PEER_ADDRESS=localhost:9051

peer channel update \
    -o localhost:7050 \
    -c $CHANNEL_NAME \
    -f ./channel-artifacts/GoldmanMSPanchors.tx \
    --tls \
    --cafile $ORDERER_CA

echo "✅ Anchor peer de Goldman actualizado"

echo ""
echo "✅ === TODOS LOS ANCHOR PEERS ACTUALIZADOS ==="
echo ""
echo "⚡ Siguiente paso: Desplegar chaincode"
echo "   ./scripts/deploy-chaincode.sh"