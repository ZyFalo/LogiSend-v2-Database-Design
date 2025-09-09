USE logisend3;
START TRANSACTION;

-- ===== IDs de estados (solo para filtro ENTREGADO) =====
SET @id_entregado := (SELECT id FROM estado_envio WHERE codigo='ENTREGADO');

-- ===== Tarifas por servicio (ajusta si quieres) =====
SET @sam_base := 100000;  SET @sam_perkg := 20000;   -- SAME_DAY
SET @exp_base :=  60000;  SET @exp_perkg := 15000;   -- EXPRESS
SET @eco_base :=  40000;  SET @eco_perkg := 10000;   -- ECONOMY
SET @iva := 0.19;

-- ===== 13.A) Crear una factura por remitente con envíos ENTREGADOS sin facturar =====
-- Considera LS20250909% y también el previo LS2025090801
INSERT INTO factura (cliente_id, numero, fecha_emision, estado, subtotal, impuestos, total)
SELECT r.cliente_remitente_id,
       CONCAT('FAC-2025-CL', LPAD(r.cliente_remitente_id,5,'0')) AS numero,
       CURDATE(), 'EMITIDA', 0, 0, 0
FROM (
  SELECT DISTINCT e.cliente_remitente_id
  FROM envio e
  LEFT JOIN factura_detalle fd ON fd.envio_id = e.id
  WHERE e.estado_actual_id = @id_entregado
    AND (e.codigo_rastreo LIKE 'LS20250909%' OR e.codigo_rastreo='LS2025090801')
    AND fd.id IS NULL
) r
LEFT JOIN factura f
  ON f.numero = CONCAT('FAC-2025-CL', LPAD(r.cliente_remitente_id,5,'0'))
WHERE f.id IS NULL;

-- ===== 13.B) Crear detalles por cada envío ENTREGADO NO facturado, 1 línea por envío =====
INSERT INTO factura_detalle (factura_id, envio_id, concepto, cantidad, precio_unitario, total)
SELECT
  f.id AS factura_id,
  e.id AS envio_id,
  CONCAT('Servicio de transporte ', ts.codigo) AS concepto,
  1 AS cantidad,
  CASE ts.codigo
    WHEN 'SAME_DAY' THEN @sam_base + (@sam_perkg * e.peso_kg)
    WHEN 'EXPRESS'  THEN @exp_base + (@exp_perkg * e.peso_kg)
    ELSE                @eco_base + (@eco_perkg * e.peso_kg)
  END AS precio_unitario,
  CASE ts.codigo
    WHEN 'SAME_DAY' THEN @sam_base + (@sam_perkg * e.peso_kg)
    WHEN 'EXPRESS'  THEN @exp_base + (@exp_perkg * e.peso_kg)
    ELSE                @eco_base + (@eco_perkg * e.peso_kg)
  END AS total
FROM envio e
JOIN tipo_servicio ts ON ts.id = e.tipo_servicio_id
JOIN factura f ON f.numero = CONCAT('FAC-2025-CL', LPAD(e.cliente_remitente_id,5,'0'))
LEFT JOIN factura_detalle fd ON fd.envio_id = e.id
WHERE e.estado_actual_id = @id_entregado
  AND (e.codigo_rastreo LIKE 'LS20250909%' OR e.codigo_rastreo='LS2025090801')
  AND fd.id IS NULL;

-- ===== 13.C) Actualizar SUBTOTAL/IVA/TOTAL en factura =====
UPDATE factura f
JOIN (
  SELECT factura_id, SUM(total) AS subtotal
  FROM factura_detalle
  GROUP BY factura_id
) s ON s.factura_id = f.id
SET f.subtotal  = s.subtotal,
    f.impuestos = ROUND(s.subtotal * @iva, 2),
    f.total     = s.subtotal + ROUND(s.subtotal * @iva, 2)
WHERE f.numero LIKE 'FAC-2025-CL%';

-- ===== 13.D) Registrar pagos (total) y marcar PAGADA para la mitad (cliente_id PAR) =====
-- Pagos sólo si aún no existe un pago para esa factura
INSERT INTO pago (factura_id, fecha, metodo, monto, referencia)
SELECT f.id, NOW(), 'TRANSFER', f.total, CONCAT('PAY-', f.numero)
FROM factura f
LEFT JOIN pago p ON p.factura_id = f.id
WHERE f.numero LIKE 'FAC-2025-CL%'
  AND (f.cliente_id % 2) = 0
  AND p.id IS NULL;

-- Marcar como PAGADA donde tenga pago (las demás quedan EMITIDAS)
UPDATE factura f
SET f.estado = 'PAGADA'
WHERE f.numero LIKE 'FAC-2025-CL%'
  AND EXISTS (SELECT 1 FROM pago p WHERE p.factura_id = f.id);

COMMIT;
