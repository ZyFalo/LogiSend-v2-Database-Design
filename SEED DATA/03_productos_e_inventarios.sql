USE logisend3;
START TRANSACTION;

-- Productos
INSERT INTO producto (sku, nombre, categoria_id, peso_kg, volumen_m3, valor) VALUES
 ('P-SMART-01','Smartphone X',(SELECT id FROM categoria_producto WHERE nombre='Electrónica'),0.200,0.0012,1500000),
 ('P-MODA-01','Camiseta Algodón',(SELECT id FROM categoria_producto WHERE nombre='Moda'),0.150,0.0008,60000),
 ('P-HOGAR-01','Licuadora 500W',(SELECT id FROM categoria_producto WHERE nombre='Hogar'),2.800,0.0120,320000);

-- Inventario inicial (stock_teorico)
INSERT INTO inventario (bodega_id, producto_id, stock_teorico) VALUES
 ((SELECT id FROM bodega WHERE codigo='BOG-01'), (SELECT id FROM producto WHERE sku='P-SMART-01'), 20),
 ((SELECT id FROM bodega WHERE codigo='BOG-01'), (SELECT id FROM producto WHERE sku='P-MODA-01'), 100),
 ((SELECT id FROM bodega WHERE codigo='MED-01'), (SELECT id FROM producto WHERE sku='P-HOGAR-01'), 15);

-- Movimientos para traza (opcional)
INSERT INTO movimiento_inventario (bodega_id, producto_id, tipo, cantidad, referencia, usuario_id)
SELECT b.id, p.id, 'IN', 20, 'SEED', (SELECT id FROM usuario WHERE username='admin')
FROM bodega b, producto p WHERE b.codigo='BOG-01' AND p.sku='P-SMART-01';

INSERT INTO movimiento_inventario (bodega_id, producto_id, tipo, cantidad, referencia, usuario_id)
SELECT b.id, p.id, 'IN', 100, 'SEED', (SELECT id FROM usuario WHERE username='admin')
FROM bodega b, producto p WHERE b.codigo='BOG-01' AND p.sku='P-MODA-01';

INSERT INTO movimiento_inventario (bodega_id, producto_id, tipo, cantidad, referencia, usuario_id)
SELECT b.id, p.id, 'IN', 15, 'SEED', (SELECT id FROM usuario WHERE username='admin')
FROM bodega b, producto p WHERE b.codigo='MED-01' AND p.sku='P-HOGAR-01';

COMMIT;
