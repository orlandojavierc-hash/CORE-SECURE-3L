# CORE-SECURE 3L: Core Financiero Seguro para Cooperativas

CORE-SECURE 3L es un core financiero seguro de tres capas diseñado bajo el principio de **Zero Trust** y una postura de **Defensor Activo**. Este proyecto reemplaza un sistema legacy monolítico por una arquitectura moderna y robusta.

## 🏗️ Arquitectura de Tres Capas (3-Tier)

1. **Capa de Presentación (Tier 1 - `core-web-tier1/`):** React.js. Componentes funcionales, hooks personalizados para validaciones criptográficas y de negocio, e interceptores Axios para el control de sesiones y errores TLS/red.
2. **Capa de Lógica de Negocio (Tier 2 - `core-api-tier2/`):** Node.js + Express/NestJS + TypeScript. Flujo: `Routes -> Controllers -> Services -> Data Access`. Esquemas y validaciones estrictas con Zod.
3. **Capa de Datos (Tier 3 - `core-db-tier3/`):** PostgreSQL/SQLite. Transacciones ACID atómicas y bloqueos pesimistas (`SELECT FOR UPDATE`) para prevenir estados de carrera y duplicidad de saldos.

## 🛡️ Controles de Seguridad Principales

*   **Autenticación y 2FA:** Flujo en dos pasos (Credenciales + TOTP) con JWT firmado criptográficamente en cookies `HttpOnly`, `Secure`, `SameSite=Strict`.
*   **Robustez de Claves:** Validación estricta por Regex (mínimo 8 caracteres, 1 mayúscula, 1 minúscula, 1 número, 1 carácter especial) y hashing forzado con Argon2id/bcrypt.
*   **RBAC (Control de Acceso Basado en Roles):** Roles estrictos: `Socio`, `Cajero`, `Administrador`, `Auditor`. Middlewares de autorización obligatorios.
*   **Integridad Criptográfica de Auditoría:** Libro de eventos inmutable (SHA-256 encadenado):
    $$\text{Hash} = \text{SHA256}(id\_log + timestamp + id\_usuario + tipo\_evento + detalle + hash\_anterior)$$
*   **Defensa API:** Rate-limiting y sanitización contra inyecciones y vulnerabilidades del OWASP Top 10.

## 📂 Estructura de Directorios

```text
CORE-SECURE-3L/
├── core-api-tier2/          # Capa de Lógica (Node.js/TypeScript)
│   ├── src/
│   │   ├── controllers/     # Orquestadores (Auth, Transacciones, Config)
│   │   ├── services/        # Lógica de Negocio (Ledger SHA-256, MFA, Core Bancario)
│   │   ├── middlewares/     # Seguridad (RBAC, Rate-Limit, Zod Validation, Idempotencia)
│   │   ├── schemas/         # Validación de Campos Obligatorios (Zod)
│   │   └── database/        # Pool de conexiones y Configuración
│   └── .env.production      # Archivo Maestro de Secretos
├── core-web-tier1/          # Capa de Presentación (React.js)
│   ├── src/
│   │   ├── components/      # UI (Formulario Registro, Panel Cajero, Comprobante QR)
│   │   ├── hooks/           # Lógica de cliente (Auth, Validación Cédula Módulo 10)
│   │   ├── context/         # SecurityContext (Manejo de Sesión y Roles)
│   │   └── api/             # Axios con interceptores de seguridad TLS 1.3
└── core-db-tier3/           # Capa de Datos (PostgreSQL)
    ├── schema.sql           # Estructura de Tablas, RLS y Constraints
    └── genesis_data.sql     # Roles, Parámetros Dinámicos y Usuario Maestro
```
