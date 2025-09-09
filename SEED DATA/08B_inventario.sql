USE logisend3;
START TRANSACTION;

-- Crea inventario para combinaciones inexistentes (bodega, producto)
-- Stock pseudo-aleatorio determinista 5..54
INSERT INTO inventario (bodega_id, producto_id, stock_teorico)
SELECT b.id, p.id,
       5 + MOD(b.id*7 + p.id*3, 50) AS stock_calc
FROM bodega b
JOIN producto p
LEFT JOIN inventario i
  ON i.bodega_id = b.id AND i.producto_id = p.id
WHERE i.id IS NULL;

COMMIT;
