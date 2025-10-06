#!/bin/bash

# Script para listar todas las wallets de una organización
# Uso: ./scripts/list-wallets.sh <org>

set -e
export PATH=$PWD/bin:$PATH

if [ "$#" -lt 1 ]; then
    echo "Uso: $0 <org>"
    echo ""
    echo "Organizaciones disponibles:"
    echo "  - sunwest"
    echo "  - fci"
    echo "  - goldman"
    echo ""
    echo "Ejemplo: $0 fci"
    exit 1
fi

ORG=$1

# Configuración por organización
case $ORG in
    sunwest)
        ORG_DOMAIN="sunwest.usfci.network"
        MSP_ID="SunwestMSP"
        PEER_PORT="7051"
        ;;
    fci)
        ORG_DOMAIN="fci.usfci.network"
        MSP_ID="FCIMSP"
        PEER_PORT="8051"
        ;;
    goldman)
        ORG_DOMAIN="goldman.usfci.network"
        MSP_ID="GoldmanMSP"
        PEER_PORT="9051"
        ;;
    *)
        echo "Organización no válida: $ORG"
        exit 1
        ;;
esac

ORG_PATH="${PWD}/organizations/peerOrganizations/${ORG_DOMAIN}"
CHANNEL_NAME="usfcichannel"
CHAINCODE_NAME="usfci-stablecoin"

# Configurar entorno
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_LOCALMSPID="${MSP_ID}"
export CORE_PEER_TLS_ROOTCERT_FILE="${ORG_PATH}/peers/peer0.${ORG_DOMAIN}/tls/ca.crt"
export CORE_PEER_MSPCONFIGPATH="${ORG_PATH}/users/Admin@${ORG_DOMAIN}/msp"
export CORE_PEER_ADDRESS="localhost:${PEER_PORT}"
export FABRIC_CFG_PATH="${PWD}/config"

echo "════════════════════════════════════════════════════════════════"
echo "💼 WALLETS DE LA ORGANIZACIÓN: $ORG ($MSP_ID)"
echo "════════════════════════════════════════════════════════════════"
echo ""

# Obtener wallets del chaincode
WALLETS_JSON=$(peer chaincode query \
    -C $CHANNEL_NAME \
    -n $CHAINCODE_NAME \
    -c "{\"function\":\"getOrgWallets\",\"Args\":[\"${MSP_ID}\"]}" 2>/dev/null)

if [ -z "$WALLETS_JSON" ] || [ "$WALLETS_JSON" == "[]" ] || [ "$WALLETS_JSON" == "\"[]\"" ]; then
    echo "⚠️  No hay wallets registradas para $MSP_ID"
    echo ""
    exit 0
fi

# El chaincode retorna un string JSON, necesitamos parsearlo dos veces
WALLETS_ARRAY=$(echo "$WALLETS_JSON" | jq -r 'if type == "string" then . else tojson end' | jq .)

# Parsear y mostrar de forma amigable
echo "$WALLETS_ARRAY" | jq -r '.[] | 
"────────────────────────────────────────────────────────────────
👤 Usuario: \(if .userId then (.userId | tostring | split("CN=")[1] // .userId | split(":")[0] // .userId) else "N/A" end)
🔑 Wallet: \(.walletAddress)
💰 Balance: \(.balance) USFCI
✅ KYC: \(.kycStatus)
📅 Creado: \(.createdAt)
"'

echo "════════════════════════════════════════════════════════════════"

# Contar wallets
WALLET_COUNT=$(echo "$WALLETS_JSON" | jq '. | length')
echo "📊 Total: $WALLET_COUNT wallet(s) en $MSP_ID"
echo ""