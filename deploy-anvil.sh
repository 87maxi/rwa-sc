#!/bin/bash

set -e

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuración para Anvil (cuentas por defecto)
RPC_URL="http://localhost:8545"
PRIVATE_KEY="0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80"
ACCOUNT_ADDRESS="0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SC_DIR="$SCRIPT_DIR/sc"

echo -e "${BLUE}🚀 RWA Smart Contracts - Deployment a Anvil${NC}"
echo "=========================================="
echo ""

# Verificar que forge está instalado
if ! command -v forge &> /dev/null; then
    echo -e "${RED}❌ Forge no está instalado${NC}"
    echo "Por favor instala Foundry: https://book.getfoundry.sh/getting-started/installation"
    exit 1
fi

echo -e "${GREEN}✓ Cuenta de Anvil:${NC}"
echo -e "  Dirección: $ACCOUNT_ADDRESS"
echo ""

# Cambiar al directorio de contratos
cd "$SC_DIR"

# Verificar conexión con Anvil
echo -e "${YELLOW}📡 Verificando conexión con Anvil...${NC}"
if ! curl -s -X POST -H "Content-Type: application/json" \
    --data '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}' \
    "$RPC_URL" > /dev/null 2>&1; then
    echo -e "${RED}❌ No se puede conectar a $RPC_URL${NC}"
    echo "¿Está Anvil corriendo? Ejecuta: anvil"
    exit 1
fi
echo -e "${GREEN}✓ Conexión establecida${NC}"
echo ""

# Compilar contratos
echo -e "${YELLOW}🔨 Compilando contratos...${NC}"
forge build --silent
if [ $? -ne 0 ]; then
    echo -e "${RED}❌ Error compilando contratos${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Contratos compilados${NC}"

# Crear directorio para ABIs
ABI_DIR="$SCRIPT_DIR/abi"
mkdir -p "$ABI_DIR"

# Extraer ABIs a archivos JSON
echo -e "${YELLOW}📄 Generando archivos ABI...${NC}"



# Desplegar TokenCloneFactory
echo -e "${YELLOW}📦 Paso 1: Desplegando TokenCloneFactory...${NC}"
TOKEN_FACTORY_OUTPUT=$(forge script script/DeployTokenCloneFactory.s.sol:DeployTokenCloneFactory \
    --rpc-url "$RPC_URL" \
    --broadcast \
    --private-key "$PRIVATE_KEY" \
    -vv 2>&1)

if [ $? -ne 0 ]; then
    echo -e "${RED}❌ Error desplegando TokenCloneFactory${NC}"
    echo "$TOKEN_FACTORY_OUTPUT"
    exit 1
fi

TOKEN_FACTORY_ADDRESS=$(echo "$TOKEN_FACTORY_OUTPUT" | grep "TokenCloneFactory deployed at:" | grep -oE '0x[a-fA-F0-9]{40}' | head -1)
if [ -z "$TOKEN_FACTORY_ADDRESS" ]; then
    TOKEN_FACTORY_ADDRESS=$(echo "$TOKEN_FACTORY_OUTPUT" | grep -oE 'Contract Address: 0x[a-fA-F0-9]{40}' | grep -oE '0x[a-fA-F0-9]{40}' | head -1)
fi
if [ -z "$TOKEN_FACTORY_ADDRESS" ]; then
    echo -e "${RED}❌ No se pudo extraer la dirección de TokenCloneFactory${NC}"
    exit 1
fi
echo -e "${GREEN}✓ TokenCloneFactory desplegado${NC}"
echo "  Dirección: $TOKEN_FACTORY_ADDRESS"
echo ""

# Desplegar IdentityCloneFactory
echo -e "${YELLOW}📦 Paso 2: Desplegando IdentityCloneFactory...${NC}"
IDENTITY_FACTORY_OUTPUT=$(forge script script/DeployIdentityCloneFactory.s.sol:DeployIdentityCloneFactory \
    --rpc-url "$RPC_URL" \
    --broadcast \
    --private-key "$PRIVATE_KEY" \
    -vv 2>&1)

if [ $? -ne 0 ]; then
    echo -e "${RED}❌ Error desplegando IdentityCloneFactory${NC}"
    echo "$IDENTITY_FACTORY_OUTPUT"
    exit 1
fi

IDENTITY_FACTORY_ADDRESS=$(echo "$IDENTITY_FACTORY_OUTPUT" | grep "IdentityCloneFactory deployed at:" | grep -oE '0x[a-fA-F0-9]{40}' | head -1)
if [ -z "$IDENTITY_FACTORY_ADDRESS" ]; then
    IDENTITY_FACTORY_ADDRESS=$(echo "$IDENTITY_FACTORY_OUTPUT" | grep -oE 'Contract Address: 0x[a-fA-F0-9]{40}' | grep -oE '0x[a-fA-F0-9]{40}' | head -1)
fi
if [ -z "$IDENTITY_FACTORY_ADDRESS" ]; then
    echo -e "${RED}❌ No se pudo extraer la dirección de IdentityCloneFactory${NC}"
    exit 1
fi
echo -e "${GREEN}✓ IdentityCloneFactory desplegado${NC}"
echo "  Dirección: $IDENTITY_FACTORY_ADDRESS"
echo ""

# Desplegar ClaimTopicsRegistryCloneFactory
echo -e "${YELLOW}📦 Paso 3: Desplegando ClaimTopicsRegistryCloneFactory...${NC}"
CLAIM_TOPICS_OUTPUT=$(forge script script/DeployClaimTopicsRegistryCloneFactory.s.sol:DeployClaimTopicsRegistryCloneFactory \
    --rpc-url "$RPC_URL" \
    --broadcast \
    --private-key "$PRIVATE_KEY" \
    -vv 2>&1)

if [ $? -ne 0 ]; then
    echo -e "${RED}❌ Error desplegando ClaimTopicsRegistryCloneFactory${NC}"
    echo "$CLAIM_TOPICS_OUTPUT"
    exit 1
fi

CLAIM_TOPICS_ADDRESS=$(echo "$CLAIM_TOPICS_OUTPUT" | grep "ClaimTopicsRegistryCloneFactory deployed at:" | grep -oE '0x[a-fA-F0-9]{40}' | head -1)
if [ -z "$CLAIM_TOPICS_ADDRESS" ]; then
    CLAIM_TOPICS_ADDRESS=$(echo "$CLAIM_TOPICS_OUTPUT" | grep -oE 'Contract Address: 0x[a-fA-F0-9]{40}' | grep -oE '0x[a-fA-F0-9]{40}' | tail -1)
fi
if [ -z "$CLAIM_TOPICS_ADDRESS" ]; then
    echo -e "${RED}❌ No se pudo extraer la dirección de ClaimTopicsRegistryCloneFactory${NC}"
    exit 1
fi
echo -e "${GREEN}✓ ClaimTopicsRegistryCloneFactory desplegado${NC}"
echo "  Dirección: $CLAIM_TOPICS_ADDRESS"
echo ""

# Desplegar ComplianceAggregator
echo -e "${YELLOW}📦 Paso 4: Desplegando ComplianceAggregator...${NC}"
COMPLIANCE_OUTPUT=$(forge script script/DeployComplianceAggregator.s.sol:DeployComplianceAggregator \
    --rpc-url "$RPC_URL" \
    --broadcast \
    --private-key "$PRIVATE_KEY" \
    -vv 2>&1)

if [ $? -ne 0 ]; then
    echo -e "${RED}❌ Error desplegando ComplianceAggregator${NC}"
    echo "$COMPLIANCE_OUTPUT"
    exit 1
fi

COMPLIANCE_ADDRESS=$(echo "$COMPLIANCE_OUTPUT" | grep "ComplianceAggregator deployed at:" | grep -oE '0x[a-fA-F0-9]{40}' | head -1)
if [ -z "$COMPLIANCE_ADDRESS" ]; then
    COMPLIANCE_ADDRESS=$(echo "$COMPLIANCE_OUTPUT" | grep -oE 'Contract Address: 0x[a-fA-F0-9]{40}' | grep -oE '0x[a-fA-F0-9]{40}' | head -1)
fi
if [ -z "$COMPLIANCE_ADDRESS" ]; then
    echo -e "${RED}❌ No se pudo extraer la dirección de ComplianceAggregator${NC}"
    exit 1
fi
echo -e "${GREEN}✓ ComplianceAggregator desplegado${NC}"
echo "  Dirección: $COMPLIANCE_ADDRESS"
echo ""

# Guardar direcciones en archivo JSON
CONFIG_FILE="$SCRIPT_DIR/contracts-config.json"
cat > "$CONFIG_FILE" << EOF
{
  "network": "$RPC_URL",
  "chainId": 31337,
  "deployer": "$ACCOUNT_ADDRESS",
  "contracts": {
    "TokenCloneFactory": {
      "address": "$TOKEN_FACTORY_ADDRESS",
      "abi": "abi/TokenCloneFactory.json"
    },
    "IdentityCloneFactory": {
      "address": "$IDENTITY_FACTORY_ADDRESS",
      "abi": "abi/IdentityCloneFactory.json"
    },
    "ClaimTopicsRegistryCloneFactory": {
      "address": "$CLAIM_TOPICS_ADDRESS",
      "abi": "abi/ClaimTopicsRegistryCloneFactory.json"
    },
    "ComplianceAggregator": {
      "address": "$COMPLIANCE_ADDRESS",
      "abi": "abi/ComplianceAggregator.json"
    }
  }
}
EOF




function  forge_inspect(){
  cd ${SCRIPT_DIR}/sc;
 
  forge inspect $1  abi --json  >  ../../$2;
  echo $2
}


forge_inspect IdentityCloneFactory  rwa-web/web-identity/contracts/IdentityCloneFactory.json  
forge_inspect ClaimTopicsRegistry  rwa-web/web-identity/contracts/ClaimTopicsRegistry.json 
forge_inspect TrustedIssuersRegistry  rwa-web/web-identity/contracts/TrustedIssuersRegistry.json 
forge_inspect IdentityCloneable rwa-web/web-identity/contracts/IdentityCloneable.json 




echo -e "${GREEN}✓ Configuración guardada: $CONFIG_FILE${NC}"
echo ""




# Resumen final
echo -e "${BLUE}==========================================${NC}"
echo -e "${GREEN}✅ Deployment completado exitosamente${NC}"
echo -e "${BLUE}==========================================${NC}"
echo ""
echo "Direcciones desplegadas:"
echo "  TokenCloneFactory:              $TOKEN_FACTORY_ADDRESS"
echo "  IdentityCloneFactory:           $IDENTITY_FACTORY_ADDRESS"
echo "  ClaimTopicsRegistryCloneFactory: $CLAIM_TOPICS_ADDRESS"
echo "  ComplianceAggregator:           $COMPLIANCE_ADDRESS"
echo ""
echo "Archivos generados:"
echo "  ABIs:           $ABI_DIR/"
echo "  Configuración: $CONFIG_FILE"
echo ""
echo "Red: $RPC_URL"
echo "Cuenta: $ACCOUNT_ADDRESS"
echo ""
