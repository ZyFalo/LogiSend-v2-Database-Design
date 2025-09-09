/* ============================================================
   LOGISEND3 - KPI Dashboard Queries (MariaDB/MySQL)
   ------------------------------------------------------------
   - Ejecuta en orden. Ajusta el rango de fechas y parámetros.
   - Cada bloque tiene un comentario explicando qué hace.
   ============================================================ */

USE logisend3;

-- ------------------------------------------------------------
-- 0) Parámetros globales (ajusta el rango y umbrales)
-- ------------------------------------------------------------
SET @desde := '2025-09-01';   -- fecha inicio (inclusiva)
SET @hasta := '2025-09-30';   -- fecha fin   (inclusiva, se usa < @hasta+1 día)
SET @lag_horas := 6;          -- "reciente" para tracking (horas)
SET @min_stock := 10;         -- umbral de bajo stock
SET @n_min := 3;              -- repetición de clientes (N envíos)
SET @iva := 0.19;             -- IVA/Impuesto para KPIs financieros (si aplica)

-- IDs de estados usuales (ahorra subconsultas)
SET @id_entregado := (SELECT id FROM estado_envio WHERE codigo='ENTREGADO');

/* ============================================================
   📦 OPERACIONES (ENVÍOS)
   ============================================================ */

-- 1) Volumen de envíos por día (en el período)
SELECT DATE(e.fecha_creacion) AS dia, COUNT(*) AS envios
FROM envio e
WHERE e.fecha_creacion >= @desde AND e.fecha_creacion < DATE_ADD(@hasta, INTERVAL 1 DAY)
GROUP BY dia
ORDER BY dia;

-- 2) Mix por estado actual (en el período)
SELECT est.codigo AS estado, COUNT(*) AS total
FROM envio e
JOIN estado_envio est ON est.id = e.estado_actual_id
WHERE e.fecha_creacion >= @desde AND e.fecha_creacion < DATE_ADD(@hasta, INTERVAL 1 DAY)
GROUP BY est.codigo
ORDER BY total DESC;

-- 3) Mix por tipo de servicio (en el período)
SELECT ts.codigo AS servicio, COUNT(*) AS total
FROM envio e
JOIN tipo_servicio ts ON ts.id = e.tipo_servicio_id
WHERE e.fecha_creacion >= @desde AND e.fecha_creacion < DATE_ADD(@hasta, INTERVAL 1 DAY)
GROUP BY ts.codigo
ORDER BY total DESC;

-- 4) OTD (On-Time Delivery): % de entregados a tiempo (en el período)
SELECT 
  SUM(e.estado_actual_id = @id_entregado) AS entregados,
  SUM(e.estado_actual_id = @id_entregado AND e.fecha_entrega_real <= e.fecha_compromiso) AS entregados_a_tiempo,
  ROUND(
    100 * SUM(e.estado_actual_id = @id_entregado AND e.fecha_entrega_real <= e.fecha_compromiso)
    / NULLIF(SUM(e.estado_actual_id = @id_entregado), 0), 2
  ) AS otd_pct
FROM envio e
WHERE e.fecha_creacion >= @desde AND e.fecha_creacion < DATE_ADD(@hasta, INTERVAL 1 DAY);

-- 5) Tiempo promedio de entrega en horas (solo entregados, en el período)
SELECT 
  ROUND(AVG(TIMESTAMPDIFF(HOUR, e.fecha_creacion, e.fecha_entrega_real)), 2) AS horas_prom
FROM envio e
WHERE e.estado_actual_id = @id_entregado
  AND e.fecha_creacion >= @desde AND e.fecha_creacion < DATE_ADD(@hasta, INTERVAL 1 DAY);

-- 6) Top 10 rutas por volumen (origen → destino, en el período)
SELECT so.codigo AS origen, sd.codigo AS destino, COUNT(*) AS envios
FROM envio e
JOIN bodega bo ON bo.id = e.origen_bodega_id  JOIN sucursal so ON so.id = bo.sucursal_id
JOIN bodega bd ON bd.id = e.destino_bodega_id JOIN sucursal sd ON sd.id = bd.sucursal_id
WHERE e.fecha_creacion >= @desde AND e.fecha_creacion < DATE_ADD(@hasta, INTERVAL 1 DAY)
GROUP BY so.codigo, sd.codigo
ORDER BY envios DESC
LIMIT 10;

-- 7) Piezas y peso promedio por envío (en el período)
SELECT 
  ROUND(AVG(e.piezas), 2) AS piezas_prom,
  ROUND(AVG(e.peso_kg), 3) AS peso_kg_prom
FROM envio e
WHERE e.fecha_creacion >= @desde AND e.fecha_creacion < DATE_ADD(@hasta, INTERVAL 1 DAY);

-- 8) Ítems promedio por envío (en el período)
SELECT ROUND(AVG(x.cant_items), 2) AS items_prom
FROM (
  SELECT envio_id, SUM(cantidad) AS cant_items
  FROM envio_item
  GROUP BY envio_id
) x
JOIN envio e ON e.id = x.envio_id
WHERE e.fecha_creacion >= @desde AND e.fecha_creacion < DATE_ADD(@hasta, INTERVAL 1 DAY);

/* ============================================================
   🛰️ TRACKING
   ============================================================ */

-- 9) Último evento de tracking por envío (en el período)
SELECT e.codigo_rastreo,
       MAX(s.fecha) AS ultima_fecha,
       ROUND(AVG(s.velocidad_kmh), 1) AS vel_prom_kmh
FROM envio e
LEFT JOIN seguimiento_evento s ON s.envio_id = e.id
WHERE e.fecha_creacion >= @desde AND e.fecha_creacion < DATE_ADD(@hasta, INTERVAL 1 DAY)
GROUP BY e.id
ORDER BY ultima_fecha DESC;

-- 10) Envíos sin tracking en las últimas @lag_horas (no entregados)
SELECT e.codigo_rastreo
FROM envio e
LEFT JOIN (
  SELECT envio_id, MAX(fecha) AS last_ts
  FROM seguimiento_evento GROUP BY envio_id
) t ON t.envio_id = e.id
WHERE e.estado_actual_id <> @id_entregado
  AND (t.last_ts IS NULL OR t.last_ts < DATE_SUB(NOW(), INTERVAL @lag_horas HOUR));

/* ============================================================
   🏪 INVENTARIO
   ============================================================ */

-- 11) Valor de inventario por bodega (global)
SELECT s.codigo AS sucursal, b.codigo AS bodega,
       SUM(i.stock_teorico * COALESCE(p.valor, 0)) AS valor_inventario
FROM inventario i
JOIN bodega b ON b.id = i.bodega_id
JOIN sucursal s ON s.id = b.sucursal_id
JOIN producto p ON p.id = i.producto_id
GROUP BY s.codigo, b.codigo
ORDER BY valor_inventario DESC;

-- 12) Top 20 productos por valor de inventario (global)
SELECT p.sku, p.nombre, SUM(i.stock_teorico) AS stock, 
       SUM(i.stock_teorico * COALESCE(p.valor, 0)) AS valor_total
FROM inventario i
JOIN producto p ON p.id = i.producto_id
GROUP BY p.id
ORDER BY valor_total DESC
LIMIT 20;

-- 13) Alertas de bajo stock (global, umbral @min_stock)
SELECT s.codigo AS sucursal, b.codigo AS bodega, p.sku, p.nombre, i.stock_teorico
FROM inventario i
JOIN bodega b ON b.id = i.bodega_id
JOIN sucursal s ON s.id = b.sucursal_id
JOIN producto p ON p.id = i.producto_id
WHERE i.stock_teorico < @min_stock
ORDER BY i.stock_teorico ASC;

-- 14) Movimientos por tipo en el período
SELECT tipo, COUNT(*) AS cant_movs, SUM(cantidad) AS unidades
FROM movimiento_inventario
WHERE fecha >= @desde AND fecha < DATE_ADD(@hasta, INTERVAL 1 DAY)
GROUP BY tipo;

/* ============================================================
   🚛 FLOTA
   ============================================================ */

-- 15) Utilización: viajes por vehículo (en el período)
SELECT v.placa, COUNT(*) AS viajes
FROM viaje vg
JOIN vehiculo v ON v.id = vg.vehiculo_id
WHERE vg.fecha_inicio >= @desde AND vg.fecha_inicio < DATE_ADD(@hasta, INTERVAL 1 DAY)
GROUP BY v.placa
ORDER BY viajes DESC;

-- 16) Tiempo activo por vehículo en horas (en el período)
SELECT v.placa,
       ROUND(SUM(TIMESTAMPDIFF(MINUTE, vg.fecha_inicio, COALESCE(vg.fecha_fin_real, NOW()))) / 60, 2) AS horas_activas
FROM viaje vg
JOIN vehiculo v ON v.id = vg.vehiculo_id
WHERE vg.fecha_inicio >= @desde AND vg.fecha_inicio < DATE_ADD(@hasta, INTERVAL 1 DAY)
GROUP BY v.placa
ORDER BY horas_activas DESC;

-- 17) Paradas por viaje (productividad/densidad) (en el período)
SELECT vg.id AS viaje_id, v.placa, COUNT(vp.id) AS paradas
FROM viaje vg
JOIN vehiculo v ON v.id = vg.vehiculo_id
LEFT JOIN viaje_parada vp ON vp.viaje_id = vg.id
WHERE vg.fecha_inicio >= @desde AND vg.fecha_inicio < DATE_ADD(@hasta, INTERVAL 1 DAY)
GROUP BY vg.id, v.placa
ORDER BY paradas DESC;

-- 18) Conductores activos hoy (vigentes)
SELECT e.nombres, e.apellidos, s.codigo AS sucursal, v.placa, vc.vigente_desde, vc.vigente_hasta
FROM vehiculo_conductor vc
JOIN empleado e ON e.id = vc.empleado_id
JOIN vehiculo v ON v.id = vc.vehiculo_id
JOIN sucursal s ON s.id = e.sucursal_id
WHERE (vc.vigente_hasta IS NULL OR vc.vigente_hasta >= CURDATE())
  AND vc.vigente_desde <= CURDATE();

/* ============================================================
   👥 RR.HH.
   ============================================================ */

-- 19) Headcount por sucursal y cargo (global actual)
SELECT s.codigo AS sucursal, c.codigo AS cargo, COUNT(e.id) AS personas
FROM empleado e
LEFT JOIN sucursal s ON s.id = e.sucursal_id
LEFT JOIN contrato_empleado ce ON ce.empleado_id = e.id
LEFT JOIN cargo c ON c.id = ce.cargo_id
GROUP BY s.codigo, c.codigo
ORDER BY s.codigo, c.codigo;

-- 20) Costo mensual aproximado (salarios vigentes) por sucursal (rango)
SELECT s.codigo AS sucursal, SUM(ce.salario) AS nomina_aprox
FROM empleado e
JOIN sucursal s ON s.id = e.sucursal_id
JOIN contrato_empleado ce ON ce.empleado_id = e.id
WHERE (ce.vigente_hasta IS NULL OR ce.vigente_hasta >= @desde)
  AND ce.vigente_desde <= @hasta
GROUP BY s.codigo
ORDER BY nomina_aprox DESC;

/* ============================================================
   💰 FINANZAS
   ============================================================ */

-- 21) Ingresos por mes (facturación emitida)
SELECT DATE_FORMAT(f.fecha_emision, '%Y-%m') AS mes,
       SUM(f.subtotal) AS subtotal, SUM(f.impuestos) AS iva, SUM(f.total) AS total
FROM factura f
GROUP BY mes
ORDER BY mes;

-- 22) % de facturas pagadas en el período
SELECT 
  SUM(f.estado = 'PAGADA') AS pagadas,
  COUNT(*) AS emitidas,
  ROUND(100 * SUM(f.estado = 'PAGADA') / NULLIF(COUNT(*), 0), 2) AS cobro_pct
FROM factura f
WHERE f.fecha_emision >= @desde AND f.fecha_emision < DATE_ADD(@hasta, INTERVAL 1 DAY);

-- 23) Aging de cuentas por cobrar (facturas no pagadas)
SELECT 
  CASE 
    WHEN DATEDIFF(CURDATE(), f.fecha_emision) <= 30 THEN '0-30'
    WHEN DATEDIFF(CURDATE(), f.fecha_emision) <= 60 THEN '31-60'
    WHEN DATEDIFF(CURDATE(), f.fecha_emision) <= 90 THEN '61-90'
    ELSE '90+'
  END AS tramo,
  COUNT(*) AS facturas,
  SUM(f.total) AS saldo
FROM factura f
WHERE f.estado <> 'PAGADA'
GROUP BY tramo
ORDER BY MIN(DATEDIFF(CURDATE(), f.fecha_emision));

-- 24) Top 10 clientes por facturación (global)
SELECT COALESCE(c.razon_social, CONCAT(c.nombre, ' ', c.apellido)) AS cliente,
       SUM(f.total) AS total_facturado
FROM factura f
JOIN cliente c ON c.id = f.cliente_id
GROUP BY c.id
ORDER BY total_facturado DESC
LIMIT 10;

-- 25) Ticket promedio (valor medio por factura) en el período
SELECT ROUND(AVG(f.total), 2) AS ticket_promedio
FROM factura f
WHERE f.fecha_emision >= @desde AND f.fecha_emision < DATE_ADD(@hasta, INTERVAL 1 DAY);

-- 26) % de envíos facturados (entregados) en el período
SELECT 
  SUM(fd.envio_id IS NOT NULL) AS envios_facturados,
  COUNT(*) AS envios_entregados,
  ROUND(100 * SUM(fd.envio_id IS NOT NULL) / NULLIF(COUNT(*), 0), 2) AS pct_facturados
FROM envio e
LEFT JOIN factura_detalle fd ON fd.envio_id = e.id
WHERE e.estado_actual_id = @id_entregado
  AND e.fecha_creacion >= @desde AND e.fecha_creacion < DATE_ADD(@hasta, INTERVAL 1 DAY);

/* ============================================================
   👤 CLIENTES
   ============================================================ */

-- 27) Top remitentes por número de envíos (en el período)
SELECT COALESCE(c.razon_social, CONCAT(c.nombre, ' ', c.apellido)) AS cliente,
       COUNT(*) AS envios
FROM envio e
JOIN cliente c ON c.id = e.cliente_remitente_id
WHERE e.fecha_creacion >= @desde AND e.fecha_creacion < DATE_ADD(@hasta, INTERVAL 1 DAY)
GROUP BY c.id
ORDER BY envios DESC
LIMIT 10;

-- 28) Repetición: clientes con >= @n_min envíos (global)
SELECT COALESCE(c.razon_social, CONCAT(c.nombre, ' ', c.apellido)) AS cliente,
       COUNT(*) AS envios
FROM envio e
JOIN cliente c ON c.id = e.cliente_remitente_id
GROUP BY c.id
HAVING COUNT(*) >= @n_min
ORDER BY envios DESC;

/* ============================================================
   🧩 (OPCIONAL) Vista de apoyo para análisis de rutas
   - Descomenta para crear/actualizar la vista
   ============================================================ */
-- CREATE OR REPLACE VIEW v_envio_ruta AS
-- SELECT e.id, e.codigo_rastreo, e.fecha_creacion, e.fecha_compromiso, e.fecha_entrega_real,
--        so.codigo AS origen, sd.codigo AS destino,
--        ts.codigo AS servicio, est.codigo AS estado, e.peso_kg, e.piezas
-- FROM envio e
-- LEFT JOIN bodega bo ON bo.id = e.origen_bodega_id  LEFT JOIN sucursal so ON so.id = bo.sucursal_id
-- LEFT JOIN bodega bd ON bd.id = e.destino_bodega_id LEFT JOIN sucursal sd ON sd.id = bd.sucursal_id
-- LEFT JOIN tipo_servicio ts ON ts.id = e.tipo_servicio_id
-- LEFT JOIN estado_envio est ON est.id = e.estado_actual_id;

-- -- Ejemplo usando la vista:
-- SELECT origen, destino, COUNT(*) AS envios
-- FROM v_envio_ruta
-- WHERE fecha_creacion >= @desde AND fecha_creacion < DATE_ADD(@hasta, INTERVAL 1 DAY)
-- GROUP BY origen, destino
-- ORDER BY envios DESC
-- LIMIT 10;

/* =========================  FIN DEL SCRIPT  ========================= */
