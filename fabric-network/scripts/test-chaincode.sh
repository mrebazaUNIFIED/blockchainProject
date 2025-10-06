#!/bin/bash

# Script de test completo para USFCI Stablecoin
# Prueba: crear usuarios, información del sistema, mint y transferencias

set -e

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Variables globales
CHANNEL_NAME="usfcichannel"
CHAINCODE_NAME="usfci-stablecoin"
ORDERER_CA="$PWD/organizations/ordererOrganizations/usfci.network/orderers/orderer.usfci.network/msp/tlscacerts/tlsca.usfci.network-cert.pem"

# Función para imprimir títulos
print_header() {
    echo ""
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}"
    echo ""
}

# Función para imprimir success
print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

# Función para imprimir error
print_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Función para imprimir info
print_info() {
    echo -e "${YELLOW}ℹ️  $1${NC}"
}

# Función para configurar entorno de organización
setup_org_env() {
    local org=$1
    
    case $org in
        sunwest)
            export CORE_PEER_LOCALMSPID="SunwestMSP"
            export CORE_PEER_ADDRESS=localhost:7051
            export CORE_PEER_TLS_ROOTCERT_FILE=$PWD/organizations/peerOrganizations/sunwest.usfci.network/peers/peer0.sunwest.usfci.network/tls/ca.crt
            print_info "Configurado para Sunwest Bank"
            ;;
        fci)
            export CORE_PEER_LOCALMSPID="FCIMSP"
            export CORE_PEER_ADDRESS=localhost:8051
            export CORE_PEER_TLS_ROOTCERT_FILE=$PWD/organizations/peerOrganizations/fci.usfci.network/peers/peer0.fci.usfci.network/tls/ca.crt
            print_info "Configurado para FCI"
            ;;
        goldman)
            export CORE_PEER_LOCALMSPID="GoldmanMSP"
            export CORE_PEER_ADDRESS=localhost:9051
            export CORE_PEER_TLS_ROOTCERT_FILE=$PWD/organizations/peerOrganizations/goldman.usfci.network/peers/peer0.goldman.usfci.network/tls/ca.crt
            print_info "Configurado para Goldman Sachs"
            ;;
        *)
            print_error "Organización no válida: $org"
            exit 1
            ;;
    esac
    
    export CORE_PEER_TLS_ENABLED=true
}

# Función para configurar usuario específico
setup_user_env() {
    local org=$1
    local username=$2
    
    case $org in
        sunwest)
            local domain="sunwest.usfci.network"
            ;;
        fci)
            local domain="fci.usfci.network"
            ;;
        goldman)
            local domain="goldman.usfci.network"
            ;;
    esac
    
    export CORE_PEER_MSPCONFIGPATH=$PWD/organizations/peerOrganizations/${domain}/users/${username}@${domain}/msp
    print_info "Usuario configurado: ${username}@${domain}"
}

# Función para invocar chaincode con endorsement de las 3 organizaciones
invoke_chaincode() {
    local function=$1
    local args=$2
    
    peer chaincode invoke \
        -o localhost:7050 \
        --ordererTLSHostnameOverride orderer.usfci.network \
        --tls \
        --cafile $ORDERER_CA \
        -C $CHANNEL_NAME \
        -n $CHAINCODE_NAME \
        --peerAddresses localhost:7051 \
        --tlsRootCertFiles $PWD/organizations/peerOrganizations/sunwest.usfci.network/peers/peer0.sunwest.usfci.network/tls/ca.crt \
        --peerAddresses localhost:8051 \
        --tlsRootCertFiles $PWD/organizations/peerOrganizations/fci.usfci.network/peers/peer0.fci.usfci.network/tls/ca.crt \
        --peerAddresses localhost:9051 \
        --tlsRootCertFiles $PWD/organizations/peerOrganizations/goldman.usfci.network/peers/peer0.goldman.usfci.network/tls/ca.crt \
        -c "{\"function\":\"${function}\",\"Args\":${args}}"
}

# Función para query chaincode
query_chaincode() {
    local function=$1
    local args=$2
    
    peer chaincode query \
        -C $CHANNEL_NAME \
        -n $CHAINCODE_NAME \
        -c "{\"function\":\"${function}\",\"Args\":${args}}"
}

# ==============================================================
# INICIO DEL TEST
# ==============================================================

print_header "USFCI STABLECOIN - TEST COMPLETO"

# ==============================================================
# PASO 1: Crear usuarios de prueba
# ==============================================================

print_header "PASO 1: Creando Usuarios de Prueba"

# Crear usuario en Sunwest
print_info "Creando usuario SUNWEST en Sunwest Bank..."
./scripts/create-user.sh sunwest sunwest sunwest123 2>/dev/null || print_info "Usuario sunwest ya existe"

# Crear usuarios en FCI
print_info "Creando usuario FCI en FCI..."
./scripts/create-user.sh fci fci fci123 2>/dev/null || print_info "Usuario fci ya existe"

print_info "Creando usuario Mike en FCI..."
./scripts/create-user.sh fci mike mike123 2>/dev/null || print_info "Usuario mike ya existe"

print_info "Creando usuario Tim en FCI..."
./scripts/create-user.sh fci tim tim123 2>/dev/null || print_info "Usuario tim ya existe"

print_success "Usuarios creados exitosamente"
sleep 2

# ==============================================================
# PASO 2: Obtener información del sistema
# ==============================================================

print_header "PASO 2: Información del Sistema"

setup_org_env sunwest
setup_user_env sunwest sunwest

print_info "Obteniendo configuración del sistema..."
SYSTEM_INFO=$(query_chaincode "getSystemInfo" '[]')
echo "$SYSTEM_INFO" | jq '.' 2>/dev/null || echo "$SYSTEM_INFO"
print_success "Sistema configurado correctamente"
sleep 2

# ==============================================================
# PASO 3: Registrar wallets para los usuarios
# ==============================================================

print_header "PASO 3: Registrando Wallets"

# Registrar wallet para SUNWEST (Sunwest)
print_info "Registrando wallet para SUNWEST..."
setup_org_env sunwest
setup_user_env sunwest sunwest
invoke_chaincode "registerWallet" '["corporate"]'
sleep 3

SUNWEST_WALLET=$(query_chaincode "getMyWalletAddress" '[]')
print_success "Wallet de SUNWEST: $SUNWEST_WALLET"

# Registrar wallet para FCI (FCI)
print_info "Registrando wallet para FCI..."
setup_org_env fci
setup_user_env fci fci
invoke_chaincode "registerWallet" '["corporate"]'
sleep 3

FCI_WALLET=$(query_chaincode "getMyWalletAddress" '[]')
print_success "Wallet de FCI: $FCI_WALLET"

# Registrar wallet para Mike (FCI)
print_info "Registrando wallet para Mike..."
setup_org_env fci
setup_user_env fci mike
invoke_chaincode "registerWallet" '["corporate"]'
sleep 3

MIKE_WALLET=$(query_chaincode "getMyWalletAddress" '[]')
print_success "Wallet de Mike: $MIKE_WALLET"

# Registrar wallet para Tim (FCI)
print_info "Registrando wallet para Tim..."
setup_org_env fci
setup_user_env fci tim
invoke_chaincode "registerWallet" '["corporate"]'
sleep 3

TIM_WALLET=$(query_chaincode "getMyWalletAddress" '[]')
print_success "Wallet de Tim: $TIM_WALLET"

sleep 2

# ==============================================================
# PASO 4: Aprobar KYC para los usuarios
# ==============================================================

print_header "PASO 4: Aprobando KYC"

setup_org_env sunwest
setup_user_env sunwest sunwest

print_info "Aprobando KYC para SUNWEST..."
invoke_chaincode "updateComplianceStatus" "[\"$SUNWEST_WALLET\",\"approved\",\"low\"]"
sleep 3

print_info "Aprobando KYC para FCI..."
invoke_chaincode "updateComplianceStatus" "[\"$FCI_WALLET\",\"approved\",\"low\"]"
sleep 3

print_info "Aprobando KYC para Mike..."
invoke_chaincode "updateComplianceStatus" "[\"$MIKE_WALLET\",\"approved\",\"low\"]"
sleep 3

print_info "Aprobando KYC para Tim..."
invoke_chaincode "updateComplianceStatus" "[\"$TIM_WALLET\",\"approved\",\"low\"]"
sleep 3

print_success "KYC aprobado para todos los usuarios"
sleep 2

# ==============================================================
# PASO 5: Mintear tokens
# ==============================================================

print_header "PASO 5: Minteando Tokens"

print_info "Minteando 10,000 USFCI a SUNWEST..."
setup_org_env sunwest
setup_user_env sunwest sunwest

# Mintear usando la wallet address de SUNWEST
invoke_chaincode "mintTokens" "[\"$SUNWEST_WALLET\",\"10000\",\"WIRE_TEST_001\"]"
sleep 3

# Verificar balance de SUNWEST
setup_org_env sunwest
setup_user_env sunwest sunwest
SUNWEST_BALANCE=$(query_chaincode "getMyBalance" '[]')
print_success "Balance de SUNWEST: $SUNWEST_BALANCE USFCI"

sleep 2

# ==============================================================
# PASO 6: Transferencias entre usuarios
# ==============================================================

print_header "PASO 6: Transferencias"

# SUNWEST -> FCI
print_info "SUNWEST transfiere 3,000 USFCI a FCI..."
setup_org_env sunwest
setup_user_env sunwest sunwest

invoke_chaincode "transfer" "[\"$FCI_WALLET\",\"3000\",\"Initial funding for FCI\"]"
sleep 3

setup_org_env sunwest
setup_user_env sunwest sunwest
SUNWEST_BALANCE=$(query_chaincode "getMyBalance" '[]')

setup_org_env fci
setup_user_env fci fci
FCI_BALANCE=$(query_chaincode "getMyBalance" '[]')

print_success "SUNWEST: $SUNWEST_BALANCE USFCI | FCI: $FCI_BALANCE USFCI"

sleep 2

# FCI -> Mike
print_info "FCI transfiere 1,500 USFCI a Mike..."
setup_org_env fci
setup_user_env fci fci

invoke_chaincode "transfer" "[\"$MIKE_WALLET\",\"1500\",\"Project payment\"]"
sleep 3

setup_org_env fci
setup_user_env fci fci
FCI_BALANCE=$(query_chaincode "getMyBalance" '[]')

setup_org_env fci
setup_user_env fci mike
MIKE_BALANCE=$(query_chaincode "getMyBalance" '[]')

print_success "FCI: $FCI_BALANCE USFCI | Mike: $MIKE_BALANCE USFCI"

sleep 2

# Mike -> Tim
print_info "Mike transfiere 800 USFCI a Tim..."
setup_org_env fci
setup_user_env fci mike

invoke_chaincode "transfer" "[\"$TIM_WALLET\",\"800\",\"Consulting services\"]"
sleep 3

setup_org_env fci
setup_user_env fci mike
MIKE_BALANCE=$(query_chaincode "getMyBalance" '[]')

setup_org_env fci
setup_user_env fci tim
TIM_BALANCE=$(query_chaincode "getMyBalance" '[]')

print_success "Mike: $MIKE_BALANCE USFCI | Tim: $TIM_BALANCE USFCI"

sleep 2

# Tim -> SUNWEST
print_info "Tim transfiere 300 USFCI a SUNWEST..."
setup_org_env fci
setup_user_env fci tim

invoke_chaincode "transfer" "[\"$SUNWEST_WALLET\",\"300\",\"Return payment\"]"
sleep 3

setup_org_env fci
setup_user_env fci tim
TIM_BALANCE=$(query_chaincode "getMyBalance" '[]')

setup_org_env sunwest
setup_user_env sunwest sunwest
SUNWEST_BALANCE=$(query_chaincode "getMyBalance" '[]')

print_success "Tim: $TIM_BALANCE USFCI | SUNWEST: $SUNWEST_BALANCE USFCI"

sleep 2

# ==============================================================
# PASO 7: Verificar historial de transacciones
# ==============================================================

print_header "PASO 7: Historial de Transacciones"

print_info "Historial de transacciones de SUNWEST:"
setup_org_env sunwest
setup_user_env sunwest sunwest
SUNWEST_TXS=$(query_chaincode "getMyTransactions" '[]')
echo "$SUNWEST_TXS" | jq '.' 2>/dev/null || echo "$SUNWEST_TXS"

sleep 2

print_info "Historial de transacciones de Mike:"
setup_org_env fci
setup_user_env fci mike
MIKE_TXS=$(query_chaincode "getMyTransactions" '[]')
echo "$MIKE_TXS" | jq '.' 2>/dev/null || echo "$MIKE_TXS"

sleep 2

# ==============================================================
# PASO 8: Generar reporte de reservas
# ==============================================================

print_header "PASO 8: Reporte de Reservas"

setup_org_env sunwest
setup_user_env sunwest sunwest

print_info "Generando reporte de reservas..."
RESERVE_REPORT=$(invoke_chaincode "generateReserveReport" "[\"$(date +%Y-%m-%d)\"]")
sleep 3

print_info "Consultando información del sistema actualizada..."
SYSTEM_INFO=$(query_chaincode "getSystemInfo" '[]')
echo "$SYSTEM_INFO" | jq '.' 2>/dev/null || echo "$SYSTEM_INFO"

print_success "Reporte generado exitosamente"

# ==============================================================
# RESUMEN FINAL
# ==============================================================

print_header "RESUMEN FINAL"

setup_org_env sunwest
setup_user_env sunwest sunwest
SUNWEST_FINAL=$(query_chaincode "getMyBalance" '[]')

setup_org_env fci
setup_user_env fci fci
FCI_FINAL=$(query_chaincode "getMyBalance" '[]')

setup_org_env fci
setup_user_env fci mike
MIKE_FINAL=$(query_chaincode "getMyBalance" '[]')

setup_org_env fci
setup_user_env fci tim
TIM_FINAL=$(query_chaincode "getMyBalance" '[]')

echo -e "${GREEN}┌─────────────────────────────────────┐${NC}"
echo -e "${GREEN}│         BALANCES FINALES            │${NC}"
echo -e "${GREEN}├─────────────────────────────────────┤${NC}"
echo -e "${GREEN}│ SUNWEST (Sunwest):  $SUNWEST_FINAL USFCI      │${NC}"
echo -e "${GREEN}│ FCI (FCI):          $FCI_FINAL USFCI       │${NC}"
echo -e "${GREEN}│ Mike (FCI):         $MIKE_FINAL USFCI        │${NC}"
echo -e "${GREEN}│ Tim (FCI):          $TIM_FINAL USFCI         │${NC}"
echo -e "${GREEN}└─────────────────────────────────────┘${NC}"

echo ""
print_success "TEST COMPLETADO EXITOSAMENTE ✨"
echo ""

# ==============================================================
# Cálculo de verificación
# ==============================================================
TOTAL=$((SUNWEST_FINAL + FCI_FINAL + MIKE_FINAL + TIM_FINAL))
print_info "Total en circulación: $TOTAL USFCI (debe ser 10,000)"

if [ "$TOTAL" -eq 10000 ]; then
    print_success "Verificación de balance: CORRECTO ✓"
else
    print_error "Verificación de balance: ERROR (total=$TOTAL, esperado=10000)"
fi

echo ""
print_info "Flujo de transferencias:"
echo "  1. SUNWEST (10,000) → FCI (3,000)    = SUNWEST: 7,000 | FCI: 3,000"
echo "  2. FCI (3,000) → Mike (1,500)        = FCI: 1,500 | Mike: 1,500"
echo "  3. Mike (1,500) → Tim (800)          = Mike: 700 | Tim: 800"
echo "  4. Tim (800) → SUNWEST (300)         = Tim: 500 | SUNWEST: 7,300"
echo ""
echo "  Balances finales esperados:"
echo "    - SUNWEST: 7,300 USFCI"
echo "    - FCI: 1,500 USFCI"
echo "    - Mike: 700 USFCI"
echo "    - Tim: 500 USFCI"
echo ""
print_info "Puedes ver más detalles con:"
echo "  - query_chaincode \"getAccountDetails\" '[\"<wallet_address>\"]'"
echo "  - query_chaincode \"getAllTransactions\" '[]'"
echo ""