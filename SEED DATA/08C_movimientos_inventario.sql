USE logisend3;
START TRANSACTION;

-- Usuario operador para registrar movimientos
SET @usr_admin := (SELECT id FROM usuario WHERE username='admin');

-- 12 movimientos variados, siempre referenciando por códigos existentes
INSERT INTO movimiento_inventario (bodega_id, producto_id, tipo, cantidad, referencia, usuario_id)
SELECT (SELECT id FROM bodega WHERE codigo='BOG-01'),
       (SELECT id FROM producto WHERE sku='P-ELEC-001'),
       'IN', 20, 'SEED-BATCH-01', @usr_admin;
INSERT INTO movimiento_inventario (bodega_id, producto_id, tipo, cantidad, referencia, usuario_id)
SELECT (SELECT id FROM bodega WHERE codigo='BOG-02'),
       (SELECT id FROM producto WHERE sku='P-ELEC-005'),
       'OUT', 5, 'SALE-ORD-0001', @usr_admin;
INSERT INTO movimiento_inventario (bodega_id, producto_id, tipo, cantidad, referencia, usuario_id)
SELECT (SELECT id FROM bodega WHERE codigo='MED-01'),
       (SELECT id FROM producto WHERE sku='P-HOG-003'),
       'IN', 10, 'SEED-BATCH-02', @usr_admin;
INSERT INTO movimiento_inventario (bodega_id, producto_id, tipo, cantidad, referencia, usuario_id)
SELECT (SELECT id FROM bodega WHERE codigo='CALI-01'),
       (SELECT id FROM producto WHERE sku='P-MODA-002'),
       'IN', 50, 'SEED-BATCH-03', @usr_admin;
INSERT INTO movimiento_inventario (bodega_id, producto_id, tipo, cantidad, referencia, usuario_id)
SELECT (SELECT id FROM bodega WHERE codigo='BAQ-01'),
       (SELECT id FROM producto WHERE sku='P-ELEC-010'),
       'OUT', 8, 'SALE-ORD-0002', @usr_admin;
INSERT INTO movimiento_inventario (bodega_id, producto_id, tipo, cantidad, referencia, usuario_id)
SELECT (SELECT id FROM bodega WHERE codigo='BUC-02'),
       (SELECT id FROM producto WHERE sku='P-HOG-008'),
       'IN', 12, 'REPL-0002', @usr_admin;
INSERT INTO movimiento_inventario (bodega_id, producto_id, tipo, cantidad, referencia, usuario_id)
SELECT (SELECT id FROM bodega WHERE codigo='CTG-03'),
       (SELECT id FROM producto WHERE sku='P-MODA-012'),
       'OUT', 6, 'SALE-ORD-0003', @usr_admin;
INSERT INTO movimiento_inventario (bodega_id, producto_id, tipo, cantidad, referencia, usuario_id)
SELECT (SELECT id FROM bodega WHERE codigo='PER-04'),
       (SELECT id FROM producto WHERE sku='P-ELEC-015'),
       'IN', 15, 'REPL-0003', @usr_admin;
INSERT INTO movimiento_inventario (bodega_id, producto_id, tipo, cantidad, referencia, usuario_id)
SELECT (SELECT id FROM bodega WHERE codigo='MZL-05'),
       (SELECT id FROM producto WHERE sku='P-HOG-012'),
       'OUT', 7, 'SALE-ORD-0004', @usr_admin;
INSERT INTO movimiento_inventario (bodega_id, producto_id, tipo, cantidad, referencia, usuario_id)
SELECT (SELECT id FROM bodega WHERE codigo='PST-02'),
       (SELECT id FROM producto WHERE sku='P-ELEC-020'),
       'IN', 22, 'REPL-0004', @usr_admin;
INSERT INTO movimiento_inventario (bodega_id, producto_id, tipo, cantidad, referencia, usuario_id)
SELECT (SELECT id FROM bodega WHERE codigo='CUC-03'),
       (SELECT id FROM producto WHERE sku='P-MODA-010'),
       'OUT', 9, 'SALE-ORD-0005', @usr_admin;
INSERT INTO movimiento_inventario (bodega_id, producto_id, tipo, cantidad, referencia, usuario_id)
SELECT (SELECT id FROM bodega WHERE codigo='MED-02'),
       (SELECT id FROM producto WHERE sku='P-HOG-015'),
       'AJUSTE', 3, 'INV-ADJ-01', @usr_admin;

COMMIT;
