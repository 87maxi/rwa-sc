#!/bin/bash

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ABI_DIR="$SCRIPT_DIR/abi"
SC_DIR="$SCRIPT_DIR/sc"

echo "📦 Exportando ABIs para el Frontend..."
echo ""

mkdir -p "$ABI_DIR"

cd "$SC_DIR"

echo "🔨 Compilando contratos..."
forge build --silent

echo ""
echo "📄 Generando ABIs en JSON..."

CONTRACTS=(
    "TokenCloneFactory"
    "TokenCloneable"
    "IdentityCloneFactory"
    "IdentityCloneable"
    "ClaimTopicsRegistryCloneFactory"
    "ClaimTopicsRegistryCloneable"
    "ClaimTopicsRegistry"
    "IdentityRegistry"
    "TrustedIssuersRegistry"
    "ComplianceAggregator"
    "MaxBalanceCompliance"
    "MaxHoldersCompliance"
    "TransferLockCompliance"
)

for contract in "${CONTRACTS[@]}"; do
    ABI_JSON=$(cat "out/$contract.sol/$contract.json" 2>/dev/null | jq -c '.abi')
    if [ -n "$ABI_JSON" ] && [ "$ABI_JSON" != "null" ]; then
        echo "  ✅ $contract"
        echo "{\"contractName\":\"$contract\",\"abi\":$ABI_JSON}" > "$ABI_DIR/$contract.json"
    else
        echo "  ⚠️  $contract (no encontrado)"
    fi
done

echo ""
echo "📁 Copiando ABIs a carpetas del frontend..."
echo ""

# web-identity (Puerto 4001)
WEB_IDENTITY_DIR="$SCRIPT_DIR/../web-identity/contracts"
mkdir -p "$WEB_IDENTITY_DIR" 2>/dev/null || true
if [ -d "$WEB_IDENTITY_DIR" ]; then
    cp "$ABI_DIR/IdentityCloneFactory.json" "$WEB_IDENTITY_DIR/" 2>/dev/null && echo "  ✅ web-identity/IdentityCloneFactory.json"
    cp "$ABI_DIR/IdentityCloneable.json" "$WEB_IDENTITY_DIR/" 2>/dev/null && echo "  ✅ web-identity/IdentityCloneable.json"
    cp "$ABI_DIR/ClaimTopicsRegistry.json" "$WEB_IDENTITY_DIR/" 2>/dev/null && echo "  ✅ web-identity/ClaimTopicsRegistry.json"
    cp "$ABI_DIR/TrustedIssuersRegistry.json" "$WEB_IDENTITY_DIR/" 2>/dev/null && echo "  ✅ web-identity/TrustedIssuersRegistry.json"
else
    echo "  ⚠️  web-identity/contracts/ no existe (crear manualmente si es necesario)"
fi

# web-token (Puerto 4003)
WEB_TOKEN_DIR="$SCRIPT_DIR/../web-token/lib/contracts"
mkdir -p "$WEB_TOKEN_DIR" 2>/dev/null || true
if [ -d "$WEB_TOKEN_DIR" ]; then
    cp "$ABI_DIR/TokenCloneFactory.json" "$WEB_TOKEN_DIR/" 2>/dev/null && echo "  ✅ web-token/TokenCloneFactory.json"
    cp "$ABI_DIR/TokenCloneable.json" "$WEB_TOKEN_DIR/" 2>/dev/null && echo "  ✅ web-token/TokenCloneable.json"
    cp "$ABI_DIR/ComplianceAggregator.json" "$WEB_TOKEN_DIR/" 2>/dev/null && echo "  ✅ web-token/ComplianceAggregator.json"
else
    echo "  ⚠️  web-token/lib/contracts/ no existe (crear manualmente si es necesario)"
fi

# web-registry-trusted (Puerto 4002)
WEB_REGISTRY_DIR="$SCRIPT_DIR/../web-registry-trusted/lib/contracts"
mkdir -p "$WEB_REGISTRY_DIR" 2>/dev/null || true
if [ -d "$WEB_REGISTRY_DIR" ]; then
    cp "$ABI_DIR/TrustedIssuersRegistry.json" "$WEB_REGISTRY_DIR/" 2>/dev/null && echo "  ✅ web-registry-trusted/TrustedIssuersRegistry.json"
else
    echo "  ⚠️  web-registry-trusted/lib/contracts/ no existe (crear manualmente si es necesario)"
fi

echo ""
echo "=========================================="
echo "✅ ABIs exportados a: $ABI_DIR/"
echo "=========================================="
echo ""
ls -la "$ABI_DIR/"
