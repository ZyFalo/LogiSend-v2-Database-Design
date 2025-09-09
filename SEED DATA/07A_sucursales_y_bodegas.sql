USE logisend3;
START TRANSACTION;

-- 1) Sucursales (hasta completar 10)
INSERT INTO sucursal (codigo,nombre,ciudad,direccion) VALUES
 ('BAQ','Sucursal Barranquilla','Barranquilla','Calle 72 # 43-10'),
 ('BUC','Sucursal Bucaramanga','Bucaramanga','Cra 27 # 36-15'),
 ('CTG','Sucursal Cartagena','Cartagena','Av. Pedro de Heredia # 45-20'),
 ('PER','Sucursal Pereira','Pereira','Av. Circunvalar # 20-30'),
 ('MZL','Sucursal Manizales','Manizales','Cra 23 # 48-60'),
 ('PST','Sucursal Pasto','Pasto','Calle 18 # 22-33'),
 ('CUC','Sucursal Cúcuta','Cúcuta','Av. 4 # 10-11')
ON DUPLICATE KEY UPDATE nombre=VALUES(nombre), ciudad=VALUES(ciudad), direccion=VALUES(direccion);

-- 2) Cinco bodegas por cada sucursal listada
INSERT INTO bodega (sucursal_id, codigo, nombre, direccion, activo)
SELECT s.id,
       CONCAT(s.codigo,'-', LPAD(nums.n,2,'0')) AS codigo,
       CONCAT('Bodega ', LPAD(nums.n,2,'0'))   AS nombre,
       CONCAT('Zona ', nums.n)                  AS direccion,
       1
FROM sucursal s
JOIN (
  SELECT 1 AS n UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5
) AS nums
WHERE s.codigo IN ('BOG','MED','CALI','BAQ','BUC','CTG','PER','MZL','PST','CUC')
ON DUPLICATE KEY UPDATE nombre=VALUES(nombre), direccion=VALUES(direccion), activo=VALUES(activo);

COMMIT;

-- Verificación rápida
SELECT s.codigo, COUNT(b.id) AS bodegas
FROM sucursal s
LEFT JOIN bodega b ON b.sucursal_id = s.id
WHERE s.codigo IN ('BOG','MED','CALI','BAQ','BUC','CTG','PER','MZL','PST','CUC')
GROUP BY s.id
ORDER BY s.codigo;
