#!/bin/bash


set -e
export PATH=$PWD/bin:$PATH
chmod +x scripts/create-user-with-wallet.sh

# Verificar argumentos
if [ "$#" -lt 2 ]; then
    echo "❌ Uso: $0 <org> <username> [password] [accountType]"
    echo ""
    echo "Organizaciones disponibles:"
    echo "  - sunwest"
    echo "  - fci"
    echo "  - goldman"
    echo ""
    echo "Account Types: corporate, personal, institutional"
    echo ""
    echo "Ejemplo: $0 sunwest alice mypassword123 corporate"
    exit 1
fi

ORG=$1
USERNAME=$2
PASSWORD=${3:-"defaultpw"}
ACCOUNT_TYPE=${4:-"corporate"}

# Configuración por organización
case $ORG in
    sunwest)
        CA_NAME="ca-sunwest"
        CA_PORT="8054"
        ORG_DOMAIN="sunwest.usfci.network"
        MSP_ID="SunwestMSP"
        PEER_PORT="7051"
        ;;
    fci)
        CA_NAME="ca-fci"
        CA_PORT="9054"
        ORG_DOMAIN="fci.usfci.network"
        MSP_ID="FCIMSP"
        PEER_PORT="8051"
        ;;
    goldman)
        CA_NAME="ca-goldman"
        CA_PORT="10054"
        ORG_DOMAIN="goldman.usfci.network"
        MSP_ID="GoldmanMSP"
        PEER_PORT="9051"
        ;;
    *)
        echo "❌ Organización no válida: $ORG"
        echo "Opciones: sunwest, fci, goldman"
        exit 1
        ;;
esac

ORG_PATH="${PWD}/organizations/peerOrganizations/${ORG_DOMAIN}"
CA_PATH="${PWD}/organizations/fabric-ca/${ORG}"
USER_PATH="${ORG_PATH}/users/${USERNAME}@${ORG_DOMAIN}"
ORDERER_TLS_CA="${PWD}/organizations/ordererOrganizations/usfci.network/orderers/orderer.usfci.network/msp/tlscacerts/tlsca.usfci.network-cert.pem"

CHANNEL_NAME="usfcichannel"
CHAINCODE_NAME="usfci-stablecoin"

echo "════════════════════════════════════════════════════════════════"
echo "🚀 CREANDO USUARIO CON WALLET EN BLOCKCHAIN"
echo "════════════════════════════════════════════════════════════════"
echo ""
echo "📋 Configuración:"
echo "   Organización: $ORG ($MSP_ID)"
echo "   Usuario: ${USERNAME}@${ORG_DOMAIN}"
echo "   Tipo de cuenta: $ACCOUNT_TYPE"
echo "   CA: $CA_NAME (localhost:$CA_PORT)"
echo "   Peer: peer0.${ORG_DOMAIN}:${PEER_PORT}"
echo ""

# ============================================================================
# PASO 1: CREAR USUARIO EN FABRIC
# ============================================================================

echo "════════════════════════════════════════════════════════════════"
echo "📝 PASO 1/3: Creando identidad en Fabric CA"
echo "════════════════════════════════════════════════════════════════"

# Verificar si el usuario ya existe
if [ -d "$USER_PATH" ]; then
    echo "⚠️  El usuario ${USERNAME}@${ORG_DOMAIN} ya existe en Fabric"
    echo "📂 Ruta: $USER_PATH"
    echo ""
    echo "❓ ¿Desea solo registrar la wallet en el chaincode? (s/n)"
    read -r SKIP_FABRIC
    if [ "$SKIP_FABRIC" != "s" ] && [ "$SKIP_FABRIC" != "S" ]; then
        exit 1
    fi
else
    # Verificar que la CA esté disponible
    if [ ! -f "${CA_PATH}/tls-cert.pem" ]; then
        echo "❌ Error: No se encuentra el certificado TLS de la CA"
        echo "   Ruta esperada: ${CA_PATH}/tls-cert.pem"
        echo "   ¿Está la red iniciada? Ejecuta: ./scripts/network-up.sh"
        exit 1
    fi

    if [ ! -d "${CA_PATH}/msp" ]; then
        echo "❌ Error: No se encuentra el MSP del admin de la CA"
        echo "   Ruta esperada: ${CA_PATH}/msp"
        exit 1
    fi

    # Registrar en CA
    echo "   → Registrando en CA..."
    export FABRIC_CA_CLIENT_HOME=${CA_PATH}
    
    fabric-ca-client register \
        --caname $CA_NAME \
        --id.name $USERNAME \
        --id.secret $PASSWORD \
        --id.type client \
        --id.affiliation org1.department1 \
        --tls.certfiles ${CA_PATH}/tls-cert.pem \
        -u https://localhost:$CA_PORT

    if [ $? -ne 0 ]; then
        echo "❌ Error registrando usuario en CA"
        exit 1
    fi

    # Enrollar usuario
    echo "   → Enrolando usuario..."
    export FABRIC_CA_CLIENT_HOME=${ORG_PATH}
    
    fabric-ca-client enroll \
        -u https://${USERNAME}:${PASSWORD}@localhost:${CA_PORT} \
        --caname ${CA_NAME} \
        -M "${USER_PATH}/msp" \
        --tls.certfiles ${CA_PATH}/tls-cert.pem

    if [ $? -ne 0 ]; then
        echo "❌ Error enrolando usuario"
        exit 1
    fi

    # Configurar MSP
    cp ${ORG_PATH}/msp/config.yaml "${USER_PATH}/msp/config.yaml"
    mkdir -p "${USER_PATH}/msp/cacerts"
    cp ${CA_PATH}/tls-cert.pem "${USER_PATH}/msp/cacerts/localhost-${CA_PORT}.pem"

    echo "✅ Identidad Fabric creada exitosamente"
fi

echo ""

# ============================================================================
# PASO 2: CONFIGURAR ENTORNO DEL PEER
# ============================================================================

echo "════════════════════════════════════════════════════════════════"
echo "🔧 PASO 2/3: Configurando entorno del peer"
echo "════════════════════════════════════════════════════════════════"

export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_LOCALMSPID="${MSP_ID}"
export CORE_PEER_TLS_ROOTCERT_FILE="${ORG_PATH}/peers/peer0.${ORG_DOMAIN}/tls/ca.crt"
export CORE_PEER_MSPCONFIGPATH="${USER_PATH}/msp"
export CORE_PEER_ADDRESS="localhost:${PEER_PORT}"
export FABRIC_CFG_PATH="${PWD}/config"

echo "   ✓ CORE_PEER_LOCALMSPID: $CORE_PEER_LOCALMSPID"
echo "   ✓ CORE_PEER_ADDRESS: $CORE_PEER_ADDRESS"
echo "   ✓ CORE_PEER_MSPCONFIGPATH: $CORE_PEER_MSPCONFIGPATH"

# Verificar conectividad con el peer
echo ""
echo "   → Verificando canal..."
if ! peer channel getinfo -c $CHANNEL_NAME &> /dev/null; then
    echo "❌ Error: No se puede conectar al canal $CHANNEL_NAME"
    echo "   ¿Está la red activa?"
    exit 1
fi

echo "✅ Conexión con peer establecida"
echo ""

# ============================================================================
# PASO 3: REGISTRAR WALLET EN CHAINCODE
# ============================================================================

echo "════════════════════════════════════════════════════════════════"
echo "🔑 PASO 3/3: Registrando wallet en el chaincode"
echo "════════════════════════════════════════════════════════════════"

echo "   → Invocando registerWallet()..."
echo ""

REGISTER_OUTPUT=$(peer chaincode invoke \
    -o localhost:7050 \
    --ordererTLSHostnameOverride orderer.usfci.network \
    --tls \
    --cafile $ORDERER_TLS_CA \
    -C $CHANNEL_NAME \
    -n $CHAINCODE_NAME \
    --peerAddresses localhost:7051 \
    --tlsRootCertFiles ${PWD}/organizations/peerOrganizations/sunwest.usfci.network/peers/peer0.sunwest.usfci.network/tls/ca.crt \
    --peerAddresses localhost:8051 \
    --tlsRootCertFiles ${PWD}/organizations/peerOrganizations/fci.usfci.network/peers/peer0.fci.usfci.network/tls/ca.crt \
    --peerAddresses localhost:9051 \
    --tlsRootCertFiles ${PWD}/organizations/peerOrganizations/goldman.usfci.network/peers/peer0.goldman.usfci.network/tls/ca.crt \
    -c "{\"function\":\"registerWallet\",\"Args\":[\"${ACCOUNT_TYPE}\"]}" 2>&1)

if [ $? -ne 0 ]; then
    echo "❌ Error registrando wallet en chaincode:"
    echo "$REGISTER_OUTPUT"
    exit 1
fi

echo "$REGISTER_OUTPUT"
echo ""

# Esperar a que la transacción se confirme
echo "   → Esperando confirmación..."
sleep 3

# Obtener wallet address
echo "   → Obteniendo wallet address..."
WALLET_ADDRESS=$(peer chaincode query \
    -C $CHANNEL_NAME \
    -n $CHAINCODE_NAME \
    -c '{"function":"getMyWalletAddress","Args":[]}' 2>/dev/null | tr -d '"')

if [ -z "$WALLET_ADDRESS" ]; then
    echo "⚠️  No se pudo obtener la wallet address automáticamente"
    echo "   Usa: peer chaincode query -C $CHANNEL_NAME -n $CHAINCODE_NAME -c '{\"function\":\"getMyWalletAddress\",\"Args\":[]}'"
else
    echo "✅ Wallet registrada: $WALLET_ADDRESS"
fi

echo ""

# ============================================================================
# RESUMEN FINAL
# ============================================================================

echo "════════════════════════════════════════════════════════════════"
echo "🎉 USUARIO CREADO EXITOSAMENTE CON WALLET"
echo "════════════════════════════════════════════════════════════════"
echo ""
echo "👤 Información del Usuario:"
echo "   Nombre: ${USERNAME}"
echo "   Email: ${USERNAME}@${ORG_DOMAIN}"
echo "   Organización: $ORG ($MSP_ID)"
echo "   Tipo de cuenta: $ACCOUNT_TYPE"
if [ ! -z "$WALLET_ADDRESS" ]; then
echo "   Wallet Address: $WALLET_ADDRESS"
fi
echo ""
echo "📂 Rutas:"
echo "   MSP: ${USER_PATH}/msp"
echo "   Certificados: ${USER_PATH}/msp/signcerts/"
echo ""
echo "🔧 Variables de Entorno:"
echo "────────────────────────────────────────────────────────────────"
cat << EOF
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_LOCALMSPID="${MSP_ID}"
export CORE_PEER_TLS_ROOTCERT_FILE="${ORG_PATH}/peers/peer0.${ORG_DOMAIN}/tls/ca.crt"
export CORE_PEER_MSPCONFIGPATH="${USER_PATH}/msp"
export CORE_PEER_ADDRESS="localhost:${PEER_PORT}"
export FABRIC_CFG_PATH="${PWD}/config"
EOF
echo "────────────────────────────────────────────────────────────────"
echo ""
echo "💡 Comandos útiles:"
echo ""
echo "   # Ver balance:"
echo "   peer chaincode query -C $CHANNEL_NAME -n $CHAINCODE_NAME \\"
echo "     -c '{\"function\":\"getBalance\",\"Args\":[]}'"
echo ""
echo "   # Ver detalles de cuenta:"
echo "   peer chaincode query -C $CHANNEL_NAME -n $CHAINCODE_NAME \\"
echo "     -c '{\"function\":\"getAccountDetails\",\"Args\":[]}'"
echo ""
echo "   # Ver transacciones:"
echo "   peer chaincode query -C $CHANNEL_NAME -n $CHAINCODE_NAME \\"
echo "     -c '{\"function\":\"getMyTransactions\",\"Args\":[]}'"
echo ""
echo "════════════════════════════════════════════════════════════════"