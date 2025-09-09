USE logisend3;
START TRANSACTION;

INSERT INTO vehiculo (tipo_vehiculo_id, placa, capacidad_kg, volumen_m3)
VALUES
 ((SELECT id FROM tipo_vehiculo WHERE codigo='MOTO'),'ABC12A',50,0.5),
 ((SELECT id FROM tipo_vehiculo WHERE codigo='VAN'),'XYZ345',800,5.0);

INSERT INTO vehiculo_conductor (vehiculo_id, empleado_id, vigente_desde)
VALUES
 ((SELECT id FROM vehiculo WHERE placa='ABC12A'),
  (SELECT id FROM empleado WHERE email='luis.rios@logi.co'), CURDATE());

COMMIT;
