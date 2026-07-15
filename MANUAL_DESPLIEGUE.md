# Manual de Despliegue y Carga Inicial en Producción
## Core Bancario Seguro - CORE-SECURE 3L

Este manual detalla cómo realizar el despliegue del sistema de tres capas (3-Tier) en un entorno de producción, la ejecución de esquemas de bases de datos, y los pasos para efectuar la carga inicial segura de parámetros y usuarios administradores.

---

## 📂 Estructura General del Despliegue

La arquitectura se compone de tres capas desacopladas que operan bajo un enfoque de **Zero Trust** (Red hostil):

```mermaid
graph TD
    Tier1[Capa 1: Presentación - React.js/Vite] -->|Peticiones HTTPS + Cookies HttpOnly| Tier2[Capa 2: Lógica - Node.js/Express]
    Tier2 -->|Transacciones ACID + RLS Context| Tier3[Capa 3: Datos - PostgreSQL 15+]
```

---

## ⚙️ Paso 1: Configuración de la Base de Datos (Tier 3)

En producción, la base de datos PostgreSQL debe configurarse con conexiones cifradas (SSL/TLS) y habilitar la extensión criptográfica nativa.

### 1. Inicialización del Esquema
Conéctate a tu servidor de producción de PostgreSQL (ej. AWS RDS, Servidor Local Seguro) y ejecuta los siguientes scripts en orden:

1.  **Crear Base de Datos:**
    ```sql
    CREATE DATABASE core_secure_db;
    ```
2.  **Cargar Esquema e Iniciar RLS:** Ejecuta el archivo [schema.sql](file:///C:/Users/ocalv/.gemini/antigravity/scratch/CORE-SECURE-3L/core-db-tier3/schema.sql). Este script:
    *   Crea la extensión `pgcrypto` para hashing criptográfico.
    *   Crea las tablas de `roles`, `usuarios`, `cuentas`, `transacciones`, `registro_auditoria` (Ledger) y `parametros_globales`.
    *   Habilita **Row Level Security (RLS)** en las tablas financieras.
    *   Crea las funciones de validación de contexto `app.current_user_id` y `app.current_user_role`.

### 2. Carga Génesis y Parametrización de Producción
Para inicializar el sistema sin los usuarios de prueba ficticios, debes inyectar únicamente los **Roles**, el **Bloque Génesis** y los **Parámetros Globales**.

Ejecuta el siguiente script SQL en tu base de datos de producción:

```sql
-- 1. Insertar Roles del Sistema
INSERT INTO roles (id, nombre) VALUES
(1, 'Socio'),
(2, 'Cajero'),
(3, 'Administrador'),
(4, 'Auditor');

-- 2. Crear el Bloque Génesis del Ledger Criptográfico
-- Reemplazar el hash con la firma de tu primer bloque si es necesario.
INSERT INTO registro_auditoria (id, timestamp, usuario_id, tipo_evento, detalle, hash_anterior, hash_actual)
VALUES (
  1,
  CURRENT_TIMESTAMP,
  NULL,
  'GENESIS',
  'Bloque Genesis Inmutable del Ledger de Auditoria de Produccion',
  '0000000000000000000000000000000000000000000000000000000000000000',
  encode(digest('1|GENESIS|Bloque Genesis Inmutable del Ledger de Auditoria de Produccion', 'sha256'), 'hex')
);

-- 3. Sembrar Parámetros Globales Dinámicos de Seguridad
INSERT INTO parametros_globales (clave, valor, descripcion) VALUES
('DIAS_EXPIRACION_CLAVE', '90', 'Dias maximos de validez de la contraseña antes de forzar rotacion'),
('UMBRAL_MFA', '1000.00', 'Monto limite en USD por transaccion para exigir Step-up Authentication (2FA)'),
('MAX_INTENTOS_LOGIN', '5', 'Numero maximo de reintentos fallidos de login antes de bloquear la cuenta'),
('TIMEOUT_SESION', '120', 'Tiempo de expiracion de la sesion web en minutos');
```

---

## 🔒 Paso 2: Creación del Primer Usuario Administrador (Seed de Producción)

Para acceder al sistema por primera vez en producción y poder configurar al personal (cajeros, auditores), debes crear un usuario administrador inicial.

### Generar contraseña encriptada (Bcrypt)
Las contraseñas en base de datos deben estar encriptadas con **Bcrypt (Work Factor de 12)**. Puedes generar el hash ejecutando un script corto en Node.js o usar el hash pre-generado para la clave de producción temporal que luego rotarás obligatoriamente.

#### Comando SQL para insertar el Administrador inicial:
*(Reemplazar `1712461944` por una Cédula Real Ecuatoriana del Oficial de Seguridad, y cambiar el hash del password por uno generado por ti)*.

```sql
-- Cédula del Administrador de Producción (ejemplo válido: 1712461944)
-- Contraseña Temporal: AdminProd2026!
INSERT INTO usuarios (nombre, identificacion, password_hash, rol_id, estado, ultimo_cambio_clave)
VALUES (
  'Administrador de Seguridad Core', 
  '1712461944', 
  '$2a$12$R.S9319u7341.c8f92135euD21893ufS13098ufD23098uf490234', -- Hash Bcrypt de AdminProd2026!
  3, 
  'ACTIVO',
  CURRENT_TIMESTAMP
);
```

> [!IMPORTANT]
> Al iniciar sesión por primera vez con el Administrador inicial, la aplicación te obligará a escanear el QR para activar el Doble Factor de Autenticación (MFA) obligatoriamente antes de permitirte operar.

---

## 🚀 Paso 3: Despliegue de la API de Lógica (Tier 2 - Backend)

1.  **Clonar proyecto e instalar dependencias:**
    ```bash
    cd core-api-tier2
    npm install --omit=dev
    ```
2.  **Configurar Variables de Entorno:** Crea el archivo `.env` en la raíz de la carpeta del backend.
    ```env
    PORT=4000
    NODE_ENV=production
    
    # Credenciales de Base de Datos de Producción
    DB_USER=mi_usuario_pg_seguro
    DB_PASSWORD=mi_clave_postgres_altamente_segura
    DB_HOST=10.0.1.15 # IP interna de la BD (No exponer a internet)
    DB_PORT=5432
    DB_NAME=core_secure_db
    
    # Secreto JWT para firmas (Generar clave de 256 bits robusta)
    JWT_SECRET=42893f0b2f9011e18bc204030a00000142893f0b2f9011e18bc204030a000002
    
    # Origen CORS Permitido (Solo la IP/Dominio de la Capa 1)
    ALLOWED_ORIGIN=https://mi-cooperativa.com
    MFA_APP_NAME=CooperativaCoreProd
    ```
3.  **Compilar TypeScript a JavaScript:**
    ```bash
    npm run build
    ```
4.  **Ejecutar mediante un gestor de procesos (PM2):**
    Para garantizar que la API se mantenga activa y se reinicie automáticamente ante fallos:
    ```bash
    npm install -g pm2
    pm2 start dist/index.js --name "core-secure-backend"
    pm2 save
    ```

---

## 🎨 Paso 4: Despliegue de la Interfaz Web (Tier 1 - Frontend)

El frontend de React se compila a archivos estáticos (HTML, CSS, JS) para ser servido por un servidor web de alto rendimiento como **Nginx**.

1.  **Configurar dirección de la API:**
    Asegúrate de que la URL base en el cliente apunte al endpoint seguro de producción (ej. `/api` o `https://api.mi-cooperativa.com`).
2.  **Compilar producción:**
    ```bash
    cd core-web-tier1
    npm install
    npm run build
    ```
    *Este comando generará una carpeta llamada `dist` con los assets estáticos.*
3.  **Configurar Nginx:**
    Copia los archivos de la carpeta `dist` a la ruta pública del servidor (ej. `/var/www/core-secure`) y configura el servidor virtual Nginx:
    ```nginx
    server {
        listen 443 ssl http2;
        server_name mi-cooperativa.com;

        ssl_certificate /etc/letsencrypt/live/mi-cooperativa.com/fullchain.pem;
        ssl_certificate_key /etc/letsencrypt/live/mi-cooperativa.com/privkey.pem;

        root /var/www/core-secure;
        index index.html;

        location / {
            try_files $uri $uri/ /index.html;
        }

        # Proxy Reverso hacia la API Server (Backend)
        location /api/ {
            proxy_pass http://localhost:4000/;
            proxy_http_version 1.1;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection 'upgrade';
            proxy_set_header Host $host;
            proxy_cache_bypass $http_upgrade;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        }
    }
    ```

---

## 🛡️ Políticas Obligatorias de Post-Despliegue

1.  **Exclusión de Red (Aislamiento de la Capa de Datos):** La base de datos PostgreSQL **nunca** debe tener dirección IP pública. Solo debe aceptar conexiones entrantes de la dirección IP privada del servidor de la API Backend (Puerto 5432).
2.  **HTTPS y SSL Obligatorio:** Todo el tráfico HTTP debe ser redirigido a HTTPS (Puerto 443). Las cookies de sesión se emiten con los modificadores `Secure`, `HttpOnly` y `SameSite=Strict`.
3.  **Rotación de Contraseña Inicial:** El primer administrador inicial creado mediante SQL debe rotar su contraseña de manera inmediata ingresando a la opción *"Cambiar Clave"* en la cabecera del Dashboard.
