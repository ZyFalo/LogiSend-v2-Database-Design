USE logisend3;
START TRANSACTION;

-- Envío 1: ACME -> María (Bogotá -> Medellín) EXPRESS
INSERT INTO envio
 (codigo_rastreo, cliente_remitente_id, cliente_destinatario_id,
  origen_bodega_id, destino_bodega_id, tipo_servicio_id, estado_actual_id,
  piezas, peso_kg, volumen_m3, valor_declarado, fecha_compromiso, obs)
VALUES
 ('LS2025090801',
  (SELECT id FROM cliente WHERE razon_social='ACME S.A.'),
  (SELECT id FROM cliente WHERE nombre='María' AND apellido='López'),
  (SELECT id FROM bodega WHERE codigo='BOG-01'),
  (SELECT id FROM bodega WHERE codigo='MED-01'),
  (SELECT id FROM tipo_servicio WHERE codigo='EXPRESS'),
  (SELECT id FROM estado_envio WHERE codigo='CREADO'),
  2, 3.200, 0.0132, 2000000,
  DATE_ADD(NOW(), INTERVAL 24 HOUR),
  'Pedido electrónico y hogar');

-- Ítems del envío
INSERT INTO envio_item (envio_id, producto_id, descripcion, peso_kg, alto_cm, ancho_cm, largo_cm, cantidad)
SELECT e.id, p.id, 'Smartphone X', 0.200, 15, 8, 2, 1
FROM envio e, producto p
WHERE e.codigo_rastreo='LS2025090801' AND p.sku='P-SMART-01';

INSERT INTO envio_item (envio_id, producto_id, descripcion, peso_kg, alto_cm, ancho_cm, largo_cm, cantidad)
SELECT e.id, p.id, 'Licuadora 500W', 2.800, 35, 25, 25, 1
FROM envio e, producto p
WHERE e.codigo_rastreo='LS2025090801' AND p.sku='P-HOGAR-01';

-- Historial de estados (CREADO -> EN_TRANSITO)
INSERT INTO envio_estado_historial (envio_id, estado_id, usuario_id, comentario)
SELECT e.id, (SELECT id FROM estado_envio WHERE codigo='CREADO'),
       (SELECT id FROM usuario WHERE username='operador1'), 'Creación del envío'
FROM envio e WHERE e.codigo_rastreo='LS2025090801';

UPDATE envio
SET estado_actual_id = (SELECT id FROM estado_envio WHERE codigo='EN_TRANSITO')
WHERE codigo_rastreo='LS2025090801';

INSERT INTO envio_estado_historial (envio_id, estado_id, usuario_id, comentario)
SELECT e.id, (SELECT id FROM estado_envio WHERE codigo='EN_TRANSITO'),
       (SELECT id FROM usuario WHERE username='operador1'), 'Despachado hacia MED-01'
FROM envio e WHERE e.codigo_rastreo='LS2025090801';

-- Tracking GPS (Bogotá -> Medellín: puntos aproximados)
INSERT INTO seguimiento_evento (envio_id, fecha, lat, lon, precision_m, velocidad_kmh, fuente, comentario)
SELECT e.id, NOW(), 4.7110, -74.0721, 10, 0, 'HUB','Salida BOG-01'
FROM envio e WHERE e.codigo_rastreo='LS2025090801';

INSERT INTO seguimiento_evento (envio_id, fecha, lat, lon, precision_m, velocidad_kmh, fuente, comentario)
SELECT e.id, DATE_ADD(NOW(), INTERVAL 2 HOUR), 5.0260, -73.9990, 12, 60, 'GPS','En ruta'
FROM envio e WHERE e.codigo_rastreo='LS2025090801';

INSERT INTO seguimiento_evento (envio_id, fecha, lat, lon, precision_m, velocidad_kmh, fuente, comentario)
SELECT e.id, DATE_ADD(NOW(), INTERVAL 8 HOUR), 6.2442, -75.5812, 15, 20, 'GPS','Arribo a MED-01'
FROM envio e WHERE e.codigo_rastreo='LS2025090801';

-- Viaje y paradas (conductor en moto)
INSERT INTO viaje (vehiculo_id, conductor_id, fecha_inicio, fecha_fin_estimada, estado, obs)
VALUES (
 (SELECT id FROM vehiculo WHERE placa='ABC12A'),
 (SELECT id FROM empleado WHERE email='luis.rios@logi.co'),
 NOW(), DATE_ADD(NOW(), INTERVAL 10 HOUR), 'EN_CURSO','Despacho BOG→MED');

INSERT INTO viaje_parada (viaje_id, orden, tipo, bodega_id, envio_id, fecha, comentario)
VALUES (
 (SELECT id FROM viaje ORDER BY id DESC LIMIT 1), 1, 'PICKUP',
 (SELECT id FROM bodega WHERE codigo='BOG-01'),
 (SELECT id FROM envio WHERE codigo_rastreo='LS2025090801'),
 NOW(), 'Recolectado en BOG-01');

INSERT INTO viaje_parada (viaje_id, orden, tipo, bodega_id, envio_id, fecha, comentario)
VALUES (
 (SELECT id FROM viaje ORDER BY id DESC LIMIT 1), 2, 'DELIVERY',
 (SELECT id FROM bodega WHERE codigo='MED-01'),
 (SELECT id FROM envio WHERE codigo_rastreo='LS2025090801'),
 DATE_ADD(NOW(), INTERVAL 8 HOUR), 'Entregado en MED-01 (hub)');

-- Marcar como EN_REPARTO y luego ENTREGADO (simulado)
UPDATE envio
SET estado_actual_id = (SELECT id FROM estado_envio WHERE codigo='EN_REPARTO')
WHERE codigo_rastreo='LS2025090801';

INSERT INTO envio_estado_historial (envio_id, estado_id, usuario_id, comentario)
SELECT e.id, (SELECT id FROM estado_envio WHERE codigo='EN_REPARTO'),
       (SELECT id FROM usuario WHERE username='operador1'), 'En reparto urbano'
FROM envio e WHERE e.codigo_rastreo='LS2025090801';

UPDATE envio
SET estado_actual_id = (SELECT id FROM estado_envio WHERE codigo='ENTREGADO'),
    fecha_entrega_real = DATE_ADD(NOW(), INTERVAL 9 HOUR)
WHERE codigo_rastreo='LS2025090801';

INSERT INTO envio_estado_historial (envio_id, estado_id, usuario_id, comentario)
SELECT e.id, (SELECT id FROM estado_envio WHERE codigo='ENTREGADO'),
       (SELECT id FROM usuario WHERE username='operador1'), 'Entregado a cliente final'
FROM envio e WHERE e.codigo_rastreo='LS2025090801';

COMMIT;
