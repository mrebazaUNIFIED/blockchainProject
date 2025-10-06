#!/bin/bash

set -e
source config/.env
export PATH=$PWD/bin:$PATH
export FABRIC_CFG_PATH=$PWD/config 
echo "📋 Generando artefactos del canal..."

# Crear directorio
mkdir -p channel-artifacts

# Generar bloque génesis
echo "Generando bloque génesis..."
configtxgen -profile USFCIGenesis -channelID system-channel -outputBlock ./channel-artifacts/genesis.block

# Generar transacción del canal
echo "Generando transacción del canal..."
configtxgen -profile USFCIChannel -outputCreateChannelTx ./channel-artifacts/${CHANNEL_NAME}.tx -channelID $CHANNEL_NAME

# Generar anchor peers
echo "Generando anchor peers..."
configtxgen -profile USFCIChannel -outputAnchorPeersUpdate ./channel-artifacts/SunwestMSPanchors.tx -channelID $CHANNEL_NAME -asOrg SunwestMSP
configtxgen -profile USFCIChannel -outputAnchorPeersUpdate ./channel-artifacts/FCIMSPanchors.tx -channelID $CHANNEL_NAME -asOrg FCIMSP
configtxgen -profile USFCIChannel -outputAnchorPeersUpdate ./channel-artifacts/GoldmanMSPanchors.tx -channelID $CHANNEL_NAME -asOrg GoldmanMSP

echo "✅ Artefactos generados exitosamente"
