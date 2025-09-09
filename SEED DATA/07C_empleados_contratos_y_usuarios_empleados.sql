USE logisend3;
START TRANSACTION;

-- ===== Objetivo: 10 empleados por sucursal =====
-- Reglas:
--  BOG tiene ya #01 Ana y #02 Carlos  -> crear #03..#10
--  MED tiene ya #01 Luis               -> crear #02..#10
--  Otras sucursales                    -> crear #01..#10
--  Email/username: emp.<sucursal>.<nn>@logi.co
--  Cargos: #01=GERENTE, #02-#03=CONDUCTOR, #04-#10=OPERADOR_LOG

-- Derivar tabla de números 1..10 (sin CTE)
SET @dummy := 0;
-- Insertar empleados faltantes con NOT EXISTS por email clave
INSERT INTO empleado (sucursal_id, nombres, apellidos, email, telefono, activo)
SELECT s.id,
       CONCAT('Emp ', s.codigo, ' ', LPAD(n.n,2,'0'), ' Nombre'),
       CONCAT('Apellido', LPAD(n.n,2,'0')),
       CONCAT('emp.', LOWER(s.codigo), '.', LPAD(n.n,2,'0'), '@logi.co'),
       CONCAT('300', LPAD(s.id,3,'0'), LPAD(n.n,2,'0'), LPAD(s.id,2,'0')),
       1
FROM sucursal s
JOIN (
  SELECT 1 AS n UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5
  UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9 UNION ALL SELECT 10
) AS n
WHERE s.codigo IN ('BOG','MED','CALI','BAQ','BUC','CTG','PER','MZL','PST','CUC')
  AND (
       (s.codigo='BOG' AND n.n BETWEEN 3 AND 10) OR
       (s.codigo='MED' AND n.n BETWEEN 2 AND 10) OR
       (s.codigo NOT IN ('BOG','MED') AND n.n BETWEEN 1 AND 10)
  )
  AND NOT EXISTS (
    SELECT 1
    FROM empleado e2
    WHERE e2.sucursal_id = s.id
      AND e2.email = CONCAT('emp.', LOWER(s.codigo), '.', LPAD(n.n,2,'0'), '@logi.co')
  );

-- Reemplaza SOLO el bloque B) de contratos por este
INSERT INTO contrato_empleado (empleado_id, cargo_id, vigente_desde, salario)
SELECT e.id,
       CASE
         WHEN e.nn = 1 THEN (SELECT id FROM cargo WHERE codigo='GERENTE')
         WHEN e.nn IN (2,3) THEN (SELECT id FROM cargo WHERE codigo='CONDUCTOR')
         ELSE (SELECT id FROM cargo WHERE codigo='OPERADOR_LOG')
       END AS cargo_id,
       CURDATE(),
       CASE
         WHEN e.nn = 1 THEN 8000000
         WHEN e.nn IN (2,3) THEN 2800000
         ELSE 3000000
       END AS salario
FROM (
  SELECT em.id,
         CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(em.email, '@', 1), '.', -1) AS UNSIGNED) AS nn
  FROM empleado em
  WHERE em.email LIKE 'emp.%@logi.co'
) AS e
LEFT JOIN contrato_empleado ce ON ce.empleado_id = e.id
WHERE ce.id IS NULL;

-- Usuarios para empleados sin usuario
INSERT INTO usuario (empleado_id, username, password_hash, activo)
SELECT em.id,
       REPLACE(em.email,'@logi.co','') AS username,
       'hashed:seed',
       1
FROM empleado em
LEFT JOIN usuario u ON u.empleado_id = em.id
WHERE em.email LIKE 'emp.%@logi.co'
  AND u.id IS NULL;

-- Roles: ADMIN si GERENTE, OPERADOR en otro caso (cuando no tenga aún rol)
INSERT INTO usuario_rol (usuario_id, rol_id)
SELECT u.id,
       CASE
         WHEN ce.cargo_id = (SELECT id FROM cargo WHERE codigo='GERENTE')
              THEN (SELECT id FROM rol WHERE codigo='ADMIN')
         ELSE (SELECT id FROM rol WHERE codigo='OPERADOR')
       END AS rol_id
FROM usuario u
JOIN empleado e  ON e.id = u.empleado_id
JOIN contrato_empleado ce ON ce.empleado_id = e.id
LEFT JOIN usuario_rol ur ON ur.usuario_id = u.id
WHERE ur.usuario_id IS NULL;

COMMIT;
