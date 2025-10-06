#!/bin/bash

set -e

# Cargar variables de entorno
if [ -f config/.env ]; then
    source config/.env
else
    echo "❌ Error: Archivo config/.env no encontrado"
    exit 1
fi

# Configurar PATH y FABRIC_CFG_PATH
export PATH=$PWD/bin:$PATH
export FABRIC_CFG_PATH=$PWD/config

# Verificar que el comando peer esté disponible
if ! command -v peer &> /dev/null; then
    echo "❌ Error: El comando 'peer' no está disponible. Por favor, descarga los binarios de Hyperledger Fabric 2.4."
    echo "Ejecuta: curl -sSL https://raw.githubusercontent.com/hyperledger/fabric/main/scripts/bootstrap.sh | bash -s -- 2.4.9 1.5.2"
    exit 1
fi

# Configuraciones
CHANNEL_NAME="usfcichannel"
CHAINCODE_NAME="usfci-stablecoin"
CHAINCODE_VERSION="1.0"
CHAINCODE_PATH="../chaincode/usfci-stablecoin"
CHAINCODE_SEQUENCE=1
CHAINCODE_INIT_FCN="initLedger"
CHAINCODE_END_POLICY="AND('SunwestMSP.member','FCIMSP.member','GoldmanMSP.member')"
CHAINCODE_COLL_CONFIG=""
ORDERER_ADDRESS="orderer.usfci.network:7050"
ORDERER_TLS_CA="$PWD/organizations/ordererOrganizations/usfci.network/orderers/orderer.usfci.network/msp/tlscacerts/tlsca.usfci.network-cert.pem"

echo "🚀 === DESPLEGANDO CHAINCODE USFCI STABLECOIN ==="

# Función para configurar variables de entorno
setGlobals() {
    local ORG=$1
    export CORE_PEER_TLS_ENABLED=true

    if [ "$ORG" == "sunwest" ]; then
        export CORE_PEER_LOCALMSPID="SunwestMSP"
        export CORE_PEER_TLS_ROOTCERT_FILE=$PWD/organizations/peerOrganizations/sunwest.usfci.network/peers/peer0.sunwest.usfci.network/tls/ca.crt
        export CORE_PEER_MSPCONFIGPATH=$PWD/organizations/peerOrganizations/sunwest.usfci.network/users/Admin@sunwest.usfci.network/msp
        export CORE_PEER_ADDRESS=peer0.sunwest.usfci.network:7051
    elif [ "$ORG" == "fci" ]; then
        export CORE_PEER_LOCALMSPID="FCIMSP"
        export CORE_PEER_TLS_ROOTCERT_FILE=$PWD/organizations/peerOrganizations/fci.usfci.network/peers/peer0.fci.usfci.network/tls/ca.crt
        export CORE_PEER_MSPCONFIGPATH=$PWD/organizations/peerOrganizations/fci.usfci.network/users/Admin@fci.usfci.network/msp
        export CORE_PEER_ADDRESS=peer0.fci.usfci.network:8051
    elif [ "$ORG" == "goldman" ]; then
        export CORE_PEER_LOCALMSPID="GoldmanMSP"
        export CORE_PEER_TLS_ROOTCERT_FILE=$PWD/organizations/peerOrganizations/goldman.usfci.network/peers/peer0.goldman.usfci.network/tls/ca.crt
        export CORE_PEER_MSPCONFIGPATH=$PWD/organizations/peerOrganizations/goldman.usfci.network/users/Admin@goldman.usfci.network/msp
        export CORE_PEER_ADDRESS=peer0.goldman.usfci.network:9051
    else
        echo "❌ Error: Organización desconocida: $ORG"
        exit 1
    fi
}

# Verificar que el canal exista
echo "🔍 Verificando existencia del canal $CHANNEL_NAME..."
setGlobals sunwest
if ! peer channel getinfo -c $CHANNEL_NAME &> /dev/null; then
    echo "❌ Error: El canal $CHANNEL_NAME no existe. Crea el canal primero."
    exit 1
fi

# Verificar que el chaincode esté en el directorio correcto
if [ ! -d "$CHAINCODE_PATH" ]; then
    echo "❌ Error: El directorio del chaincode $CHAINCODE_PATH no existe."
    exit 1
fi

# 1. Empaquetar chaincode
echo "📦 Empaquetando chaincode..."
peer lifecycle chaincode package ${CHAINCODE_NAME}.tar.gz \
    --path ${CHAINCODE_PATH} \
    --lang node \
    --label ${CHAINCODE_NAME}_${CHAINCODE_VERSION}

# 2. Instalar en todos los peers
echo "📥 Instalando en Sunwest..."
setGlobals sunwest
peer lifecycle chaincode install ${CHAINCODE_NAME}.tar.gz

echo "📥 Instalando en FCI..."
setGlobals fci
peer lifecycle chaincode install ${CHAINCODE_NAME}.tar.gz

echo "📥 Instalando en Goldman..."
setGlobals goldman
peer lifecycle chaincode install ${CHAINCODE_NAME}.tar.gz

# 3. Obtener package ID
echo "🔍 Obteniendo Package ID..."
setGlobals sunwest
PACKAGE_ID=$(peer lifecycle chaincode queryinstalled --output json | jq -r ".installed_chaincodes[] | select(.label==\"${CHAINCODE_NAME}_${CHAINCODE_VERSION}\") | .package_id")
if [ -z "$PACKAGE_ID" ]; then
    echo "❌ Error: No se pudo obtener el Package ID. Verifica la instalación del chaincode."
    exit 1
fi
echo "Package ID: ${PACKAGE_ID}"

echo "🎉 === CHAINCODE INSTALADO EXITOSAMENTE ==="

# 4. Aprobar chaincode para cada organización
echo "✅ Aprobando chaincode para Sunwest..."
setGlobals sunwest
peer lifecycle chaincode approveformyorg \
    -o $ORDERER_ADDRESS \
    --ordererTLSHostnameOverride orderer.usfci.network \
    --tls \
    --cafile $ORDERER_TLS_CA \
    --channelID $CHANNEL_NAME \
    --name $CHAINCODE_NAME \
    --version $CHAINCODE_VERSION \
    --package-id $PACKAGE_ID \
    --sequence $CHAINCODE_SEQUENCE \
    --init-required \
    --signature-policy "$CHAINCODE_END_POLICY"

echo "✅ Aprobando chaincode para FCI..."
setGlobals fci
peer lifecycle chaincode approveformyorg \
    -o $ORDERER_ADDRESS \
    --ordererTLSHostnameOverride orderer.usfci.network \
    --tls \
    --cafile $ORDERER_TLS_CA \
    --channelID $CHANNEL_NAME \
    --name $CHAINCODE_NAME \
    --version $CHAINCODE_VERSION \
    --package-id $PACKAGE_ID \
    --sequence $CHAINCODE_SEQUENCE \
    --init-required \
    --signature-policy "$CHAINCODE_END_POLICY"

echo "✅ Aprobando chaincode para Goldman..."
setGlobals goldman
peer lifecycle chaincode approveformyorg \
    -o $ORDERER_ADDRESS \
    --ordererTLSHostnameOverride orderer.usfci.network \
    --tls \
    --cafile $ORDERER_TLS_CA \
    --channelID $CHANNEL_NAME \
    --name $CHAINCODE_NAME \
    --version $CHAINCODE_VERSION \
    --package-id $PACKAGE_ID \
    --sequence $CHAINCODE_SEQUENCE \
    --init-required \
    --signature-policy "$CHAINCODE_END_POLICY"

# 5. Verificar readiness para commit
echo "🔍 Verificando readiness para commit..."
setGlobals sunwest
peer lifecycle chaincode checkcommitreadiness \
    --channelID $CHANNEL_NAME \
    --name $CHAINCODE_NAME \
    --version $CHAINCODE_VERSION \
    --sequence $CHAINCODE_SEQUENCE \
    --tls \
    --cafile $ORDERER_TLS_CA \
    --output json \
    --init-required \
    --signature-policy "$CHAINCODE_END_POLICY"

# 6. Commit chaincode
echo "🚀 Haciendo commit del chaincode..."
setGlobals sunwest
peer lifecycle chaincode commit \
    -o $ORDERER_ADDRESS \
    --ordererTLSHostnameOverride orderer.usfci.network \
    --tls \
    --cafile $ORDERER_TLS_CA \
    --channelID $CHANNEL_NAME \
    --name $CHAINCODE_NAME \
    --version $CHAINCODE_VERSION \
    --sequence $CHAINCODE_SEQUENCE \
    --init-required \
    --signature-policy "$CHAINCODE_END_POLICY" \
    --peerAddresses peer0.sunwest.usfci.network:7051 \
    --tlsRootCertFiles $PWD/organizations/peerOrganizations/sunwest.usfci.network/peers/peer0.sunwest.usfci.network/tls/ca.crt \
    --peerAddresses peer0.fci.usfci.network:8051 \
    --tlsRootCertFiles $PWD/organizations/peerOrganizations/fci.usfci.network/peers/peer0.fci.usfci.network/tls/ca.crt \
    --peerAddresses peer0.goldman.usfci.network:9051 \
    --tlsRootCertFiles $PWD/organizations/peerOrganizations/goldman.usfci.network/peers/peer0.goldman.usfci.network/tls/ca.crt

# 7. Inicializar el ledger
echo "🎯 Inicializando ledger..."
setGlobals sunwest
peer chaincode invoke \
    -o $ORDERER_ADDRESS \
    --ordererTLSHostnameOverride orderer.usfci.network \
    --tls \
    --cafile $ORDERER_TLS_CA \
    -C $CHANNEL_NAME \
    -n $CHAINCODE_NAME \
    --peerAddresses peer0.sunwest.usfci.network:7051 \
    --tlsRootCertFiles $PWD/organizations/peerOrganizations/sunwest.usfci.network/peers/peer0.sunwest.usfci.network/tls/ca.crt \
    --peerAddresses peer0.fci.usfci.network:8051 \
    --tlsRootCertFiles $PWD/organizations/peerOrganizations/fci.usfci.network/peers/peer0.fci.usfci.network/tls/ca.crt \
    --peerAddresses peer0.goldman.usfci.network:9051 \
    --tlsRootCertFiles $PWD/organizations/peerOrganizations/goldman.usfci.network/peers/peer0.goldman.usfci.network/tls/ca.crt \
    -c '{"function":"initLedger","Args":[]}' \
    --isInit

echo "🎉 === CHAINCODE COMPLETAMENTE DESPLEGADO ==="
echo "📋 Chaincode Name: $CHAINCODE_NAME"
echo "📋 Version: $CHAINCODE_VERSION"
echo "📋 Package ID: $PACKAGE_ID"