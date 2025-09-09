USE logisend3;

START TRANSACTION;

-- === CATÁLOGOS DE SERVICIO / ESTADOS / VEHÍCULOS ===
INSERT INTO tipo_servicio (codigo, nombre, sla_horas) VALUES
 ('EXPRESS','Entrega rápida',24),
 ('ECONOMY','Entrega estándar',72),
 ('SAME_DAY','Mismo día',12);

INSERT INTO estado_envio (codigo, nombre, es_final) VALUES
 ('CREADO','Creado',0),
 ('EN_TRANSITO','En tránsito',0),
 ('EN_REPARTO','En reparto',0),
 ('ENTREGADO','Entregado',1),
 ('INCIDENCIA','Incidencia',0),
 ('CANCELADO','Cancelado',1);

INSERT INTO tipo_vehiculo (codigo, nombre) VALUES
 ('MOTO','Motocicleta'),
 ('VAN','Van'),
 ('CAMION','Camión');

-- === CARGOS / CATEGORÍAS DE PRODUCTO ===
INSERT INTO cargo (codigo, nombre) VALUES
 ('OPERADOR_LOG','Operador logístico'),
 ('CONDUCTOR','Conductor'),
 ('GERENTE','Gerente');

INSERT INTO categoria_producto (nombre) VALUES
 ('Electrónica'), ('Moda'), ('Hogar');

-- === ROLES / PERMISOS / ASIGNACIONES ===
INSERT INTO rol (codigo, nombre) VALUES
 ('ADMIN','Administrador'),
 ('OPERADOR','Operador'),
 ('CLIENTE','Cliente');

INSERT INTO permiso (codigo, nombre) VALUES
 ('ENVIO_CREATE','Crear envíos'),
 ('ENVIO_VIEW','Ver envíos'),
 ('INV_VIEW','Ver inventario'),
 ('FAC_CREATE','Crear factura'),
 ('FAC_VIEW','Ver factura');

-- Admin: todo
INSERT INTO rol_permiso (rol_id, permiso_id)
SELECT r.id, p.id FROM rol r CROSS JOIN permiso p WHERE r.codigo='ADMIN';

-- Operador: ver/crear envío, ver inventario
INSERT INTO rol_permiso (rol_id, permiso_id)
SELECT r.id, p.id FROM rol r
JOIN permiso p ON p.codigo IN ('ENVIO_CREATE','ENVIO_VIEW','INV_VIEW')
WHERE r.codigo='OPERADOR';

-- Cliente: ver envío y factura
INSERT INTO rol_permiso (rol_id, permiso_id)
SELECT r.id, p.id FROM rol r
JOIN permiso p ON p.codigo IN ('ENVIO_VIEW','FAC_VIEW')
WHERE r.codigo='CLIENTE';

COMMIT;
