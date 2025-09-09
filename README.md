# LogiSend3 - Base de Datos Logística

Sistema completo de base de datos MySQL/MariaDB para gestión logística y envíos.

## 📋 Descripción

LogiSend3 es un esquema de base de datos robusto diseñado para operaciones logísticas que incluye:

- **Gestión de envíos** con rastreo GPS en tiempo real
- **Administración de flota** (vehículos, conductores, rutas)
- **Control de inventario** multi-bodega
- **Facturación y pagos** integrados
- **Sistema de usuarios y roles** granular
- **KPIs y reportes** analíticos predefinidos

## 🏗️ Arquitectura

### Módulos del Sistema
1. **Organización** - Sucursales y bodegas
2. **Personas & Seguridad** - Clientes, empleados, usuarios, roles
3. **Logística** - Envíos, rastreo GPS, estados
4. **Flota** - Vehículos, conductores, viajes, rutas
5. **Inventarios** - Productos, stock, movimientos
6. **Facturación** - Facturas, detalles, pagos

### Características Técnicas
- **29 tablas** relacionales optimizadas
- **Motor InnoDB** con charset utf8mb4
- **Foreign Keys** con cascadas controladas
- **Índices** optimizados para consultas frecuentes
- **Triggers** para auditoría automática

## 🚀 Uso Rápido

### Requisitos
- MySQL 8.0+ o MariaDB 10.4+
- Charset: `utf8mb4_unicode_ci`

### Instalación
```sql
-- Crear base de datos
mysql -u root -p < database.sql

-- Cargar datos de ejemplo (opcional)
mysql -u root -p logisend3 < "SEED DATA/00_seed_catalogos_roles.sql"
-- ... continuar con archivos numerados
```

## 📁 Estructura del Proyecto

```
├── database.sql                    # Esquema principal de la base de datos
├── dbml_diagram.txt                # Diagrama DBML para visualización
├── DUMP/                          # Respaldos de la base de datos
│   └── dump-logisend3-202509090043.sql
├── SEED DATA/                     # Datos de ejemplo ordenados
│   ├── 00_seed_catalogos_roles.sql
│   ├── 01_organizacion.sql
│   ├── 02_personas_y_usuarios.sql
│   └── ... (archivos numerados)
└── QUERYS - KPIS/                 # Consultas para reportes y KPIs
    ├── KPIS 1.sql                # Métricas operacionales
    ├── KPIS 2.sql                # Métricas financieras
    └── comprobate_data.sql       # Validación de datos
```

## 📊 KPIs Incluidos

El directorio `QUERYS - KPIS/` contiene consultas para:

**KPIs Operacionales:**
- Volumen de envíos por día/período
- Distribución por estados y tipos de servicio
- OTD (On-Time Delivery) y SLA
- Eficiencia de conductores y rutas
- Utilización de flota

**KPIs Financieros:**
- Ingresos por período y cliente
- Análisis de facturación y pagos
- Márgenes por tipo de servicio
- Control de cuentas por cobrar

**Validación de Datos:**
- `comprobate_data.sql` - Verificaciones de integridad

## 🔧 Detalles Técnicos

### Entidades Principales
- **envio** - Registro central de envíos con rastreo
- **seguimiento_evento** - GPS tracking en tiempo real  
- **viaje** / **viaje_parada** - Gestión de rutas optimizadas
- **inventario** / **movimiento_inventario** - Control de stock
- **factura** / **pago** - Ciclo de facturación completo

### Relaciones Clave
- Cliente → Envío → Tracking → Entrega
- Producto → Inventario → Movimientos → Stock
- Vehículo → Conductor → Viaje → Paradas
- Envío → Factura → Pagos → Conciliación

### Optimizaciones
- Índices en columnas de búsqueda frecuente
- Particionado por fechas para escalabilidad
- Constraints para integridad referencial
- Campos de auditoría automática

## � Casos de Uso

### Flujos Principales
1. **Gestión de Envíos**: Creación → Asignación → Tracking → Entrega
2. **Control de Inventario**: Ingreso → Movimientos → Consulta de stock
3. **Operación de Flota**: Planificación → Asignación → Seguimiento de rutas
4. **Facturación**: Generación automática → Detalle → Gestión de pagos

### Integraciones Posibles
- APIs REST para aplicaciones móviles
- Webhooks para notificaciones en tiempo real
- Conectores para sistemas ERP/WMS
- Dashboards de BI para análisis ejecutivo

---

🗂️ **Estructura del proyecto lista para GitHub** - Esquema completo de base de datos logística con datos de ejemplo y consultas KPI predefinidas.
