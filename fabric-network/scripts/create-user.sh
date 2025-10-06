#!/bin/bash

# Script para crear usuarios dinámicamente en cualquier organización
# Uso: ./scripts/create-user.sh <org> <username> [password]

set -e
export PATH=$PWD/bin:$PATH

# Verificar argumentos
if [ "$#" -lt 2 ]; then
    echo "❌ Uso: $0 <org> <username> [password]"
    echo ""
    echo "Organizaciones disponibles:"
    echo "  - sunwest"
    echo "  - fci"
    echo "  - goldman"
    echo ""
    echo "Ejemplo: $0 sunwest john.doe mypassword123"
    exit 1
fi

ORG=$1
USERNAME=$2
PASSWORD=${3:-"defaultpw"}  # Password por defecto si no se proporciona

# Configuración por organización
case $ORG in
    sunwest)
        CA_NAME="ca-sunwest"
        CA_PORT="8054"
        ORG_DOMAIN="sunwest.usfci.network"
        MSP_ID="SunwestMSP"
        ;;
    fci)
        CA_NAME="ca-fci"
        CA_PORT="9054"
        ORG_DOMAIN="fci.usfci.network"
        MSP_ID="FCIMSP"
        ;;
    goldman)
        CA_NAME="ca-goldman"
        CA_PORT="10054"
        ORG_DOMAIN="goldman.usfci.network"
        MSP_ID="GoldmanMSP"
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

# Verificar si el usuario ya existe
if [ -d "$USER_PATH" ]; then
    echo "⚠️  El usuario ${USERNAME}@${ORG_DOMAIN} ya existe"
    echo "📂 Ruta: $USER_PATH"
    exit 1
fi

# Verificar que la CA esté disponible
if [ ! -f "${CA_PATH}/tls-cert.pem" ]; then
    echo "❌ Error: No se encuentra el certificado TLS de la CA"
    echo "   Ruta esperada: ${CA_PATH}/tls-cert.pem"
    echo "   ¿Está la red iniciada? Ejecuta: ./scripts/network-up.sh"
    exit 1
fi

# CORRECCIÓN: Verificar que existe el MSP del admin de la CA
if [ ! -d "${CA_PATH}/msp" ]; then
    echo "❌ Error: No se encuentra el MSP del admin de la CA"
    echo "   Ruta esperada: ${CA_PATH}/msp"
    echo "   La red no fue inicializada correctamente. Ejecuta: ./scripts/network-up.sh"
    exit 1
fi

echo "👤 === CREANDO USUARIO DINÁMICO ==="
echo "   Organización: $ORG ($MSP_ID)"
echo "   Usuario: ${USERNAME}@${ORG_DOMAIN}"
echo "   CA: $CA_NAME (localhost:$CA_PORT)"
echo ""

# CORRECCIÓN: Usar el directorio de la CA como FABRIC_CA_CLIENT_HOME
# Esto permite usar las credenciales del admin de la CA que ya fueron enroladas
export FABRIC_CA_CLIENT_HOME=${CA_PATH}

# Registrar usuario
echo "📝 Registrando usuario en la CA..."
fabric-ca-client register \
    --caname $CA_NAME \
    --id.name $USERNAME \
    --id.secret $PASSWORD \
    --id.type client \
    --id.affiliation org1.department1 \
    --tls.certfiles ${CA_PATH}/tls-cert.pem \
    -u https://localhost:$CA_PORT

if [ $? -ne 0 ]; then
    echo "❌ Error registrando usuario"
    exit 1
fi

# CORRECCIÓN: Cambiar temporalmente el HOME para enrollar en la ubicación correcta
export FABRIC_CA_CLIENT_HOME=${ORG_PATH}

# Enrollar usuario
echo "✍️  Enrolando usuario..."
fabric-ca-client enroll \
    -u https://${USERNAME}:${PASSWORD}@localhost:${CA_PORT} \
    --caname ${CA_NAME} \
    -M "${USER_PATH}/msp" \
    --tls.certfiles ${CA_PATH}/tls-cert.pem

if [ $? -ne 0 ]; then
    echo "❌ Error enrolando usuario"
    exit 1
fi

# Copiar config.yaml y certificados necesarios
cp ${ORG_PATH}/msp/config.yaml "${USER_PATH}/msp/config.yaml"

# Copiar el certificado CA al directorio del usuario (necesario para el MSP)
mkdir -p "${USER_PATH}/msp/cacerts"
cp ${CA_PATH}/tls-cert.pem "${USER_PATH}/msp/cacerts/localhost-${CA_PORT}.pem"

echo ""
echo "✅ === USUARIO CREADO EXITOSAMENTE ==="
echo ""
echo "📂 Información del usuario:"
echo "   Nombre: ${USERNAME}"
echo "   Email: ${USERNAME}@${ORG_DOMAIN}"
echo "   Organización: $ORG ($MSP_ID)"
echo "   Ruta MSP: $USER_PATH/msp"
echo ""
echo "🔑 Certificados generados:"
ls -la "${USER_PATH}/msp/signcerts/" 2>/dev/null || echo "   (certificados en proceso)"
echo ""
echo "💡 Para usar este usuario en aplicaciones:"
echo "   export CORE_PEER_MSPCONFIGPATH=${USER_PATH}/msp"
echo "   export CORE_PEER_LOCALMSPID=${MSP_ID}"
echo "   export CORE_PEER_TLS_ROOTCERT_FILE=${ORG_PATH}/peers/peer0.${ORG_DOMAIN}/tls/ca.crt"
echo "   export CORE_PEER_ADDRESS=localhost:<PEER_PORT>"
echo ""
echo "📋 Listar todos los usuarios de $ORG:"
echo "   ls -1 ${ORG_PATH}/users/"