/* ============================================================
   LOGISEND3 - KPI Dashboard (Auto-adaptado a tus datos)
   ------------------------------------------------------------
   - Detecta MIN/MAX de fechas existentes y arma el rango.
   - Usa @hasta_ex = @hasta + 1 día para comparaciones exclusivas.
   - Siempre incluye una consulta "GLOBAL" (sin fechas) de respaldo.
   ============================================================ */

USE logisend3;

-- ------------------------------------------------------------
-- 0) Parámetros AUTO: detecta fechas en tus datos (envío y facturas)
--    Si no hay datos, cae a últimos 30 días respecto a hoy.
-- ------------------------------------------------------------
SET @min_envio := (SELECT MIN(fecha_creacion) FROM envio);
SET @max_envio := (SELECT MAX(fecha_creacion) FROM envio);

SET @desde := DATE(COALESCE(@min_envio, NOW() - INTERVAL 30 DAY));
SET @hasta := DATE(COALESCE(@max_envio, NOW()));
SET @hasta_ex := DATE_ADD(@hasta, INTERVAL 1 DAY);

-- Ajustables
SET @lag_horas := 6;     -- tracking "reciente"
SET @min_stock := 10;    -- umbral bajo stock
SET @n_min := 3;         -- repetición de clientes (N envíos)

-- IDs de estados usuales
SET @id_entregado := (SELECT id FROM estado_envio WHERE codigo='ENTREGADO');

-- ------------------------------------------------------------
-- 0.1) Diagnóstico rápido de presencia de datos
-- ------------------------------------------------------------
SELECT 
  (SELECT COUNT(*) FROM envio) AS envios_totales,
  (SELECT MIN(fecha_creacion) FROM envio) AS min_envio_fecha,
  (SELECT MAX(fecha_creacion) FROM envio) AS max_envio_fecha,
  (SELECT COUNT(*) FROM factura) AS facturas_totales,
  (SELECT MIN(fecha_emision) FROM factura) AS min_fac_fecha,
  (SELECT MAX(fecha_emision) FROM factura) AS max_fac_fecha;

SELECT @desde AS periodo_desde, @hasta AS periodo_hasta, @hasta_ex AS periodo_hasta_exclusivo;

/* ============================================================
   📦 OPERACIONES (ENVÍOS)
   ============================================================ */

-- 1) Volumen de envíos por día (PERÍODO)
SELECT DATE(e.fecha_creacion) AS dia, COUNT(*) AS envios
FROM envio e
WHERE e.fecha_creacion >= @desde AND e.fecha_creacion < @hasta_ex
GROUP BY dia
ORDER BY dia;

-- 1G) Volumen por día (GLOBAL, sin fechas)
SELECT DATE(e.fecha_creacion) AS dia, COUNT(*) AS envios
FROM envio e
GROUP BY dia
ORDER BY dia;

-- 2) Mix por estado actual (PERÍODO)
SELECT est.codigo AS estado, COUNT(*) AS total
FROM envio e
LEFT JOIN estado_envio est ON est.id=e.estado_actual_id
WHERE e.fecha_creacion >= @desde AND e.fecha_creacion < @hasta_ex
GROUP BY est.codigo
ORDER BY total DESC;

-- 2G) Mix por estado (GLOBAL)
SELECT est.codigo AS estado, COUNT(*) AS total
FROM envio e
LEFT JOIN estado_envio est ON est.id=e.estado_actual_id
GROUP BY est.codigo
ORDER BY total DESC;

-- 3) Mix por tipo de servicio (PERÍODO)
SELECT ts.codigo AS servicio, COUNT(*) AS total
FROM envio e
LEFT JOIN tipo_servicio ts ON ts.id=e.tipo_servicio_id
WHERE e.fecha_creacion >= @desde AND e.fecha_creacion < @hasta_ex
GROUP BY ts.codigo
ORDER BY total DESC;

-- 3G) Mix por tipo de servicio (GLOBAL)
SELECT ts.codigo AS servicio, COUNT(*) AS total
FROM envio e
LEFT JOIN tipo_servicio ts ON ts.id=e.tipo_servicio_id
GROUP BY ts.codigo
ORDER BY total DESC;

-- 4) OTD (On-Time Delivery) (PERÍODO)
SELECT 
  SUM(e.estado_actual_id = @id_entregado) AS entregados,
  SUM(e.estado_actual_id = @id_entregado AND e.fecha_entrega_real <= e.fecha_compromiso) AS entregados_a_tiempo,
  ROUND(100 * SUM(e.estado_actual_id = @id_entregado AND e.fecha_entrega_real <= e.fecha_compromiso)
       / NULLIF(SUM(e.estado_actual_id = @id_entregado),0), 2) AS otd_pct
FROM envio e
WHERE e.fecha_creacion >= @desde AND e.fecha_creacion < @hasta_ex;

-- 4G) OTD (GLOBAL)
SELECT 
  SUM(e.estado_actual_id = @id_entregado) AS entregados,
  SUM(e.estado_actual_id = @id_entregado AND e.fecha_entrega_real <= e.fecha_compromiso) AS entregados_a_tiempo,
  ROUND(100 * SUM(e.estado_actual_id = @id_entregado AND e.fecha_entrega_real <= e.fecha_compromiso)
       / NULLIF(SUM(e.estado_actual_id = @id_entregado),0), 2) AS otd_pct
FROM envio e;

-- 5) Tiempo promedio de entrega en horas (PERÍODO, sólo entregados)
SELECT ROUND(AVG(TIMESTAMPDIFF(HOUR, e.fecha_creacion, e.fecha_entrega_real)),2) AS horas_prom
FROM envio e
WHERE e.estado_actual_id = @id_entregado
  AND e.fecha_creacion >= @desde AND e.fecha_creacion < @hasta_ex;

-- 5G) Tiempo promedio de entrega (GLOBAL)
SELECT ROUND(AVG(TIMESTAMPDIFF(HOUR, e.fecha_creacion, e.fecha_entrega_real)),2) AS horas_prom
FROM envio e
WHERE e.estado_actual_id = @id_entregado;

-- 6) Top 10 rutas por volumen (PERÍODO)
SELECT so.codigo AS origen, sd.codigo AS destino, COUNT(*) AS envios
FROM envio e
JOIN bodega bo ON bo.id=e.origen_bodega_id  JOIN sucursal so ON so.id=bo.sucursal_id
JOIN bodega bd ON bd.id=e.destino_bodega_id JOIN sucursal sd ON sd.id=bd.sucursal_id
WHERE e.fecha_creacion >= @desde AND e.fecha_creacion < @hasta_ex
GROUP BY so.codigo, sd.codigo
ORDER BY envios DESC
LIMIT 10;

-- 6G) Top 10 rutas (GLOBAL)
SELECT so.codigo AS origen, sd.codigo AS destino, COUNT(*) AS envios
FROM envio e
JOIN bodega bo ON bo.id=e.origen_bodega_id  JOIN sucursal so ON so.id=bo.sucursal_id
JOIN bodega bd ON bd.id=e.destino_bodega_id JOIN sucursal sd ON sd.id=bd.sucursal_id
GROUP BY so.codigo, sd.codigo
ORDER BY envios DESC
LIMIT 10;

-- 7) Piezas y peso promedio (PERÍODO)
SELECT ROUND(AVG(e.piezas),2) AS piezas_prom, ROUND(AVG(e.peso_kg),3) AS peso_kg_prom
FROM envio e
WHERE e.fecha_creacion >= @desde AND e.fecha_creacion < @hasta_ex;

-- 7G) Piezas y peso promedio (GLOBAL)
SELECT ROUND(AVG(e.piezas),2) AS piezas_prom, ROUND(AVG(e.peso_kg),3) AS peso_kg_prom
FROM envio e;

-- 8) Ítems promedio por envío (PERÍODO)
SELECT ROUND(AVG(x.cant_items),2) AS items_prom
FROM (
  SELECT envio_id, SUM(cantidad) AS cant_items
  FROM envio_item
  GROUP BY envio_id
) x
JOIN envio e ON e.id=x.envio_id
WHERE e.fecha_creacion >= @desde AND e.fecha_creacion < @hasta_ex;

-- 8G) Ítems promedio por envío (GLOBAL)
SELECT ROUND(AVG(x.cant_items),2) AS items_prom
FROM (
  SELECT envio_id, SUM(cantidad) AS cant_items
  FROM envio_item
  GROUP BY envio_id
) x;

 /* ============================================================
    🛰️ TRACKING
    ============================================================ */

-- 9) Último evento de tracking por envío (PERÍODO)
SELECT e.codigo_rastreo, MAX(s.fecha) AS ultima_fecha, ROUND(AVG(s.velocidad_kmh),1) AS vel_prom_kmh
FROM envio e
LEFT JOIN seguimiento_evento s ON s.envio_id=e.id
WHERE e.fecha_creacion >= @desde AND e.fecha_creacion < @hasta_ex
GROUP BY e.id
ORDER BY ultima_fecha DESC;

-- 9G) Último evento (GLOBAL)
SELECT e.codigo_rastreo, MAX(s.fecha) AS ultima_fecha, ROUND(AVG(s.velocidad_kmh),1) AS vel_prom_kmh
FROM envio e
LEFT JOIN seguimiento_evento s ON s.envio_id=e.id
GROUP BY e.id
ORDER BY ultima_fecha DESC;

-- 10) Envíos sin tracking en @lag_horas (no entregados) (GLOBAL útil)
SELECT e.codigo_rastreo
FROM envio e
LEFT JOIN (
  SELECT envio_id, MAX(fecha) AS last_ts
  FROM seguimiento_evento GROUP BY envio_id
) t ON t.envio_id=e.id
WHERE e.estado_actual_id <> @id_entregado
  AND (t.last_ts IS NULL OR t.last_ts < DATE_SUB(NOW(), INTERVAL @lag_horas HOUR));

/* ============================================================
   🏪 INVENTARIO
   ============================================================ */

-- 11) Valor de inventario por bodega (GLOBAL)
SELECT s.codigo AS sucursal, b.codigo AS bodega,
       SUM(i.stock_teorico * COALESCE(p.valor,0)) AS valor_inventario
FROM inventario i
JOIN bodega b ON b.id=i.bodega_id
JOIN sucursal s ON s.id=b.sucursal_id
JOIN producto p ON p.id=i.producto_id
GROUP BY s.codigo, b.codigo
ORDER BY valor_inventario DESC;

-- 12) Top 20 productos por valor de inventario (GLOBAL)
SELECT p.sku, p.nombre, SUM(i.stock_teorico) AS stock, 
       SUM(i.stock_teorico*COALESCE(p.valor,0)) AS valor_total
FROM inventario i
JOIN producto p ON p.id=i.producto_id
GROUP BY p.id
ORDER BY valor_total DESC
LIMIT 20;

-- 13) Alertas de bajo stock (< @min_stock) (GLOBAL)
SELECT s.codigo AS sucursal, b.codigo AS bodega, p.sku, p.nombre, i.stock_teorico
FROM inventario i
JOIN bodega b ON b.id=i.bodega_id
JOIN sucursal s ON s.id=b.sucursal_id
JOIN producto p ON p.id=i.producto_id
WHERE i.stock_teorico < @min_stock
ORDER BY i.stock_teorico ASC;

-- 14) Movimientos por tipo (PERÍODO si tu tabla tiene 'fecha' con NOW())
SELECT tipo, COUNT(*) AS cant_movs, SUM(cantidad) AS unidades
FROM movimiento_inventario
WHERE fecha >= @desde AND fecha < @hasta_ex
GROUP BY tipo;

-- 14G) Movimientos por tipo (GLOBAL)
SELECT tipo, COUNT(*) AS cant_movs, SUM(cantidad) AS unidades
FROM movimiento_inventario
GROUP BY tipo;

/* ============================================================
   🚛 FLOTA
   ============================================================ */

-- 15) Viajes por vehículo (PERÍODO)
SELECT v.placa, COUNT(*) AS viajes
FROM viaje vg
JOIN vehiculo v ON v.id=vg.vehiculo_id
WHERE vg.fecha_inicio >= @desde AND vg.fecha_inicio < @hasta_ex
GROUP BY v.placa
ORDER BY viajes DESC;

-- 15G) Viajes por vehículo (GLOBAL)
SELECT v.placa, COUNT(*) AS viajes
FROM viaje vg
JOIN vehiculo v ON v.id=vg.vehiculo_id
GROUP BY v.placa
ORDER BY viajes DESC;

-- 16) Tiempo activo por vehículo (horas) (PERÍODO)
SELECT v.placa,
       ROUND(SUM(TIMESTAMPDIFF(MINUTE, vg.fecha_inicio, COALESCE(vg.fecha_fin_real, NOW())))/60,2) AS horas_activas
FROM viaje vg
JOIN vehiculo v ON v.id=vg.vehiculo_id
WHERE vg.fecha_inicio >= @desde AND vg.fecha_inicio < @hasta_ex
GROUP BY v.placa
ORDER BY horas_activas DESC;

-- 16G) Tiempo activo (GLOBAL)
SELECT v.placa,
       ROUND(SUM(TIMESTAMPDIFF(MINUTE, vg.fecha_inicio, COALESCE(vg.fecha_fin_real, NOW())))/60,2) AS horas_activas
FROM viaje vg
JOIN vehiculo v ON v.id=vg.vehiculo_id
GROUP BY v.placa
ORDER BY horas_activas DESC;

-- 17) Paradas por viaje (PERÍODO)
SELECT vg.id AS viaje_id, v.placa, COUNT(vp.id) AS paradas
FROM viaje vg
JOIN vehiculo v ON v.id=vg.vehiculo_id
LEFT JOIN viaje_parada vp ON vp.viaje_id=vg.id
WHERE vg.fecha_inicio >= @desde AND vg.fecha_inicio < @hasta_ex
GROUP BY vg.id, v.placa
ORDER BY paradas DESC;

-- 17G) Paradas por viaje (GLOBAL)
SELECT vg.id AS viaje_id, v.placa, COUNT(vp.id) AS paradas
FROM viaje vg
JOIN vehiculo v ON v.id=vg.vehiculo_id
LEFT JOIN viaje_parada vp ON vp.viaje_id=vg.id
GROUP BY vg.id, v.placa
ORDER BY paradas DESC;

/* ============================================================
   👥 RR.HH.
   ============================================================ */

-- 18) Headcount por sucursal y cargo (GLOBAL actual)
SELECT s.codigo AS sucursal, c.codigo AS cargo, COUNT(e.id) AS personas
FROM empleado e
LEFT JOIN sucursal s ON s.id=e.sucursal_id
LEFT JOIN contrato_empleado ce ON ce.empleado_id=e.id
LEFT JOIN cargo c ON c.id=ce.cargo_id
GROUP BY s.codigo, c.codigo
ORDER BY s.codigo, c.codigo;

-- 19) Costo mensual aprox (salarios vigentes) (USO GLOBAL DE RANGO DETECTADO)
SELECT s.codigo AS sucursal, SUM(ce.salario) AS nomina_aprox
FROM empleado e
JOIN sucursal s ON s.id=e.sucursal_id
JOIN contrato_empleado ce ON ce.empleado_id=e.id
WHERE (ce.vigente_hasta IS NULL OR ce.vigente_hasta >= @desde)
  AND ce.vigente_desde <= @hasta
GROUP BY s.codigo
ORDER BY nomina_aprox DESC;

/* ============================================================
   💰 FINANZAS
   ============================================================ */

-- 20) Ingresos por mes (GLOBAL)
SELECT DATE_FORMAT(f.fecha_emision, '%Y-%m') AS mes,
       SUM(f.subtotal) AS subtotal, SUM(f.impuestos) AS iva, SUM(f.total) AS total
FROM factura f
GROUP BY mes
ORDER BY mes;

-- 21) % de facturas pagadas (RANGO DETECTADO SOBRE FACTURA)
--     Recalcula @desde/@hasta si no hay facturas con fechas de envío.
SET @min_fac := (SELECT MIN(fecha_emision) FROM factura);
SET @max_fac := (SELECT MAX(fecha_emision) FROM factura);
SET @desde_fac := DATE(COALESCE(@min_fac, @desde));
SET @hasta_fac := DATE(COALESCE(@max_fac, @hasta));
SET @hasta_fac_ex := DATE_ADD(@hasta_fac, INTERVAL 1 DAY);

SELECT 
  SUM(f.estado='PAGADA') AS pagadas,
  COUNT(*) AS emitidas,
  ROUND(100*SUM(f.estado='PAGADA')/NULLIF(COUNT(*),0),2) AS cobro_pct
FROM factura f
WHERE f.fecha_emision >= @desde_fac AND f.fecha_emision < @hasta_fac_ex;

-- 22) Aging de CxC (GLOBAL: facturas no pagadas)
SELECT 
  CASE 
    WHEN DATEDIFF(CURDATE(), f.fecha_emision) <= 30 THEN '0-30'
    WHEN DATEDIFF(CURDATE(), f.fecha_emision) <= 60 THEN '31-60'
    WHEN DATEDIFF(CURDATE(), f.fecha_emision) <= 90 THEN '61-90'
    ELSE '90+' END AS tramo,
  COUNT(*) AS facturas,
  SUM(f.total) AS saldo
FROM factura f
WHERE f.estado <> 'PAGADA'
GROUP BY tramo
ORDER BY MIN(DATEDIFF(CURDATE(), f.fecha_emision));

-- 23) Top 10 clientes por facturación (GLOBAL)
SELECT COALESCE(c.razon_social, CONCAT(c.nombre,' ',c.apellido)) AS cliente,
       SUM(f.total) AS total_facturado
FROM factura f
JOIN cliente c ON c.id=f.cliente_id
GROUP BY c.id
ORDER BY total_facturado DESC
LIMIT 10;

-- 24) Ticket promedio (RANGO FACTURA DETECTADO)
SELECT ROUND(AVG(f.total),2) AS ticket_promedio
FROM factura f
WHERE f.fecha_emision >= @desde_fac AND f.fecha_emision < @hasta_fac_ex;

-- 25) % de envíos facturados (ENTREGADOS) (PERÍODO DETECTADO EN ENVÍO)
SELECT 
  SUM(fd.envio_id IS NOT NULL) AS envios_facturados,
  COUNT(*) AS envios_entregados,
  ROUND(100*SUM(fd.envio_id IS NOT NULL)/NULLIF(COUNT(*),0),2) AS pct_facturados
FROM envio e
LEFT JOIN factura_detalle fd ON fd.envio_id=e.id
WHERE e.estado_actual_id=@id_entregado
  AND e.fecha_creacion >= @desde AND e.fecha_creacion < @hasta_ex;

/* ============================================================
   👤 CLIENTES
   ============================================================ */

-- 26) Top remitentes por número de envíos (PERÍODO)
SELECT COALESCE(c.razon_social, CONCAT(c.nombre,' ',c.apellido)) AS cliente,
       COUNT(*) AS envios
FROM envio e
JOIN cliente c ON c.id=e.cliente_remitente_id
WHERE e.fecha_creacion >= @desde AND e.fecha_creacion < @hasta_ex
GROUP BY c.id
ORDER BY envios DESC
LIMIT 10;

-- 26G) Top remitentes (GLOBAL)
SELECT COALESCE(c.razon_social, CONCAT(c.nombre,' ',c.apellido)) AS cliente,
       COUNT(*) AS envios
FROM envio e
JOIN cliente c ON c.id=e.cliente_remitente_id
GROUP BY c.id
ORDER BY envios DESC
LIMIT 10;

-- 27) Repetición (clientes con >= @n_min envíos) (GLOBAL)
SELECT COALESCE(c.razon_social, CONCAT(c.nombre,' ',c.apellido)) AS cliente,
       COUNT(*) AS envios
FROM envio e
JOIN cliente c ON c.id=e.cliente_remitente_id
GROUP BY c.id
HAVING COUNT(*) >= @n_min
ORDER BY envios DESC;

/* =========================  FIN DEL SCRIPT  ========================= */
