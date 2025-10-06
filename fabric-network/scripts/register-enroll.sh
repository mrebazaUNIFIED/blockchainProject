#!/bin/bash

set -e
source config/.env
export PATH=$PWD/bin:$PATH

echo "📝 === REGISTRANDO Y ENROLANDO IDENTIDADES ==="

# Función para crear estructura de MSP
createOrgStructure() {
    local ORG_PATH=$1
    mkdir -p "${ORG_PATH}/msp"
    mkdir -p "${ORG_PATH}/peers"
    mkdir -p "${ORG_PATH}/users"
    mkdir -p "${ORG_PATH}/ca"
}

# Función para enrollar admin de CA y obtener TLS cert
enrollCAAdmin() {
    local ORG_NAME=$1
    local CA_PORT=$2
    local CA_PATH="${PWD}/organizations/fabric-ca/${ORG_NAME}"
    
    echo "📋 Enrolando admin de CA para ${ORG_NAME}..."
    
    fabric-ca-client enroll -u https://admin:adminpw@localhost:${CA_PORT} \
        --caname ca-${ORG_NAME} \
        --tls.certfiles "${CA_PATH}/tls-cert.pem" \
        -M "${CA_PATH}/msp"
    
    # Copiar config.yaml
    echo 'NodeOUs:
  Enable: true
  ClientOUIdentifier:
    Certificate: cacerts/localhost-'${CA_PORT}'.pem
    OrganizationalUnitIdentifier: client
  PeerOUIdentifier:
    Certificate: cacerts/localhost-'${CA_PORT}'.pem
    OrganizationalUnitIdentifier: peer
  AdminOUIdentifier:
    Certificate: cacerts/localhost-'${CA_PORT}'.pem
    OrganizationalUnitIdentifier: admin
  OrdererOUIdentifier:
    Certificate: cacerts/localhost-'${CA_PORT}'.pem
    OrganizationalUnitIdentifier: orderer' > "${CA_PATH}/msp/config.yaml"
}

# Copiar certificados TLS de las CAs
echo "📥 Copiando certificados TLS de las CAs..."
docker cp ca-ordererOrg:/etc/hyperledger/fabric-ca-server/ca-cert.pem organizations/fabric-ca/ordererOrg/tls-cert.pem
docker cp ca-sunwest:/etc/hyperledger/fabric-ca-server/ca-cert.pem organizations/fabric-ca/sunwest/tls-cert.pem
docker cp ca-fci:/etc/hyperledger/fabric-ca-server/ca-cert.pem organizations/fabric-ca/fci/tls-cert.pem
docker cp ca-goldman:/etc/hyperledger/fabric-ca-server/ca-cert.pem organizations/fabric-ca/goldman/tls-cert.pem

# Cambiar permisos de los directorios de fabric-ca
echo "🔓 Ajustando permisos..."
sudo chown -R $USER:$USER organizations/fabric-ca/
sudo chmod -R 755 organizations/fabric-ca/

# ============================================
# ORDERER ORGANIZATION
# ============================================
echo ""
echo "🏛️  === CONFIGURANDO ORDERER ORGANIZATION ==="

export FABRIC_CA_CLIENT_HOME=${PWD}/organizations/ordererOrganizations/usfci.network
createOrgStructure "${FABRIC_CA_CLIENT_HOME}"

enrollCAAdmin "ordererOrg" "7054"

# Registrar orderer
echo "📝 Registrando orderer..."
fabric-ca-client register --caname ca-ordererOrg --id.name orderer --id.secret ordererpw \
    --id.type orderer --tls.certfiles ${PWD}/organizations/fabric-ca/ordererOrg/tls-cert.pem

# Registrar admin
echo "📝 Registrando admin del orderer..."
fabric-ca-client register --caname ca-ordererOrg --id.name ordererAdmin --id.secret ordererAdminpw \
    --id.type admin --tls.certfiles ${PWD}/organizations/fabric-ca/ordererOrg/tls-cert.pem

# Enrollar orderer
echo "✍️  Enrolando orderer..."
fabric-ca-client enroll -u https://orderer:ordererpw@localhost:7054 --caname ca-ordererOrg \
    -M "${FABRIC_CA_CLIENT_HOME}/orderers/orderer.usfci.network/msp" \
    --csr.hosts orderer.usfci.network --csr.hosts localhost \
    --tls.certfiles ${PWD}/organizations/fabric-ca/ordererOrg/tls-cert.pem

cp ${PWD}/organizations/fabric-ca/ordererOrg/msp/config.yaml "${FABRIC_CA_CLIENT_HOME}/orderers/orderer.usfci.network/msp/config.yaml"

# TLS del orderer
echo "🔒 Enrolando certificado TLS del orderer..."
fabric-ca-client enroll -u https://orderer:ordererpw@localhost:7054 --caname ca-ordererOrg \
    -M "${FABRIC_CA_CLIENT_HOME}/orderers/orderer.usfci.network/tls" \
    --enrollment.profile tls --csr.hosts orderer.usfci.network --csr.hosts localhost \
    --tls.certfiles ${PWD}/organizations/fabric-ca/ordererOrg/tls-cert.pem

# Copiar archivos TLS
cp "${FABRIC_CA_CLIENT_HOME}/orderers/orderer.usfci.network/tls/tlscacerts/"* \
   "${FABRIC_CA_CLIENT_HOME}/orderers/orderer.usfci.network/tls/ca.crt"
cp "${FABRIC_CA_CLIENT_HOME}/orderers/orderer.usfci.network/tls/signcerts/"* \
   "${FABRIC_CA_CLIENT_HOME}/orderers/orderer.usfci.network/tls/server.crt"
cp "${FABRIC_CA_CLIENT_HOME}/orderers/orderer.usfci.network/tls/keystore/"* \
   "${FABRIC_CA_CLIENT_HOME}/orderers/orderer.usfci.network/tls/server.key"

# Enrollar admin
echo "✍️  Enrolando admin del orderer..."
fabric-ca-client enroll -u https://ordererAdmin:ordererAdminpw@localhost:7054 --caname ca-ordererOrg \
    -M "${FABRIC_CA_CLIENT_HOME}/users/Admin@usfci.network/msp" \
    --tls.certfiles ${PWD}/organizations/fabric-ca/ordererOrg/tls-cert.pem

cp ${PWD}/organizations/fabric-ca/ordererOrg/msp/config.yaml "${FABRIC_CA_CLIENT_HOME}/users/Admin@usfci.network/msp/config.yaml"

# MSP de la organización
mkdir -p "${FABRIC_CA_CLIENT_HOME}/msp/tlscacerts"
mkdir -p "${FABRIC_CA_CLIENT_HOME}/msp/cacerts"
mkdir -p "${FABRIC_CA_CLIENT_HOME}/orderers/orderer.usfci.network/msp/tlscacerts"

# CORRECCIÓN: Crear el archivo que el orderer necesita
cp "${FABRIC_CA_CLIENT_HOME}/orderers/orderer.usfci.network/tls/ca.crt" \
   "${FABRIC_CA_CLIENT_HOME}/orderers/orderer.usfci.network/msp/tlscacerts/tlsca.usfci.network-cert.pem"

cp ${PWD}/organizations/fabric-ca/ordererOrg/tls-cert.pem "${FABRIC_CA_CLIENT_HOME}/msp/tlscacerts/tlsca.usfci.network-cert.pem"
cp ${PWD}/organizations/fabric-ca/ordererOrg/tls-cert.pem "${FABRIC_CA_CLIENT_HOME}/msp/cacerts/ca.usfci.network-cert.pem"
cp ${PWD}/organizations/fabric-ca/ordererOrg/tls-cert.pem "${FABRIC_CA_CLIENT_HOME}/msp/cacerts/localhost-7054.pem"
cp ${PWD}/organizations/fabric-ca/ordererOrg/msp/config.yaml "${FABRIC_CA_CLIENT_HOME}/msp/config.yaml"

# ============================================
# SUNWEST ORGANIZATION
# ============================================
echo ""
echo "🏢 === CONFIGURANDO SUNWEST ORGANIZATION ==="

export FABRIC_CA_CLIENT_HOME=${PWD}/organizations/peerOrganizations/sunwest.usfci.network
createOrgStructure "${FABRIC_CA_CLIENT_HOME}"

enrollCAAdmin "sunwest" "8054"

# Registrar peer
echo "📝 Registrando peer0..."
fabric-ca-client register --caname ca-sunwest --id.name peer0 --id.secret peer0pw \
    --id.type peer --tls.certfiles ${PWD}/organizations/fabric-ca/sunwest/tls-cert.pem

# Registrar admin
echo "📝 Registrando admin..."
fabric-ca-client register --caname ca-sunwest --id.name sunwestadmin --id.secret sunwestadminpw \
    --id.type admin --tls.certfiles ${PWD}/organizations/fabric-ca/sunwest/tls-cert.pem

# Enrollar peer
echo "✍️  Enrolando peer0..."
fabric-ca-client enroll -u https://peer0:peer0pw@localhost:8054 --caname ca-sunwest \
    -M "${FABRIC_CA_CLIENT_HOME}/peers/peer0.sunwest.usfci.network/msp" \
    --csr.hosts peer0.sunwest.usfci.network --csr.hosts localhost \
    --tls.certfiles ${PWD}/organizations/fabric-ca/sunwest/tls-cert.pem

cp ${PWD}/organizations/fabric-ca/sunwest/msp/config.yaml "${FABRIC_CA_CLIENT_HOME}/peers/peer0.sunwest.usfci.network/msp/config.yaml"

# TLS del peer
echo "🔒 Enrolando certificado TLS del peer0..."
fabric-ca-client enroll -u https://peer0:peer0pw@localhost:8054 --caname ca-sunwest \
    -M "${FABRIC_CA_CLIENT_HOME}/peers/peer0.sunwest.usfci.network/tls" \
    --enrollment.profile tls --csr.hosts peer0.sunwest.usfci.network --csr.hosts localhost \
    --tls.certfiles ${PWD}/organizations/fabric-ca/sunwest/tls-cert.pem

cp "${FABRIC_CA_CLIENT_HOME}/peers/peer0.sunwest.usfci.network/tls/tlscacerts/"* \
   "${FABRIC_CA_CLIENT_HOME}/peers/peer0.sunwest.usfci.network/tls/ca.crt"
cp "${FABRIC_CA_CLIENT_HOME}/peers/peer0.sunwest.usfci.network/tls/signcerts/"* \
   "${FABRIC_CA_CLIENT_HOME}/peers/peer0.sunwest.usfci.network/tls/server.crt"
cp "${FABRIC_CA_CLIENT_HOME}/peers/peer0.sunwest.usfci.network/tls/keystore/"* \
   "${FABRIC_CA_CLIENT_HOME}/peers/peer0.sunwest.usfci.network/tls/server.key"

# Enrollar admin
echo "✍️  Enrolando admin..."
fabric-ca-client enroll -u https://sunwestadmin:sunwestadminpw@localhost:8054 --caname ca-sunwest \
    -M "${FABRIC_CA_CLIENT_HOME}/users/Admin@sunwest.usfci.network/msp" \
    --tls.certfiles ${PWD}/organizations/fabric-ca/sunwest/tls-cert.pem

# CORRECCIÓN: Copiar también el cacert al directorio del admin
mkdir -p "${FABRIC_CA_CLIENT_HOME}/users/Admin@sunwest.usfci.network/msp/cacerts"
cp ${PWD}/organizations/fabric-ca/sunwest/tls-cert.pem \
   "${FABRIC_CA_CLIENT_HOME}/users/Admin@sunwest.usfci.network/msp/cacerts/localhost-8054.pem"

cp ${PWD}/organizations/fabric-ca/sunwest/msp/config.yaml "${FABRIC_CA_CLIENT_HOME}/users/Admin@sunwest.usfci.network/msp/config.yaml"

# MSP de la organización
mkdir -p "${FABRIC_CA_CLIENT_HOME}/msp/tlscacerts"
mkdir -p "${FABRIC_CA_CLIENT_HOME}/msp/cacerts"
cp ${PWD}/organizations/fabric-ca/sunwest/tls-cert.pem "${FABRIC_CA_CLIENT_HOME}/msp/tlscacerts/ca.crt"
cp ${PWD}/organizations/fabric-ca/sunwest/tls-cert.pem "${FABRIC_CA_CLIENT_HOME}/msp/cacerts/localhost-8054.pem"
mkdir -p "${FABRIC_CA_CLIENT_HOME}/tlsca"
cp ${PWD}/organizations/fabric-ca/sunwest/tls-cert.pem "${FABRIC_CA_CLIENT_HOME}/tlsca/tlsca.sunwest.usfci.network-cert.pem"
mkdir -p "${FABRIC_CA_CLIENT_HOME}/ca"
cp ${PWD}/organizations/fabric-ca/sunwest/tls-cert.pem "${FABRIC_CA_CLIENT_HOME}/ca/ca.sunwest.usfci.network-cert.pem"
cp ${PWD}/organizations/fabric-ca/sunwest/msp/config.yaml "${FABRIC_CA_CLIENT_HOME}/msp/config.yaml"

# ============================================
# FCI ORGANIZATION
# ============================================
echo ""
echo "🏢 === CONFIGURANDO FCI ORGANIZATION ==="

export FABRIC_CA_CLIENT_HOME=${PWD}/organizations/peerOrganizations/fci.usfci.network
createOrgStructure "${FABRIC_CA_CLIENT_HOME}"

enrollCAAdmin "fci" "9054"

# Registrar peer
fabric-ca-client register --caname ca-fci --id.name peer0 --id.secret peer0pw \
    --id.type peer --tls.certfiles ${PWD}/organizations/fabric-ca/fci/tls-cert.pem

# Registrar admin
fabric-ca-client register --caname ca-fci --id.name fciadmin --id.secret fciadminpw \
    --id.type admin --tls.certfiles ${PWD}/organizations/fabric-ca/fci/tls-cert.pem

# Enrollar peer
fabric-ca-client enroll -u https://peer0:peer0pw@localhost:9054 --caname ca-fci \
    -M "${FABRIC_CA_CLIENT_HOME}/peers/peer0.fci.usfci.network/msp" \
    --csr.hosts peer0.fci.usfci.network --csr.hosts localhost \
    --tls.certfiles ${PWD}/organizations/fabric-ca/fci/tls-cert.pem

cp ${PWD}/organizations/fabric-ca/fci/msp/config.yaml "${FABRIC_CA_CLIENT_HOME}/peers/peer0.fci.usfci.network/msp/config.yaml"

# TLS del peer
fabric-ca-client enroll -u https://peer0:peer0pw@localhost:9054 --caname ca-fci \
    -M "${FABRIC_CA_CLIENT_HOME}/peers/peer0.fci.usfci.network/tls" \
    --enrollment.profile tls --csr.hosts peer0.fci.usfci.network --csr.hosts localhost \
    --tls.certfiles ${PWD}/organizations/fabric-ca/fci/tls-cert.pem

cp "${FABRIC_CA_CLIENT_HOME}/peers/peer0.fci.usfci.network/tls/tlscacerts/"* \
   "${FABRIC_CA_CLIENT_HOME}/peers/peer0.fci.usfci.network/tls/ca.crt"
cp "${FABRIC_CA_CLIENT_HOME}/peers/peer0.fci.usfci.network/tls/signcerts/"* \
   "${FABRIC_CA_CLIENT_HOME}/peers/peer0.fci.usfci.network/tls/server.crt"
cp "${FABRIC_CA_CLIENT_HOME}/peers/peer0.fci.usfci.network/tls/keystore/"* \
   "${FABRIC_CA_CLIENT_HOME}/peers/peer0.fci.usfci.network/tls/server.key"

# Enrollar admin
fabric-ca-client enroll -u https://fciadmin:fciadminpw@localhost:9054 --caname ca-fci \
    -M "${FABRIC_CA_CLIENT_HOME}/users/Admin@fci.usfci.network/msp" \
    --tls.certfiles ${PWD}/organizations/fabric-ca/fci/tls-cert.pem

# CORRECCIÓN: Copiar también el cacert al directorio del admin
mkdir -p "${FABRIC_CA_CLIENT_HOME}/users/Admin@fci.usfci.network/msp/cacerts"
cp ${PWD}/organizations/fabric-ca/fci/tls-cert.pem \
   "${FABRIC_CA_CLIENT_HOME}/users/Admin@fci.usfci.network/msp/cacerts/localhost-9054.pem"

cp ${PWD}/organizations/fabric-ca/fci/msp/config.yaml "${FABRIC_CA_CLIENT_HOME}/users/Admin@fci.usfci.network/msp/config.yaml"

# MSP de la organización
mkdir -p "${FABRIC_CA_CLIENT_HOME}/msp/tlscacerts"
mkdir -p "${FABRIC_CA_CLIENT_HOME}/msp/cacerts"
cp ${PWD}/organizations/fabric-ca/fci/tls-cert.pem "${FABRIC_CA_CLIENT_HOME}/msp/tlscacerts/ca.crt"
cp ${PWD}/organizations/fabric-ca/fci/tls-cert.pem "${FABRIC_CA_CLIENT_HOME}/msp/cacerts/localhost-9054.pem"
mkdir -p "${FABRIC_CA_CLIENT_HOME}/tlsca"
cp ${PWD}/organizations/fabric-ca/fci/tls-cert.pem "${FABRIC_CA_CLIENT_HOME}/tlsca/tlsca.fci.usfci.network-cert.pem"
mkdir -p "${FABRIC_CA_CLIENT_HOME}/ca"
cp ${PWD}/organizations/fabric-ca/fci/tls-cert.pem "${FABRIC_CA_CLIENT_HOME}/ca/ca.fci.usfci.network-cert.pem"
cp ${PWD}/organizations/fabric-ca/fci/msp/config.yaml "${FABRIC_CA_CLIENT_HOME}/msp/config.yaml"

# ============================================
# GOLDMAN ORGANIZATION
# ============================================
echo ""
echo "🏢 === CONFIGURANDO GOLDMAN ORGANIZATION ==="

export FABRIC_CA_CLIENT_HOME=${PWD}/organizations/peerOrganizations/goldman.usfci.network
createOrgStructure "${FABRIC_CA_CLIENT_HOME}"

enrollCAAdmin "goldman" "10054"

# Registrar peer
fabric-ca-client register --caname ca-goldman --id.name peer0 --id.secret peer0pw \
    --id.type peer --tls.certfiles ${PWD}/organizations/fabric-ca/goldman/tls-cert.pem

# Registrar admin
fabric-ca-client register --caname ca-goldman --id.name goldmanadmin --id.secret goldmanadminpw \
    --id.type admin --tls.certfiles ${PWD}/organizations/fabric-ca/goldman/tls-cert.pem

# Enrollar peer
fabric-ca-client enroll -u https://peer0:peer0pw@localhost:10054 --caname ca-goldman \
    -M "${FABRIC_CA_CLIENT_HOME}/peers/peer0.goldman.usfci.network/msp" \
    --csr.hosts peer0.goldman.usfci.network --csr.hosts localhost \
    --tls.certfiles ${PWD}/organizations/fabric-ca/goldman/tls-cert.pem

cp ${PWD}/organizations/fabric-ca/goldman/msp/config.yaml "${FABRIC_CA_CLIENT_HOME}/peers/peer0.goldman.usfci.network/msp/config.yaml"

# TLS del peer
fabric-ca-client enroll -u https://peer0:peer0pw@localhost:10054 --caname ca-goldman \
    -M "${FABRIC_CA_CLIENT_HOME}/peers/peer0.goldman.usfci.network/tls" \
    --enrollment.profile tls --csr.hosts peer0.goldman.usfci.network --csr.hosts localhost \
    --tls.certfiles ${PWD}/organizations/fabric-ca/goldman/tls-cert.pem

cp "${FABRIC_CA_CLIENT_HOME}/peers/peer0.goldman.usfci.network/tls/tlscacerts/"* \
   "${FABRIC_CA_CLIENT_HOME}/peers/peer0.goldman.usfci.network/tls/ca.crt"
cp "${FABRIC_CA_CLIENT_HOME}/peers/peer0.goldman.usfci.network/tls/signcerts/"* \
   "${FABRIC_CA_CLIENT_HOME}/peers/peer0.goldman.usfci.network/tls/server.crt"
cp "${FABRIC_CA_CLIENT_HOME}/peers/peer0.goldman.usfci.network/tls/keystore/"* \
   "${FABRIC_CA_CLIENT_HOME}/peers/peer0.goldman.usfci.network/tls/server.key"

# Enrollar admin
fabric-ca-client enroll -u https://goldmanadmin:goldmanadminpw@localhost:10054 --caname ca-goldman \
    -M "${FABRIC_CA_CLIENT_HOME}/users/Admin@goldman.usfci.network/msp" \
    --tls.certfiles ${PWD}/organizations/fabric-ca/goldman/tls-cert.pem

# CORRECCIÓN: Copiar también el cacert al directorio del admin
mkdir -p "${FABRIC_CA_CLIENT_HOME}/users/Admin@goldman.usfci.network/msp/cacerts"
cp ${PWD}/organizations/fabric-ca/goldman/tls-cert.pem \
   "${FABRIC_CA_CLIENT_HOME}/users/Admin@goldman.usfci.network/msp/cacerts/localhost-10054.pem"

cp ${PWD}/organizations/fabric-ca/goldman/msp/config.yaml "${FABRIC_CA_CLIENT_HOME}/users/Admin@goldman.usfci.network/msp/config.yaml"

# MSP de la organización
mkdir -p "${FABRIC_CA_CLIENT_HOME}/msp/tlscacerts"
mkdir -p "${FABRIC_CA_CLIENT_HOME}/msp/cacerts"
cp ${PWD}/organizations/fabric-ca/goldman/tls-cert.pem "${FABRIC_CA_CLIENT_HOME}/msp/tlscacerts/ca.crt"
cp ${PWD}/organizations/fabric-ca/goldman/tls-cert.pem "${FABRIC_CA_CLIENT_HOME}/msp/cacerts/localhost-10054.pem"
mkdir -p "${FABRIC_CA_CLIENT_HOME}/tlsca"
cp ${PWD}/organizations/fabric-ca/goldman/tls-cert.pem "${FABRIC_CA_CLIENT_HOME}/tlsca/tlsca.goldman.usfci.network-cert.pem"
mkdir -p "${FABRIC_CA_CLIENT_HOME}/ca"
cp ${PWD}/organizations/fabric-ca/goldman/tls-cert.pem "${FABRIC_CA_CLIENT_HOME}/ca/ca.goldman.usfci.network-cert.pem"
cp ${PWD}/organizations/fabric-ca/goldman/msp/config.yaml "${FABRIC_CA_CLIENT_HOME}/msp/config.yaml"

echo ""
echo "✅ === TODAS LAS IDENTIDADES CREADAS EXITOSAMENTE ==="
echo ""
echo "📂 Estructura de organizaciones:"
tree -L 3 organizations/ 2>/dev/null || find organizations/ -maxdepth 3 -type d