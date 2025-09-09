USE logisend3;
START TRANSACTION;

-- ==========================
-- Helpers: IDs y variables
-- ==========================
SET @id_creado     := (SELECT id FROM estado_envio WHERE codigo='CREADO');
SET @id_transito   := (SELECT id FROM estado_envio WHERE codigo='EN_TRANSITO');
SET @id_reparto    := (SELECT id FROM estado_envio WHERE codigo='EN_REPARTO');
SET @id_entregado  := (SELECT id FROM estado_envio WHERE codigo='ENTREGADO');

SET @id_exp := (SELECT id FROM tipo_servicio WHERE codigo='EXPRESS');
SET @id_eco := (SELECT id FROM tipo_servicio WHERE codigo='ECONOMY');
SET @id_sam := (SELECT id FROM tipo_servicio WHERE codigo='SAME_DAY');

SET @usr_oper := (SELECT id FROM usuario WHERE username='operador1');

-- Cantidades de clientes
SELECT @cnt_jur := COUNT(*) FROM cliente WHERE tipo='JUR';
SELECT @cnt_nat := COUNT(*) FROM cliente WHERE tipo='NAT';

-- ==========================
-- Generador 1..100 (nums)
-- ==========================
-- nums.n = 1..100
-- (a = 1..10, m = 0..9) -> n = m*10 + a
-- ==========================

-- 12.A) Insertar 100 envíos (evitando duplicados)
INSERT INTO envio
(codigo_rastreo, cliente_remitente_id, cliente_destinatario_id,
 origen_bodega_id, destino_bodega_id, tipo_servicio_id, estado_actual_id,
 piezas, peso_kg, volumen_m3, valor_declarado, fecha_creacion, fecha_compromiso, obs)
SELECT
  CONCAT('LS20250909', LPAD(nums.n,3,'0')) AS codigo,

  j.id AS remitente_id,

  COALESCE(nat.id,
           (SELECT id FROM cliente WHERE tipo='JUR' ORDER BY id LIMIT 1)) AS destinatario_id,

  ob.id AS origen_bodega_id,
  db.id AS destino_bodega_id,

  CASE WHEN MOD(nums.n,3)=1 THEN @id_sam
       WHEN MOD(nums.n,3)=2 THEN @id_exp
       ELSE @id_eco END AS tipo_servicio_id,

  CASE WHEN nums.n<=60 THEN @id_entregado
       WHEN nums.n<=85 THEN @id_reparto
       ELSE @id_transito END AS estado_actual_id,

  1 + MOD(nums.n,3) AS piezas,
  1.000 AS peso_kg,               -- se actualizará con ítems
  NULL AS volumen_m3,
  200000 + (nums.n*5000) AS valor_declarado,
  DATE_ADD(NOW(), INTERVAL -MOD(nums.n,48) HOUR) AS fecha_creacion,
  CASE WHEN MOD(nums.n,3)=1 THEN DATE_ADD(NOW(), INTERVAL 12 HOUR)
       WHEN MOD(nums.n,3)=2 THEN DATE_ADD(NOW(), INTERVAL 24 HOUR)
       ELSE DATE_ADD(NOW(), INTERVAL 72 HOUR) END AS fecha_compromiso,
  CONCAT('Envio demo #', nums.n) AS obs
FROM (
  SELECT (b.m*10 + a.n) AS n
  FROM (SELECT 1 n UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5
        UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9 UNION ALL SELECT 10) a
  CROSS JOIN (SELECT 0 m UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
              UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) b
) AS nums
-- Remitente JUR rotando por índice (enumerado con variables)
JOIN (
  SELECT c.id, (@rj:=@rj+1) AS rn
  FROM (SELECT id FROM cliente WHERE tipo='JUR' ORDER BY id) c
  JOIN (SELECT @rj:=0) init
) j ON j.rn = 1 + MOD(nums.n-1, @cnt_jur)
-- Destinatario NAT rotando (si no hubiera NAT, cae al COALESCE arriba)
LEFT JOIN (
  SELECT c.id, (@rn:=@rn+1) AS rn
  FROM (SELECT id FROM cliente WHERE tipo='NAT' ORDER BY id) c
  JOIN (SELECT @rn:=0) init
) nat ON nat.rn = 1 + MOD(nums.n-1, @cnt_nat)
-- Selección de sucursales (mapa ordenado fijo)
JOIN (
  SELECT 0 pos,'BAQ' codigo UNION ALL SELECT 1,'BOG' UNION ALL SELECT 2,'BUC' UNION ALL
         SELECT 3,'CALI' UNION ALL SELECT 4,'CTG' UNION ALL SELECT 5,'CUC' UNION ALL
         SELECT 6,'MED' UNION ALL SELECT 7,'MZL' UNION ALL SELECT 8,'PER' UNION ALL SELECT 9,'PST'
) suc_o ON suc_o.pos = MOD(nums.n-1,10)
JOIN (
  SELECT 0 pos,'BAQ' codigo UNION ALL SELECT 1,'BOG' UNION ALL SELECT 2,'BUC' UNION ALL
         SELECT 3,'CALI' UNION ALL SELECT 4,'CTG' UNION ALL SELECT 5,'CUC' UNION ALL
         SELECT 6,'MED' UNION ALL SELECT 7,'MZL' UNION ALL SELECT 8,'PER' UNION ALL SELECT 9,'PST'
) suc_d ON suc_d.pos = MOD(nums.n+2,10)
-- Bodegas 01..05 según n
JOIN bodega ob ON ob.codigo = CONCAT(suc_o.codigo,'-', LPAD(1 + MOD(nums.n-1,5),2,'0'))
JOIN bodega db ON db.codigo = CONCAT(suc_d.codigo,'-', LPAD(1 + MOD(nums.n+1,5),2,'0'))
-- Evitar duplicados
LEFT JOIN envio e ON e.codigo_rastreo = CONCAT('LS20250909', LPAD(nums.n,3,'0'))
WHERE e.id IS NULL;

-- ==========================
-- 12.B) Ítems por envío
-- ==========================

-- Item principal (todos)
INSERT INTO envio_item (envio_id, producto_id, descripcion, peso_kg, alto_cm, ancho_cm, largo_cm, cantidad)
SELECT e.id, p.id, p.nombre,
       COALESCE(p.peso_kg, 0.5),
       10 + MOD(nums.n,30), 10 + MOD(nums.n*2,30), 10 + MOD(nums.n*3,30),
       1 + MOD(nums.n,2)
FROM (
  SELECT (b.m*10 + a.n) AS n
  FROM (SELECT 1 n UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5
        UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9 UNION ALL SELECT 10) a
  CROSS JOIN (SELECT 0 m UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
              UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) b
) nums
JOIN envio e ON e.codigo_rastreo = CONCAT('LS20250909', LPAD(nums.n,3,'0'))
JOIN producto p ON p.sku =
  CASE
    WHEN MOD(nums.n,3)=1 THEN CONCAT('P-ELEC-', LPAD(1 + MOD(nums.n,25),3,'0'))
    WHEN MOD(nums.n,3)=2 THEN CONCAT('P-MODA-', LPAD(1 + MOD(nums.n,15),3,'0'))
    ELSE                   CONCAT('P-HOG-',  LPAD(1 + MOD(nums.n,20),3,'0'))
  END
LEFT JOIN envio_item ei ON ei.envio_id=e.id AND ei.producto_id=p.id
WHERE ei.id IS NULL;

-- Segundo ítem (para n % 4 = 0)
INSERT INTO envio_item (envio_id, producto_id, descripcion, peso_kg, alto_cm, ancho_cm, largo_cm, cantidad)
SELECT e.id, p.id, p.nombre,
       COALESCE(p.peso_kg, 0.4),
       8 + MOD(nums.n,20), 8 + MOD(nums.n*3,25), 8 + MOD(nums.n*5,25),
       1
FROM (
  SELECT (b.m*10 + a.n) AS n
  FROM (SELECT 1 n UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5
        UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9 UNION ALL SELECT 10) a
  CROSS JOIN (SELECT 0 m UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
              UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) b
) nums
JOIN envio e ON e.codigo_rastreo = CONCAT('LS20250909', LPAD(nums.n,3,'0'))
JOIN producto p ON p.sku =
  CASE
    WHEN MOD(nums.n,2)=0 THEN CONCAT('P-ELEC-', LPAD(1 + MOD(nums.n+5,25),3,'0'))
    ELSE                   CONCAT('P-MODA-', LPAD(1 + MOD(nums.n+7,15),3,'0'))
  END
LEFT JOIN envio_item ei ON ei.envio_id=e.id AND ei.producto_id=p.id
WHERE MOD(nums.n,4)=0 AND ei.id IS NULL;

-- Tercer ítem (para n % 5 = 0)
INSERT INTO envio_item (envio_id, producto_id, descripcion, peso_kg, alto_cm, ancho_cm, largo_cm, cantidad)
SELECT e.id, p.id, p.nombre,
       COALESCE(p.peso_kg, 1.2),
       12 + MOD(nums.n,25), 12 + MOD(nums.n*5,25), 12 + MOD(nums.n*7,25),
       1
FROM (
  SELECT (b.m*10 + a.n) AS n
  FROM (SELECT 1 n UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5
        UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9 UNION ALL SELECT 10) a
  CROSS JOIN (SELECT 0 m UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
              UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) b
) nums
JOIN envio e ON e.codigo_rastreo = CONCAT('LS20250909', LPAD(nums.n,3,'0'))
JOIN producto p ON p.sku = CONCAT('P-HOG-', LPAD(1 + MOD(nums.n+3,20),3,'0'))
LEFT JOIN envio_item ei ON ei.envio_id=e.id AND ei.producto_id=p.id
WHERE MOD(nums.n,5)=0 AND ei.id IS NULL;

-- ==========================
-- 12.C) Actualizar peso total
-- ==========================
UPDATE envio e
JOIN (
  SELECT envio_id, SUM(peso_kg * cantidad) AS total_peso
  FROM envio_item
  GROUP BY envio_id
) x ON x.envio_id = e.id
SET e.peso_kg = GREATEST(1.000, ROUND(x.total_peso,3))
WHERE e.codigo_rastreo LIKE 'LS20250909%';

-- ==========================
-- 12.D) Historial de estados
-- ==========================
INSERT INTO envio_estado_historial (envio_id, estado_id, usuario_id, fecha, comentario)
SELECT e.id, @id_creado, @usr_oper, e.fecha_creacion, 'Creación automática'
FROM envio e
LEFT JOIN envio_estado_historial h ON h.envio_id=e.id AND h.estado_id=@id_creado
WHERE e.codigo_rastreo LIKE 'LS20250909%' AND h.id IS NULL;

INSERT INTO envio_estado_historial (envio_id, estado_id, usuario_id, fecha, comentario)
SELECT e.id, @id_transito, @usr_oper, DATE_ADD(e.fecha_creacion, INTERVAL 2 HOUR), 'Despachado'
FROM envio e
LEFT JOIN envio_estado_historial h ON h.envio_id=e.id AND h.estado_id=@id_transito
WHERE e.codigo_rastreo LIKE 'LS20250909%' AND h.id IS NULL;

INSERT INTO envio_estado_historial (envio_id, estado_id, usuario_id, fecha, comentario)
SELECT e.id, @id_reparto, @usr_oper, DATE_ADD(e.fecha_creacion, INTERVAL 8 HOUR), 'En reparto'
FROM envio e
LEFT JOIN envio_estado_historial h ON h.envio_id=e.id AND h.estado_id=@id_reparto
WHERE e.codigo_rastreo LIKE 'LS20250909%'
  AND e.estado_actual_id IN (@id_reparto, @id_entregado)
  AND h.id IS NULL;

INSERT INTO envio_estado_historial (envio_id, estado_id, usuario_id, fecha, comentario)
SELECT e.id, @id_entregado, @usr_oper,
       COALESCE(e.fecha_entrega_real, DATE_ADD(e.fecha_creacion, INTERVAL 10 HOUR)),
       'Entregado'
FROM envio e
LEFT JOIN envio_estado_historial h ON h.envio_id=e.id AND h.estado_id=@id_entregado
WHERE e.codigo_rastreo LIKE 'LS20250909%'
  AND e.estado_actual_id = @id_entregado
  AND h.id IS NULL;

UPDATE envio
SET fecha_entrega_real = COALESCE(fecha_entrega_real, DATE_ADD(fecha_creacion, INTERVAL 10 HOUR))
WHERE codigo_rastreo LIKE 'LS20250909%'
  AND estado_actual_id = @id_entregado
  AND fecha_entrega_real IS NULL;

-- ==========================
-- 12.E) Tracking (3 puntos)
-- ==========================
-- Origen
INSERT INTO seguimiento_evento (envio_id, fecha, lat, lon, precision_m, velocidad_kmh, fuente, comentario)
SELECT e.id, e.fecha_creacion,
       CASE so.codigo
         WHEN 'BOG' THEN 4.7110 WHEN 'MED' THEN 6.2442 WHEN 'CALI' THEN 3.4516 WHEN 'BAQ' THEN 11.0041 WHEN 'BUC' THEN 7.1193
         WHEN 'CTG' THEN 10.3910 WHEN 'PER' THEN 4.8087 WHEN 'MZL' THEN 5.0703 WHEN 'PST' THEN 1.2136 WHEN 'CUC' THEN 7.8891
       END,
       CASE so.codigo
         WHEN 'BOG' THEN -74.0721 WHEN 'MED' THEN -75.5812 WHEN 'CALI' THEN -76.5320 WHEN 'BAQ' THEN -74.8069 WHEN 'BUC' THEN -73.1227
         WHEN 'CTG' THEN -75.4794 WHEN 'PER' THEN -75.6906 WHEN 'MZL' THEN -75.5138 WHEN 'PST' THEN -77.2811 WHEN 'CUC' THEN -72.4967
       END,
       10, 0, 'HUB', 'Salida origen'
FROM envio e
JOIN bodega bo ON bo.id = e.origen_bodega_id
JOIN sucursal so ON so.id = bo.sucursal_id
LEFT JOIN seguimiento_evento s ON s.envio_id=e.id AND s.comentario='Salida origen'
WHERE e.codigo_rastreo LIKE 'LS20250909%' AND s.id IS NULL;

-- En ruta (+4h)
INSERT INTO seguimiento_evento (envio_id, fecha, lat, lon, precision_m, velocidad_kmh, fuente, comentario)
SELECT e.id, DATE_ADD(e.fecha_creacion, INTERVAL 4 HOUR),
       (orig.lat + dest.lat)/2, (orig.lon + dest.lon)/2,
       15, 60, 'GPS', 'En ruta'
FROM envio e
JOIN bodega bo ON bo.id = e.origen_bodega_id
JOIN sucursal so ON so.id = bo.sucursal_id
JOIN bodega bd ON bd.id = e.destino_bodega_id
JOIN sucursal sd ON sd.id = bd.sucursal_id
LEFT JOIN seguimiento_evento s ON s.envio_id=e.id AND s.comentario='En ruta'
JOIN (
  SELECT 'BOG' c, 4.7110 lat, -74.0721 lon UNION ALL
  SELECT 'MED', 6.2442, -75.5812 UNION ALL
  SELECT 'CALI',3.4516,-76.5320 UNION ALL
  SELECT 'BAQ',11.0041,-74.8069 UNION ALL
  SELECT 'BUC',7.1193,-73.1227 UNION ALL
  SELECT 'CTG',10.3910,-75.4794 UNION ALL
  SELECT 'PER',4.8087,-75.6906 UNION ALL
  SELECT 'MZL',5.0703,-75.5138 UNION ALL
  SELECT 'PST',1.2136,-77.2811 UNION ALL
  SELECT 'CUC',7.8891,-72.4967
) orig ON orig.c = so.codigo
JOIN (
  SELECT 'BOG' c, 4.7110 lat, -74.0721 lon UNION ALL
  SELECT 'MED', 6.2442, -75.5812 UNION ALL
  SELECT 'CALI',3.4516,-76.5320 UNION ALL
  SELECT 'BAQ',11.0041,-74.8069 UNION ALL
  SELECT 'BUC',7.1193,-73.1227 UNION ALL
  SELECT 'CTG',10.3910,-75.4794 UNION ALL
  SELECT 'PER',4.8087,-75.6906 UNION ALL
  SELECT 'MZL',5.0703,-75.5138 UNION ALL
  SELECT 'PST',1.2136,-77.2811 UNION ALL
  SELECT 'CUC',7.8891,-72.4967
) dest ON dest.c = sd.codigo
WHERE e.codigo_rastreo LIKE 'LS20250909%' AND s.id IS NULL;

-- Arribo destino (+8h)
INSERT INTO seguimiento_evento (envio_id, fecha, lat, lon, precision_m, velocidad_kmh, fuente, comentario)
SELECT e.id, DATE_ADD(e.fecha_creacion, INTERVAL 8 HOUR),
       CASE sd.codigo
         WHEN 'BOG' THEN 4.7110 WHEN 'MED' THEN 6.2442 WHEN 'CALI' THEN 3.4516 WHEN 'BAQ' THEN 11.0041 WHEN 'BUC' THEN 7.1193
         WHEN 'CTG' THEN 10.3910 WHEN 'PER' THEN 4.8087 WHEN 'MZL' THEN 5.0703 WHEN 'PST' THEN 1.2136 WHEN 'CUC' THEN 7.8891
       END,
       CASE sd.codigo
         WHEN 'BOG' THEN -74.0721 WHEN 'MED' THEN -75.5812 WHEN 'CALI' THEN -76.5320 WHEN 'BAQ' THEN -74.8069 WHEN 'BUC' THEN -73.1227
         WHEN 'CTG' THEN -75.4794 WHEN 'PER' THEN -75.6906 WHEN 'MZL' THEN -75.5138 WHEN 'PST' THEN -77.2811 WHEN 'CUC' THEN -72.4967
       END,
       12, 20, 'HUB', 'Arribo destino'
FROM envio e
JOIN bodega bd ON bd.id = e.destino_bodega_id
JOIN sucursal sd ON sd.id = bd.sucursal_id
LEFT JOIN seguimiento_evento s ON s.envio_id=e.id AND s.comentario='Arribo destino'
WHERE e.codigo_rastreo LIKE 'LS20250909%' AND s.id IS NULL;

COMMIT;
