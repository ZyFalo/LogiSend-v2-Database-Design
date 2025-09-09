-- =============================================
-- LogiSend3 - Esquema simplificado (orden corregido)
-- MariaDB 10.4+ / MySQL 8.0+  (InnoDB, utf8mb4)
-- =============================================

SET FOREIGN_KEY_CHECKS = 0;
DROP DATABASE IF EXISTS logisend3;
SET FOREIGN_KEY_CHECKS = 1;

CREATE DATABASE IF NOT EXISTS logisend3
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;
USE logisend3;

-- ========= ORGANIZACIÓN =========
CREATE TABLE sucursal (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  codigo VARCHAR(20) NOT NULL,
  nombre VARCHAR(120) NOT NULL,
  ciudad VARCHAR(120),
  direccion VARCHAR(200),
  activo TINYINT(1) NOT NULL DEFAULT 1,
  creado_en DATETIME DEFAULT CURRENT_TIMESTAMP,
  actualizado_en DATETIME DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_sucursal_codigo (codigo)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE bodega (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  sucursal_id BIGINT UNSIGNED NOT NULL,
  codigo VARCHAR(20) NOT NULL,
  nombre VARCHAR(120) NOT NULL,
  direccion VARCHAR(200),
  activo TINYINT(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (id),
  UNIQUE KEY uq_bodega_sucursal_codigo (sucursal_id, codigo),
  KEY fk_bodega_sucursal (sucursal_id),
  CONSTRAINT fk_bodega_sucursal
    FOREIGN KEY (sucursal_id) REFERENCES sucursal(id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ========= PERSONAS & SEGURIDAD =========
CREATE TABLE cliente (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  tipo VARCHAR(10),
  nombre VARCHAR(160),
  apellido VARCHAR(160),
  razon_social VARCHAR(200),
  documento VARCHAR(40),
  email VARCHAR(160),
  telefono VARCHAR(40),
  activo TINYINT(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (id),
  UNIQUE KEY uq_cliente_documento (documento)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE empleado (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  sucursal_id BIGINT UNSIGNED NULL,
  nombres VARCHAR(160) NOT NULL,
  apellidos VARCHAR(160) NOT NULL,
  email VARCHAR(160),
  telefono VARCHAR(40),
  activo TINYINT(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (id),
  KEY fk_empleado_sucursal (sucursal_id),
  CONSTRAINT fk_empleado_sucursal
    FOREIGN KEY (sucursal_id) REFERENCES sucursal(id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE cargo (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  codigo VARCHAR(20) NOT NULL,
  nombre VARCHAR(120) NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_cargo_codigo (codigo)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE contrato_empleado (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  empleado_id BIGINT UNSIGNED NOT NULL,
  cargo_id BIGINT UNSIGNED NULL,
  vigente_desde DATE NOT NULL,
  vigente_hasta DATE NULL,
  salario DECIMAL(12,2),
  PRIMARY KEY (id),
  UNIQUE KEY uq_contrato_empleado (empleado_id, vigente_desde),
  KEY fk_contrato_empleado (empleado_id),
  KEY fk_contrato_cargo (cargo_id),
  CONSTRAINT fk_contrato_empleado
    FOREIGN KEY (empleado_id) REFERENCES empleado(id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_contrato_cargo
    FOREIGN KEY (cargo_id) REFERENCES cargo(id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE usuario (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  empleado_id BIGINT UNSIGNED NULL,
  cliente_id BIGINT UNSIGNED NULL,
  username VARCHAR(60) NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  activo TINYINT(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (id),
  UNIQUE KEY uq_usuario_username (username),
  KEY fk_usuario_empleado (empleado_id),
  KEY fk_usuario_cliente (cliente_id),
  CONSTRAINT fk_usuario_empleado
    FOREIGN KEY (empleado_id) REFERENCES empleado(id)
    ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT fk_usuario_cliente
    FOREIGN KEY (cliente_id) REFERENCES cliente(id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE rol (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  codigo VARCHAR(40) NOT NULL,
  nombre VARCHAR(120) NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_rol_codigo (codigo)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE permiso (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  codigo VARCHAR(80) NOT NULL,
  nombre VARCHAR(160) NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_permiso_codigo (codigo)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE rol_permiso (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  rol_id BIGINT UNSIGNED NOT NULL,
  permiso_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_rol_permiso (rol_id, permiso_id),
  KEY fk_rp_rol (rol_id),
  KEY fk_rp_permiso (permiso_id),
  CONSTRAINT fk_rp_rol
    FOREIGN KEY (rol_id) REFERENCES rol(id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_rp_permiso
    FOREIGN KEY (permiso_id) REFERENCES permiso(id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE usuario_rol (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  usuario_id BIGINT UNSIGNED NOT NULL,
  rol_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_usuario_rol (usuario_id, rol_id),
  KEY fk_ur_usuario (usuario_id),
  KEY fk_ur_rol (rol_id),
  CONSTRAINT fk_ur_usuario
    FOREIGN KEY (usuario_id) REFERENCES usuario(id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_ur_rol
    FOREIGN KEY (rol_id) REFERENCES rol(id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ========= CATÁLOGOS =========
CREATE TABLE tipo_servicio (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  codigo VARCHAR(20) NOT NULL,
  nombre VARCHAR(120) NOT NULL,
  sla_horas INT,
  PRIMARY KEY (id),
  UNIQUE KEY uq_tipo_servicio_codigo (codigo)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE estado_envio (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  codigo VARCHAR(20) NOT NULL,
  nombre VARCHAR(120) NOT NULL,
  es_final TINYINT(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (id),
  UNIQUE KEY uq_estado_envio_codigo (codigo)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ========= *** PRODUCTOS ADELANTADOS *** =========
CREATE TABLE categoria_producto (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  nombre VARCHAR(120) NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_categoria_producto_nombre (nombre)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE producto (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  sku VARCHAR(40),
  nombre VARCHAR(160),
  categoria_id INT UNSIGNED NULL,
  peso_kg DECIMAL(10,3),
  volumen_m3 DECIMAL(10,4),
  valor DECIMAL(14,2),
  PRIMARY KEY (id),
  UNIQUE KEY uq_producto_sku (sku),
  KEY fk_producto_categoria (categoria_id),
  CONSTRAINT fk_producto_categoria
    FOREIGN KEY (categoria_id) REFERENCES categoria_producto(id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ========= LOGÍSTICA (envíos) =========
CREATE TABLE envio (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  codigo_rastreo VARCHAR(30) NOT NULL,
  cliente_remitente_id BIGINT UNSIGNED NOT NULL,
  cliente_destinatario_id BIGINT UNSIGNED NULL,
  origen_bodega_id BIGINT UNSIGNED NULL,
  destino_bodega_id BIGINT UNSIGNED NULL,
  tipo_servicio_id INT UNSIGNED NOT NULL,
  estado_actual_id INT UNSIGNED NOT NULL,
  piezas INT NOT NULL DEFAULT 1,
  peso_kg DECIMAL(10,3) NOT NULL,
  volumen_m3 DECIMAL(10,4),
  valor_declarado DECIMAL(14,2),
  cobro_contraentrega DECIMAL(14,2),
  fecha_creacion DATETIME DEFAULT CURRENT_TIMESTAMP,
  fecha_compromiso DATETIME NULL,
  fecha_entrega_real DATETIME NULL,
  obs VARCHAR(500),
  PRIMARY KEY (id),
  UNIQUE KEY uq_envio_codigo_rastreo (codigo_rastreo),
  KEY idx_envio_estado (estado_actual_id),
  KEY idx_envio_origen_fecha (origen_bodega_id, fecha_creacion),
  KEY idx_envio_destino_fecha (destino_bodega_id, fecha_creacion),
  KEY fk_envio_remitente (cliente_remitente_id),
  KEY fk_envio_destinatario (cliente_destinatario_id),
  KEY fk_envio_origen (origen_bodega_id),
  KEY fk_envio_destino (destino_bodega_id),
  KEY fk_envio_tipo_servicio (tipo_servicio_id),
  CONSTRAINT fk_envio_remitente
    FOREIGN KEY (cliente_remitente_id) REFERENCES cliente(id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_envio_destinatario
    FOREIGN KEY (cliente_destinatario_id) REFERENCES cliente(id)
    ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT fk_envio_origen
    FOREIGN KEY (origen_bodega_id) REFERENCES bodega(id)
    ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT fk_envio_destino
    FOREIGN KEY (destino_bodega_id) REFERENCES bodega(id)
    ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT fk_envio_tipo_servicio
    FOREIGN KEY (tipo_servicio_id) REFERENCES tipo_servicio(id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_envio_estado_actual
    FOREIGN KEY (estado_actual_id) REFERENCES estado_envio(id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- (Ahora sí) depende de envio y producto, que ya existen
CREATE TABLE envio_item (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  envio_id BIGINT UNSIGNED NOT NULL,
  producto_id BIGINT UNSIGNED NULL,
  descripcion VARCHAR(200),
  peso_kg DECIMAL(10,3),
  alto_cm INT,
  ancho_cm INT,
  largo_cm INT,
  cantidad INT NOT NULL DEFAULT 1,
  PRIMARY KEY (id),
  KEY fk_ei_envio (envio_id),
  KEY fk_ei_producto (producto_id),
  CONSTRAINT fk_ei_envio
    FOREIGN KEY (envio_id) REFERENCES envio(id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_ei_producto
    FOREIGN KEY (producto_id) REFERENCES producto(id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE envio_estado_historial (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  envio_id BIGINT UNSIGNED NOT NULL,
  estado_id INT UNSIGNED NOT NULL,
  usuario_id BIGINT UNSIGNED NULL,
  fecha DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  comentario VARCHAR(400),
  PRIMARY KEY (id),
  KEY idx_hist_envio_fecha (envio_id, fecha),
  KEY fk_eh_envio (envio_id),
  KEY fk_eh_estado (estado_id),
  KEY fk_eh_usuario (usuario_id),
  CONSTRAINT fk_eh_envio
    FOREIGN KEY (envio_id) REFERENCES envio(id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_eh_estado
    FOREIGN KEY (estado_id) REFERENCES estado_envio(id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_eh_usuario
    FOREIGN KEY (usuario_id) REFERENCES usuario(id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE seguimiento_evento (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  envio_id BIGINT UNSIGNED NOT NULL,
  fecha DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  lat DECIMAL(9,6),
  lon DECIMAL(9,6),
  precision_m INT,
  velocidad_kmh DECIMAL(8,2),
  fuente VARCHAR(20),
  comentario VARCHAR(200),
  PRIMARY KEY (id),
  KEY idx_seguimiento_envio_fecha (envio_id, fecha),
  KEY fk_se_envio (envio_id),
  CONSTRAINT fk_se_envio
    FOREIGN KEY (envio_id) REFERENCES envio(id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ========= FLOTA & VIAJES =========
CREATE TABLE tipo_vehiculo (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  codigo VARCHAR(20) NOT NULL,
  nombre VARCHAR(120) NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_tipo_vehiculo_codigo (codigo)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE vehiculo (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  tipo_vehiculo_id INT UNSIGNED NULL,
  placa VARCHAR(15) NOT NULL,
  capacidad_kg DECIMAL(10,2),
  volumen_m3 DECIMAL(10,2),
  activo TINYINT(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (id),
  UNIQUE KEY uq_vehiculo_placa (placa),
  KEY fk_vehiculo_tipo (tipo_vehiculo_id),
  CONSTRAINT fk_vehiculo_tipo
    FOREIGN KEY (tipo_vehiculo_id) REFERENCES tipo_vehiculo(id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE vehiculo_conductor (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  vehiculo_id BIGINT UNSIGNED NOT NULL,
  empleado_id BIGINT UNSIGNED NOT NULL,
  vigente_desde DATE NOT NULL,
  vigente_hasta DATE NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_vehiculo_conductor (vehiculo_id, vigente_desde),
  KEY fk_vc_vehiculo (vehiculo_id),
  KEY fk_vc_empleado (empleado_id),
  CONSTRAINT fk_vc_vehiculo
    FOREIGN KEY (vehiculo_id) REFERENCES vehiculo(id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_vc_empleado
    FOREIGN KEY (empleado_id) REFERENCES empleado(id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE viaje (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  vehiculo_id BIGINT UNSIGNED NULL,
  conductor_id BIGINT UNSIGNED NULL,
  fecha_inicio DATETIME,
  fecha_fin_estimada DATETIME,
  fecha_fin_real DATETIME,
  estado VARCHAR(20),
  obs VARCHAR(300),
  PRIMARY KEY (id),
  KEY idx_viaje_vehiculo_inicio (vehiculo_id, fecha_inicio),
  KEY fk_viaje_vehiculo (vehiculo_id),
  KEY fk_viaje_conductor (conductor_id),
  CONSTRAINT fk_viaje_vehiculo
    FOREIGN KEY (vehiculo_id) REFERENCES vehiculo(id)
    ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT fk_viaje_conductor
    FOREIGN KEY (conductor_id) REFERENCES empleado(id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE viaje_parada (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  viaje_id BIGINT UNSIGNED NOT NULL,
  orden INT NOT NULL,
  tipo VARCHAR(20),
  bodega_id BIGINT UNSIGNED NULL,
  envio_id BIGINT UNSIGNED NULL,
  fecha DATETIME,
  comentario VARCHAR(300),
  PRIMARY KEY (id),
  UNIQUE KEY uq_viaje_parada_orden (viaje_id, orden),
  KEY fk_vp_viaje (viaje_id),
  KEY fk_vp_bodega (bodega_id),
  KEY fk_vp_envio (envio_id),
  CONSTRAINT fk_vp_viaje
    FOREIGN KEY (viaje_id) REFERENCES viaje(id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_vp_bodega
    FOREIGN KEY (bodega_id) REFERENCES bodega(id)
    ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT fk_vp_envio
    FOREIGN KEY (envio_id) REFERENCES envio(id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ========= INVENTARIOS =========
CREATE TABLE inventario (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  bodega_id BIGINT UNSIGNED NOT NULL,
  producto_id BIGINT UNSIGNED NOT NULL,
  stock_teorico INT NOT NULL DEFAULT 0,
  PRIMARY KEY (id),
  UNIQUE KEY uq_inventario_bodega_producto (bodega_id, producto_id),
  KEY fk_inventario_bodega (bodega_id),
  KEY fk_inventario_producto (producto_id),
  CONSTRAINT fk_inventario_bodega
    FOREIGN KEY (bodega_id) REFERENCES bodega(id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_inventario_producto
    FOREIGN KEY (producto_id) REFERENCES producto(id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE movimiento_inventario (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  bodega_id BIGINT UNSIGNED NOT NULL,
  producto_id BIGINT UNSIGNED NOT NULL,
  tipo VARCHAR(20),
  cantidad INT NOT NULL,
  referencia VARCHAR(60),
  fecha DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  usuario_id BIGINT UNSIGNED NULL,
  PRIMARY KEY (id),
  KEY idx_mov_inv_bod_prod_fecha (bodega_id, producto_id, fecha),
  KEY fk_mi_bodega (bodega_id),
  KEY fk_mi_producto (producto_id),
  KEY fk_mi_usuario (usuario_id),
  CONSTRAINT fk_mi_bodega
    FOREIGN KEY (bodega_id) REFERENCES bodega(id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_mi_producto
    FOREIGN KEY (producto_id) REFERENCES producto(id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_mi_usuario
    FOREIGN KEY (usuario_id) REFERENCES usuario(id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ========= FACTURACIÓN =========
CREATE TABLE factura (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  cliente_id BIGINT UNSIGNED NOT NULL,
  numero VARCHAR(30) NOT NULL,
  fecha_emision DATE NOT NULL,
  estado VARCHAR(20),
  subtotal DECIMAL(14,2) NOT NULL DEFAULT 0,
  impuestos DECIMAL(14,2) NOT NULL DEFAULT 0,
  total DECIMAL(14,2) NOT NULL DEFAULT 0,
  PRIMARY KEY (id),
  UNIQUE KEY uq_factura_numero (numero),
  KEY fk_factura_cliente (cliente_id),
  CONSTRAINT fk_factura_cliente
    FOREIGN KEY (cliente_id) REFERENCES cliente(id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE factura_detalle (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  factura_id BIGINT UNSIGNED NOT NULL,
  envio_id BIGINT UNSIGNED NULL,
  concepto VARCHAR(160) NOT NULL,
  cantidad INT NOT NULL DEFAULT 1,
  precio_unitario DECIMAL(14,2) NOT NULL,
  total DECIMAL(14,2) NOT NULL,
  PRIMARY KEY (id),
  KEY fk_fd_factura (factura_id),
  KEY fk_fd_envio (envio_id),
  CONSTRAINT fk_fd_factura
    FOREIGN KEY (factura_id) REFERENCES factura(id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_fd_envio
    FOREIGN KEY (envio_id) REFERENCES envio(id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE pago (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  factura_id BIGINT UNSIGNED NOT NULL,
  fecha DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  metodo VARCHAR(20),
  monto DECIMAL(14,2) NOT NULL,
  referencia VARCHAR(80),
  PRIMARY KEY (id),
  KEY fk_pago_factura (factura_id),
  CONSTRAINT fk_pago_factura
    FOREIGN KEY (factura_id) REFERENCES factura(id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
