USE logisend3;
START TRANSACTION;

INSERT INTO sucursal (codigo,nombre,ciudad,direccion) VALUES
 ('BOG','Sucursal Bogotá','Bogotá','Cra 10 # 20-30'),
 ('MED','Sucursal Medellín','Medellín','Av Poblado # 100'),
 ('CALI','Sucursal Cali','Cali','Calle 9 # 50-60');

INSERT INTO bodega (sucursal_id, codigo, nombre, direccion) VALUES
 ((SELECT id FROM sucursal WHERE codigo='BOG'),'BOG-01','Bodega Norte','Zona Norte'),
 ((SELECT id FROM sucursal WHERE codigo='BOG'),'BOG-02','Bodega Centro','Zona Centro'),
 ((SELECT id FROM sucursal WHERE codigo='MED'),'MED-01','Bodega Sur','Zona Sur'),
 ((SELECT id FROM sucursal WHERE codigo='CALI'),'CALI-01','Bodega Occidente','Zona O');

COMMIT;
