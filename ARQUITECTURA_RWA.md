# Arquitectura RWA Smart Contracts

## Resumen

Sistema de tokens de seguridad (RWA) compatible con ERC-3643 que utiliza el patrón Clone Factory (EIP-1167) para optimizar gas.

**151 tests pasando** | Compilación limpia sin warnings

---

## Diagrama de Arquitectura

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              DEPLOYER                                       │
└─────────────────────────────────┬───────────────────────────────────────────┘
                                  │
        ┌──────────────────────────┼──────────────────────────┐
        │                          │                          │
        ▼                          ▼                          ▼
┌───────────────┐      ┌───────────────────┐      ┌─────────────────────────┐
│TokenClone     │      │IdentityClone      │      │ClaimTopicsRegistry     │
│Factory        │      │Factory            │      │CloneFactory            │
└───────┬───────┘      └─────────┬─────────┘      └───────────┬─────────────┘
        │                        │                            │
        │ crea clones            │ crea clones                │ crea clones
        ▼                        ▼                            │
┌───────────────┐      ┌───────────────────┐      ┌─────────────────────────┐
│TokenCloneable │      │IdentityCloneable  │      │ClaimTopicsRegistry     │
│(implementation)     │(implementation)    │      │Cloneable               │
└─────────────────────┘└───────────────────┘      └─────────────────────────┘
        ▲                        ▲                            ▲
        │                        │                            │
        │                        │                            │
        │    ┌──────────────────────────────────────────────┘
        │    │
        │    │  ┌────────────────────────────────────────────────────────┐
        │    │  │                  TOKEN (CLONE)                          │
        │    │  │  ┌──────────────┐  ┌─────────────────┐                 │
        │    ├──►│  │Identity      │  │TrustedIssuers   │                 │
        │    │  │  │Registry      │  │Registry         │                 │
        │    │  └──────────────────┘  └─────────────────┘                 │
        │    │                                                         │
        │    │  ┌──────────────────────────────────────────────────────┐
        │    │  │           COMPLIANCE MODULES                         │
        │    │  │  ┌─────────────┐  ┌─────────────┐  ┌──────────────┐ │
        │    └──►│  │MaxBalance  │  │MaxHolders  │  │TransferLock  │ │
        │       │  │Compliance   │  │Compliance  │  │Compliance    │ │
        │       │  └─────────────┘  └─────────────┘  └──────────────┘ │
        │       │                        │                            │
        │       │         ┌─────────────┘                            │
        │       │         │                                          │
        │       │         ▼                                          │
        │       │  ┌─────────────────────┐                           │
        └───────┴─►│ComplianceAggregator│◄──────────────────────────┘
                  └─────────────────────┘
```

---

## Contratos Principales

### 1. TokenCloneable (Token ERC-3643)

**Propósito:** Token de seguridad clonable compatible con ERC-3643

**Características:**
- ERC20 con decimals configurables
- AccessControl para roles (AGENT_ROLE, COMPLIANCE_ROLE)
- Pausable para emergencia
- Freezing de cuentas

**Registros externos:**
- `IdentityRegistry` - Vincula wallets a identidades
- `TrustedIssuersRegistry` - Emisores de claims confiables
- `ClaimTopicsRegistry` - Tópicos de claims requeridos

**Roles:**
- `DEFAULT_ADMIN_ROLE` - Administrador total
- `AGENT_ROLE` - Puede mint/burn/transfer forzoso
- `COMPLIANCE_ROLE` - Puede agregar módulos de compliance

---

### 2. IdentityCloneable

**Propósito:** Contrato de identidad para inversores

**Características:**
- Almacena claims (KYC, AML, etc.)
- Claims firmados por emisores confiables
- Patrón clonable para bajo gas

**Estructura de Claim:**
```
topic     - Tipo de claim (1=KYC, 2=AML, 3=Accredited, etc.)
scheme    - Esquema de firma (1=ECDSA)
issuer    - Dirección del emisor
signature - Firma del claim
data      - Datos del claim
uri       - URI con información adicional
```

---

### 3. Registries (Registros)

#### IdentityRegistry
- Vincula wallet → Identity contract
- Un wallet = Una identidad
- Métodos: `registerIdentity()`, `updateIdentity()`, `removeIdentity()`

#### TrustedIssuersRegistry
- Lista de emisores confiables
- Cada emisor tiene tópicos de claims que puede emitir
- Métodos: `addTrustedIssuer()`, `removeTrustedIssuer()`, `isTrustedIssuer()`

#### ClaimTopicsRegistry
- Define qué claims son requeridos por token
- Métodos: `addClaimTopic()`, `removeClaimTopic()`, `getClaimTopics()`

---

### 4. Compliance Modules (Módulos de Cumplimiento)

#### MaxBalanceCompliance
- Limita el balance máximo por dirección
- Útil para restricciones regulatorios

#### MaxHoldersCompliance
- Limita el número máximo de holders
- tracking de holders a través de callbacks

#### TransferLockCompliance
- Período de lock para nuevas compras
- Timer configurable

#### ComplianceAggregator
- **Patrón centralizado:** Un contrato para múltiples tokens
- Gestiona múltiples módulos por token
- Notifica a todos los módulos en cada transferencia
- **Ahorro de gas:** ~67% vs módulos separados

---

## Flujo de Transferencia

```
┌─────────┐         ┌─────────────┐         ┌─────────────────┐
│Sender   │         │Token        │         │IdentityRegistry │
│(from)   │         │             │         │                 │
└────┬────┘         └──────┬──────┘         └────────┬────────┘
     │                     │                           │
     │  1. transfer()     │                           │
     │────────────────────►                           │
     │                     │                           │
     │                     │  2. isRegistered(from)    │
     │                     │──────────────────────────►│
     │                     │                           │
     │                     │◄─────────────────────────│
     │                     │     ¿Está registrado?   │
     │                     │                           │
     │                     │  3. getIdentity(from)    │
     │                     │──────────────────────────►│
     │                     │                           │
     │                     │◄─────────────────────────│
     │                     │   Identity address       │
     │                     │                           │
     │                     │  4. getClaimTopics()    │
     │                     │──────────────────────────►│
     │                     │                           │
     │                     │◄─────────────────────────│
     │                     │   [1, 2, 3] topicos     │
     │                     │                           │
     │                     │  5. Verify claims       │
     │                     │   (check identity +      │
     │                     │    trusted issuers)      │
     │                     │                           │
     │                     │  6. canTransfer()        │
     │                     │──────────────────────────►│
     │                     │   (ComplianceAggregator)  │
     │                     │                           │
     │                     │◄─────────────────────────│
     │                     │   ¿Cumple reglas?        │
     │                     │                           │
     │   ◄────────────────│                           │
     │   Transferencia     │                           │
     │   completada o     │                           │
     │   revertida        │                           │
```

---

## Interacciones por Función

### Mint (Crear Tokens)

```
Admin (AGENT_ROLE)
    │
    ▼
Token.mint(to, amount)
    │
    ├─► Token.isVerified(to) ─► IdentityRegistry.isRegistered()
    │                                    │
    │                                    ▼
    │                           IdentityRegistry.getIdentity()
    │                                    │
    │                                    ▼
    │                           Identity.getClaim(topic, issuer)
    │                                    │
    │                                    ▼
    │                           TrustedIssuersRegistry.isTrustedIssuer()
    │
    ├─► ComplianceModules.created()
    │         │
    │         ▼
    │   MaxBalance: ¿balance + amount <= max?
    │   MaxHolders: ¿nuevo holder? ¿count < max?
    │   TransferLock: ¿recipient-lock actualizado
    │
    └─► ERC20._mint()
```

### Transfer

```
Sender ──► Token.transfer/receive()
    │
    ├─► Token.isVerified(from)
    │
    ├─► Token.isVerified(to)
    │
    ├─► Token.isFrozen(from/to)
    │
    ├─► ComplianceAggregator.canTransfer() o compliance.canTransfer()
    │         │
    │         ▼
    │   MaxBalance: ¿to-balance + amount <= max?
    │   MaxHolders: ¿to es nuevo holder? ¿count < max?
    │   TransferLock: ¿from-lock expirado?
    │
    └─► ComplianceAggregator.transferred() o compliance.transferred()
              │
              ▼
        Actualizar estados de compliance
```

---

## Gas Savings (Ahorro de Gas)

| Operación | Sin Clones | Con Clones | Ahorro |
|-----------|------------|------------|--------|
| Token | ~3M gas | ~50k gas | ~98% |
| Identity | ~800k gas | ~45k gas | ~94% |
| ClaimTopicsRegistry | ~400k gas | ~50k gas | ~87% |

**Total por token completo:** ~3.3M gas ahorrados

---

## Estructura de Archivos

```
sc/
├── src/
│   ├── TokenCloneFactory.sol
│   ├── TokenCloneable.sol
│   ├── IdentityCloneFactory.sol
│   ├── IdentityCloneable.sol
│   ├── ClaimTopicsRegistryCloneFactory.sol
│   ├── ClaimTopicsRegistryCloneable.sol
│   ├── ClaimTopicsRegistry.sol
│   ├── IdentityRegistry.sol
│   ├── TrustedIssuersRegistry.sol
│   ├── ICompliance.sol
│   ├── IClaimTopicsRegistry.sol
│   └── compliance/
│       ├── ComplianceAggregator.sol
│       ├── MaxBalanceCompliance.sol
│       ├── MaxHoldersCompliance.sol
│       └── TransferLockCompliance.sol
├── script/
│   ├── DeployTokenCloneFactory.s.sol
│   ├── DeployIdentityCloneFactory.s.sol
│   ├── DeployClaimTopicsRegistryCloneFactory.s.sol
│   ├── DeployComplianceAggregator.s.sol
│   └── CompleteDeploymentExample.s.sol
└── test/
    ├── TokenCloneFactory.t.sol
    ├── Token.t.sol
    ├── IdentityCloneFactory.t.sol
    ├── ComplianceAggregator.t.sol
    ├── MaxBalanceCompliance.t.sol
    ├── MaxHoldersCompliance.t.sol
    ├── TransferLockCompliance.t.sol
    └── TrustedIssuersRegistry.t.sol
```

---

## Tópicos de Claims Comunes

| Topic | Nombre | Descripción |
|-------|--------|-------------|
| 1 | KYC | Conocimiento del cliente |
| 2 | AML | Anti-lavado de dinero |
| 3 | Accredited | Inversor acreditado |
| 4 | Tax | Cumplimiento fiscal |
| 5 | Residency | Residencia |
| 6 | Sanctions | Verificación de sanciones |

---

## Notas de Seguridad

1. **Freezing:** El admin puede congelar cuentas sin afectar transfers entre no-congelados
2. **Forced Transfer:** AGENT_ROLE puede transferir sin checks de lock (ej: liquidaciones)
3. **Compliance Bypass:** Solo para forced transfers, no para transfers normales
4. **Upgrade Pattern:** Los clones usan Initializable en lugar de constructor
5. **Trusted Issuers:** Solo claims de issuers registrados son aceptados

---

## Uso con Foundry

```bash
# Compilar
forge build

# Tests
forge test

# Desplegar a Anvil
./deploy-anvil.sh

# Desplegar a Besu
./deploy-besu.sh

# Generar ABIs
forge inspect TokenCloneFactory abi > abi.json
```
