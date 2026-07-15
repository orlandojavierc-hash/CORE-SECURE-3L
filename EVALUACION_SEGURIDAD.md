# Evaluación Experta de Seguridad (CIA Triad)
## Sistema Core Bancario - CORE-SECURE 3L

Este documento certifica y evalúa técnicamente la implementación de los principios de seguridad de la información (**Confidencialidad, Integridad y Disponibilidad**) en la arquitectura de tres capas de **CORE-SECURE 3L**.

---

## 🔐 1. Confidencialidad (Confidentiality)
*Garantiza que la información financiera y de socios solo sea accesible por las personas autorizadas.*

| Requisito de Seguridad | Implementación Técnica en CORE-SECURE 3L | Nivel de Madurez |
| :--- | :--- | :---: |
| **Autenticación Robusta** | Autenticación de doble factor obligatoria (**TOTP**) utilizando `otplib` para la generación de tokens basados en tiempo. Política estricta de expiración de contraseñas (`ultimo_cambio_clave` contrastado con el parámetro dinámico `DIAS_EXPIRACION_CLAVE`) y bloqueo automático por intentos fallidos (`MAX_INTENTOS_LOGIN`) contra fuerza bruta. | **Alto** |
| **Autorización Basada en Roles (RBAC)** | Middleware en Express (`requireRole`) que valida estrictamente los alcances por Rol ID (Socio, Cajero, Admin, Auditor) antes de procesar cualquier endpoint del backend. | **Alto** |
| **Aislamiento Multitenant (RLS)** | **Row Level Security (RLS)** nativa en PostgreSQL 15+. La API inyecta el contexto de sesión (`app.current_user_id` y `app.current_user_role`) directamente en cada transacción. Esto asegura que un `Socio` no pueda consultar cuentas, saldos o transacciones ajenas, aun si realiza inyección de parámetros en los endpoints. | **Crítico / Militar** |
| **Cifrado de Datos** | Contraseñas cifradas con el algoritmo de derivación de claves **Bcrypt** utilizando un factor de costo robusto (Work Factor 12). Cifrado de secretos TOTP en la base de datos utilizando la extensión nativa `pgcrypto`. | **Alto** |
| **Canal Seguro (HTTPS)** | Sesiones basadas en cookies HTTP protegidas con los modificadores `Secure`, `HttpOnly` y `SameSite=Strict`, impidiendo el robo de tokens de sesión mediante scripts maliciosos (XSS) o solicitudes cruzadas falsificadas (CSRF). Manual que impone redirección forzada SSL/TLS en Nginx (Puerto 443). | **Alto** |

---

## 🛡️ 2. Integridad (Integrity)
*Asegura que los registros financieros e históricos permanezcan correctos y no puedan ser alterados de forma no autorizada.*

| Requisito de Seguridad | Implementación Técnica en CORE-SECURE 3L | Nivel de Madurez |
| :--- | :--- | :---: |
| **Validación de Datos** | Esquemas **Zod** rígidos en el cliente y el servidor que validan tipos de datos, montos mínimos de operación (no negativos) y validación algorítmica (Módulo 10) de la cédula ecuatoriana del socio. | **Alto** |
| **Transacciones ACID** | Gestión de transacciones mediante bloques `BEGIN ... COMMIT ... ROLLBACK`. Si ocurre un fallo en cualquier etapa del proceso transaccional (ejemplo: caída de red durante el descuento de saldo), PostgreSQL revierte los cambios para evitar saldos huérfanos. | **Alto** |
| **Control de Concurrencia** | Bloqueo pesimista mediante la cláusula **`SELECT FOR UPDATE`** en cuentas de origen y destino. Esto previene condiciones de carrera (*Race Conditions / Double-Spending*) en retiros o transferencias concurrentes. | **Alto** |
| **Auditoría Forense Criptográfica** | **Ledger de Auditoría Inmutable** enlazado mediante hashes **SHA-256**. Cada operación crítica genera un registro cuyo hash actual depende del contenido y del hash del bloque anterior. | **Máximo / Forense** |
| **Detección de Alteraciones** | Endpoint de integridad del Core (`GET /system/status`) que permite recalcular en caliente toda la cadena del Ledger. Si un administrador con acceso root a la base de datos altera manualmente un saldo histórico o una transacción, el hash se rompe y el sistema alerta el compromiso del Ledger. | **Máximo** |

---

## ⚡ 3. Disponibilidad (Availability)
*Asegura que los servicios del Core Bancario estén operativos y accesibles cuando los cajeros y socios lo requieran.*

Dado que la disponibilidad depende del entorno físico, de red y de hosting, el diseño de la aplicación facilita la tolerancia a fallos mediante las siguientes directrices operativas documentadas:

```mermaid
graph LR
    User[Cliente Web] -->|Balanceador de Cargas| Nginx[Servidor Nginx]
    Nginx -->|API Stateless Node 1| Node1[Backend Server A]
    Nginx -->|API Stateless Node 2| Node2[Backend Server B]
    Node1 -->|Replicacion Primaria| DB1[(PostgreSQL Master)]
    Node2 -->|Replicacion Primaria| DB1
    DB1 -.->|Replica de Lectura/Backup| DB2[(PostgreSQL Standby)]
```

### 1. Tolerancia a Fallos en Software (Manejador de Procesos)
*   **Implementación:** Uso de **PM2** en el backend.
*   **Detalle:** Si ocurre una excepción inesperada no capturada (ej. desbordamiento de memoria temporal), PM2 detecta la caída y levanta la instancia del servidor backend en milisegundos, minimizando el tiempo de inactividad de los cajeros.

### 2. Arquitectura de Sesiones Stateless (Escalabilidad Horizontal)
*   **Implementación:** Tokens de sesión firmados criptográficamente (JWT) y cookies HttpOnly.
*   **Detalle:** El backend no mantiene sesiones en memoria local (*Stateless*). Esto permite colocar múltiples servidores backend detrás de un balanceador de carga Nginx. Si un servidor se cae, el usuario puede continuar operando en otro servidor sin perder su sesión de autenticación.

### 3. Redundancia de Base de Datos y Backups (Capa de Datos)
*   **Recomendación en Despliegue:**
    1.  **Réplicas Read-Only:** Configurar PostgreSQL con un nodo principal de escritura y un nodo secundario de lectura (*Hot Standby*) para soportar consultas pesadas de auditoría sin degradar el rendimiento de la ventanilla de caja.
    2.  **Point-in-Time Recovery (PITR):** Habilitar el guardado automático de logs de transacciones (*Write-Ahead Logs - WAL*) en almacenamiento externo frío (como AWS S3) para permitir la reconstrucción exacta del estado de la base de datos ante desastres físicos.
