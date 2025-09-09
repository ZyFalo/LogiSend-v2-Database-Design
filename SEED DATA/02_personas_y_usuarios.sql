USE logisend3;
START TRANSACTION;

-- Clientes (uno jurídico y dos naturales)
INSERT INTO cliente (tipo, razon_social, documento, email, telefono, activo)
VALUES ('JUR','ACME S.A.','900123456','contacto@acme.co','3000000000',1);

INSERT INTO cliente (tipo, nombre, apellido, documento, email, telefono, activo)
VALUES ('NAT','María','López','1012345678','maria.lopez@email.com','3111111111',1),
       ('NAT','Juan','Pérez','1023456789','juan.perez@email.com','3222222222',1);

-- Empleados
INSERT INTO empleado (sucursal_id, nombres, apellidos, email, telefono)
VALUES
 ((SELECT id FROM sucursal WHERE codigo='BOG'),'Ana','García','ana.garcia@logi.co','3001111111'),
 ((SELECT id FROM sucursal WHERE codigo='BOG'),'Carlos','Mora','carlos.mora@logi.co','3002222222'),
 ((SELECT id FROM sucursal WHERE codigo='MED'),'Luis','Ríos','luis.rios@logi.co','3003333333');

-- Contratos
INSERT INTO contrato_empleado (empleado_id, cargo_id, vigente_desde, salario)
VALUES
 ((SELECT e.id FROM empleado e WHERE e.email='ana.garcia@logi.co'),
  (SELECT id FROM cargo WHERE codigo='GERENTE'), CURDATE(), 8000000),
 ((SELECT e.id FROM empleado e WHERE e.email='carlos.mora@logi.co'),
  (SELECT id FROM cargo WHERE codigo='OPERADOR_LOG'), CURDATE(), 3000000),
 ((SELECT e.id FROM empleado e WHERE e.email='luis.rios@logi.co'),
  (SELECT id FROM cargo WHERE codigo='CONDUCTOR'), CURDATE(), 2800000);

-- Usuarios (hashes de ejemplo)
INSERT INTO usuario (empleado_id, username, password_hash, activo)
VALUES
 ((SELECT id FROM empleado WHERE email='ana.garcia@logi.co'),'admin','hashed:password',1),
 ((SELECT id FROM empleado WHERE email='carlos.mora@logi.co'),'operador1','hashed:password',1),
 ((SELECT id FROM empleado WHERE email='luis.rios@logi.co'),'conductor1','hashed:password',1);

-- Usuario cliente corporativo
INSERT INTO usuario (cliente_id, username, password_hash, activo)
VALUES ((SELECT id FROM cliente WHERE razon_social='ACME S.A.'),'cliente.acme','hashed:password',1);

-- Roles de usuarios
INSERT INTO usuario_rol (usuario_id, rol_id)
VALUES
 ((SELECT id FROM usuario WHERE username='admin'), (SELECT id FROM rol WHERE codigo='ADMIN')),
 ((SELECT id FROM usuario WHERE username='operador1'), (SELECT id FROM rol WHERE codigo='OPERADOR')),
 ((SELECT id FROM usuario WHERE username='conductor1'), (SELECT id FROM rol WHERE codigo='OPERADOR')),
 ((SELECT id FROM usuario WHERE username='cliente.acme'), (SELECT id FROM rol WHERE codigo='CLIENTE'));

COMMIT;
