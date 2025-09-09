USE logisend3;
START TRANSACTION;

-- Generador 1..60 sin CTE
-- a = 0..5 (decenas), b = 0..9 (unidades) ⇒ n = a*10 + b + 1 (1..60)
INSERT INTO producto (sku, nombre, categoria_id, peso_kg, volumen_m3, valor)
SELECT
  CASE
    WHEN n <= 25  THEN CONCAT('P-ELEC-', LPAD(n,3,'0'))
    WHEN n <= 40  THEN CONCAT('P-MODA-', LPAD(n-25,3,'0'))
    ELSE               CONCAT('P-HOG-',  LPAD(n-40,3,'0'))
  END AS sku,
  CASE
    WHEN n <= 25  THEN CONCAT('Gadget Electrónico ', LPAD(n,2,'0'))
    WHEN n <= 40  THEN CONCAT('Prenda Moda ', LPAD(n-25,2,'0'))
    ELSE               CONCAT('Electrodoméstico ', LPAD(n-40,2,'0'))
  END AS nombre,
  CASE
    WHEN n <= 25  THEN (SELECT id FROM categoria_producto WHERE nombre='Electrónica')
    WHEN n <= 40  THEN (SELECT id FROM categoria_producto WHERE nombre='Moda')
    ELSE               (SELECT id FROM categoria_producto WHERE nombre='Hogar')
  END AS categoria_id,
  CASE
    WHEN n <= 25  THEN ROUND(0.15 + ( (n % 10)*0.05 ), 3)   -- electrónicos ~0.15–0.65 kg
    WHEN n <= 40  THEN ROUND(0.10 + ( (n % 10)*0.03 ), 3)   -- moda ~0.10–0.37 kg
    ELSE               ROUND(1.00 + ( (n % 10)*0.50 ), 3)   -- hogar ~1.00–6.00 kg
  END AS peso_kg,
  CASE
    WHEN n <= 25  THEN ROUND(0.0010 + ( (n % 10)*0.0002 ), 4)  -- 0.0010–0.0028 m3
    WHEN n <= 40  THEN ROUND(0.0006 + ( (n % 10)*0.0001 ), 4)  -- 0.0006–0.0015 m3
    ELSE               ROUND(0.0100 + ( (n % 10)*0.0020 ), 4)  -- 0.0100–0.0280 m3
  END AS volumen_m3,
  CASE
    WHEN n <= 25  THEN 200000 + (n*20000)   -- electrónicos 220.000–700.000
    WHEN n <= 40  THEN  30000 + (n* 5000)   -- moda  80.000–230.000
    ELSE               120000 + (n*15000)   -- hogar 135.000–1.020.000
  END AS valor
FROM (
  SELECT a.n*10 + b.n + 1 AS n
  FROM (SELECT 0 n UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5) a
  CROSS JOIN (SELECT 0 n UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) b
) nums
WHERE n BETWEEN 1 AND 60
ON DUPLICATE KEY UPDATE
  nombre=VALUES(nombre),
  categoria_id=VALUES(categoria_id),
  peso_kg=VALUES(peso_kg),
  volumen_m3=VALUES(volumen_m3),
  valor=VALUES(valor);

COMMIT;
