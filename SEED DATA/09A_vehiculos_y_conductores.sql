USE logisend3;
START TRANSACTION;

-- =========================================
-- 11.A) Vehículos: completa al menos 30
-- (ya existen 'ABC12A' y 'XYZ345' del seed)
-- =========================================
INSERT INTO vehiculo (tipo_vehiculo_id, placa, capacidad_kg, volumen_m3, activo)
VALUES
((SELECT id FROM tipo_vehiculo WHERE codigo='MOTO'),'AAA01A',50,0.5,1),
((SELECT id FROM tipo_vehiculo WHERE codigo='MOTO'),'BBB02B',50,0.5,1),
((SELECT id FROM tipo_vehiculo WHERE codigo='MOTO'),'CCC03C',50,0.5,1),
((SELECT id FROM tipo_vehiculo WHERE codigo='MOTO'),'DDD04D',50,0.5,1),
((SELECT id FROM tipo_vehiculo WHERE codigo='MOTO'),'EEE05E',50,0.5,1),
((SELECT id FROM tipo_vehiculo WHERE codigo='MOTO'),'FFF06F',50,0.5,1),
((SELECT id FROM tipo_vehiculo WHERE codigo='MOTO'),'GGG07G',50,0.5,1),
((SELECT id FROM tipo_vehiculo WHERE codigo='MOTO'),'HHH08H',50,0.5,1),
((SELECT id FROM tipo_vehiculo WHERE codigo='MOTO'),'III09I',50,0.5,1),
((SELECT id FROM tipo_vehiculo WHERE codigo='MOTO'),'JJJ10J',50,0.5,1),

((SELECT id FROM tipo_vehiculo WHERE codigo='VAN'),'VAN111',800,5.0,1),
((SELECT id FROM tipo_vehiculo WHERE codigo='VAN'),'VAN222',800,5.0,1),
((SELECT id FROM tipo_vehiculo WHERE codigo='VAN'),'VAN333',800,5.0,1),
((SELECT id FROM tipo_vehiculo WHERE codigo='VAN'),'VAN444',800,5.0,1),
((SELECT id FROM tipo_vehiculo WHERE codigo='VAN'),'VAN555',800,5.0,1),
((SELECT id FROM tipo_vehiculo WHERE codigo='VAN'),'VAN666',800,5.0,1),
((SELECT id FROM tipo_vehiculo WHERE codigo='VAN'),'VAN777',800,5.0,1),
((SELECT id FROM tipo_vehiculo WHERE codigo='VAN'),'VAN888',800,5.0,1),

((SELECT id FROM tipo_vehiculo WHERE codigo='CAMION'),'CAM901',4000,20.0,1),
((SELECT id FROM tipo_vehiculo WHERE codigo='CAMION'),'CAM902',4000,20.0,1),
((SELECT id FROM tipo_vehiculo WHERE codigo='CAMION'),'CAM903',4000,20.0,1),
((SELECT id FROM tipo_vehiculo WHERE codigo='CAMION'),'CAM904',4000,20.0,1),
((SELECT id FROM tipo_vehiculo WHERE codigo='CAMION'),'CAM905',4000,20.0,1),
((SELECT id FROM tipo_vehiculo WHERE codigo='CAMION'),'CAM906',4000,20.0,1),
((SELECT id FROM tipo_vehiculo WHERE codigo='CAMION'),'CAM907',4000,20.0,1),
((SELECT id FROM tipo_vehiculo WHERE codigo='CAMION'),'CAM908',4000,20.0,1)
ON DUPLICATE KEY UPDATE
  tipo_vehiculo_id=VALUES(tipo_vehiculo_id),
  capacidad_kg=VALUES(capacidad_kg),
  volumen_m3=VALUES(volumen_m3),
  activo=VALUES(activo);

-- Ya existen también:
-- MOTO 'ABC12A' y VAN 'XYZ345' del seed inicial.

-- =========================================
-- 11.B) Asignar conductor a cada vehículo
--  Preferir empleados con cargo CONDUCTOR;
--  si faltan, completar con otros empleados.
--  Evita duplicar: sólo vehículos sin asignación previa.
-- =========================================

-- 1) Lista de vehículos sin ninguna asignación aún
DROP TEMPORARY TABLE IF EXISTS tmp_veh_sin_asig;
CREATE TEMPORARY TABLE tmp_veh_sin_asig
SELECT v.id AS vehiculo_id
FROM vehiculo v
LEFT JOIN vehiculo_conductor vc ON vc.vehiculo_id = v.id
GROUP BY v.id
HAVING COUNT(vc.id) = 0;

-- 2) Lista de candidatos a conductor (conductores primero, luego el resto)
DROP TEMPORARY TABLE IF EXISTS tmp_conductores_orden;
CREATE TEMPORARY TABLE tmp_conductores_orden
SELECT e.id AS empleado_id
FROM empleado e
JOIN contrato_empleado ce ON ce.empleado_id = e.id
JOIN cargo c ON c.id = ce.cargo_id
WHERE c.codigo='CONDUCTOR'
UNION ALL
SELECT e.id
FROM empleado e
JOIN contrato_empleado ce ON ce.empleado_id = e.id
LEFT JOIN (
  SELECT e2.id
  FROM empleado e2
  JOIN contrato_empleado ce2 ON ce2.empleado_id = e2.id
  JOIN cargo c2 ON c2.id = ce2.cargo_id
  WHERE c2.codigo='CONDUCTOR'
) t ON t.id = e.id
WHERE t.id IS NULL;

-- 3) Enumerar filas con variables para emparejar 1:1
SET @rn_v := 0;
DROP TEMPORARY TABLE IF EXISTS tmp_veh_enum;
CREATE TEMPORARY TABLE tmp_veh_enum
SELECT (@rn_v:=@rn_v+1) AS rn, vehiculo_id
FROM tmp_veh_sin_asig
ORDER BY vehiculo_id;

SET @rn_e := 0;
DROP TEMPORARY TABLE IF EXISTS tmp_cond_enum;
CREATE TEMPORARY TABLE tmp_cond_enum
SELECT (@rn_e:=@rn_e+1) AS rn, empleado_id
FROM tmp_conductores_orden
ORDER BY empleado_id;

-- 4) Insertar asignaciones (usa fecha de hoy; respeta UNIQUE(vehiculo_id, vigente_desde))
INSERT INTO vehiculo_conductor (vehiculo_id, empleado_id, vigente_desde)
SELECT v.vehiculo_id, e.empleado_id, CURDATE()
FROM tmp_veh_enum v
JOIN tmp_cond_enum e ON e.rn = v.rn
-- evita choque si ya existe (vehiculo_id, CURDATE())
LEFT JOIN vehiculo_conductor vc
  ON vc.vehiculo_id = v.vehiculo_id AND vc.vigente_desde = CURDATE()
WHERE vc.id IS NULL;

-- Limpieza de temporales
DROP TEMPORARY TABLE IF EXISTS tmp_veh_sin_asig;
DROP TEMPORARY TABLE IF EXISTS tmp_conductores_orden;
DROP TEMPORARY TABLE IF EXISTS tmp_veh_enum;
DROP TEMPORARY TABLE IF EXISTS tmp_cond_enum;

COMMIT;
