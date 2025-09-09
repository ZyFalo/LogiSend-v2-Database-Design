USE logisend3;
START TRANSACTION;

-- Factura al remitente (ACME)
INSERT INTO factura (cliente_id, numero, fecha_emision, estado, subtotal, impuestos, total)
VALUES (
 (SELECT id FROM cliente WHERE razon_social='ACME S.A.'),
 'FAC-2025-0001', CURDATE(), 'EMITIDA', 1800000, 342000, 2142000
);

-- Detalle: cargo por envío (valor arbitrario de ejemplo)
INSERT INTO factura_detalle (factura_id, envio_id, concepto, cantidad, precio_unitario, total)
VALUES (
 (SELECT id FROM factura WHERE numero='FAC-2025-0001'),
 (SELECT id FROM envio WHERE codigo_rastreo='LS2025090801'),
 'Servicio de transporte EXPRESS', 1, 1800000, 1800000
);

-- Pago parcial o total
INSERT INTO pago (factura_id, metodo, monto, referencia)
VALUES (
 (SELECT id FROM factura WHERE numero='FAC-2025-0001'),
 'TRANSFER', 2142000, 'TRX-0001'
);

-- Marcar como PAGADA
UPDATE factura SET estado='PAGADA'
WHERE numero='FAC-2025-0001';

COMMIT;
