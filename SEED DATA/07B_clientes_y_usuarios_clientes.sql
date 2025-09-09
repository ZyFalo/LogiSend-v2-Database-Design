USE logisend3;
START TRANSACTION;

-- ===== Objetivos: 10 JUR y 20 NAT (incluyendo los que ya existen) =====
-- Variables para JUR
SET @jur_total := 10;
SELECT @jur_existing := COUNT(*) FROM cliente WHERE tipo='JUR';
SET @jur_missing := GREATEST(0, @jur_total - @jur_existing);
-- Base de documentos (evita choque con existentes)
SELECT @jur_doc_base := GREATEST(
  900200000,
  COALESCE(MAX(CAST(documento AS UNSIGNED)), 0)
) FROM cliente WHERE tipo='JUR' AND documento REGEXP '^[0-9]+$';

-- Números 1..20 (derivado, sin CTE)
-- Insertar JUR faltantes
INSERT INTO cliente (tipo, razon_social, documento, email, telefono, activo)
SELECT 'JUR',
       CONCAT('Empresa Demo ', @jur_existing + n, ' S.A.S.'),
       @jur_doc_base + n,
       CONCAT('empresa', LPAD(@jur_existing + n, 2, '0'), '@demo.co'),
       CONCAT('30033', LPAD(@jur_existing + n, 4, '0')),
       1
FROM (
  SELECT 1 AS n UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5
  UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9 UNION ALL SELECT 10
  UNION ALL SELECT 11 UNION ALL SELECT 12 UNION ALL SELECT 13 UNION ALL SELECT 14 UNION ALL SELECT 15
  UNION ALL SELECT 16 UNION ALL SELECT 17 UNION ALL SELECT 18 UNION ALL SELECT 19 UNION ALL SELECT 20
) AS nums
WHERE n <= @jur_missing;

-- Variables para NAT
SET @nat_total := 20;
SELECT @nat_existing := COUNT(*) FROM cliente WHERE tipo='NAT';
SET @nat_missing := GREATEST(0, @nat_total - @nat_existing);
SELECT @nat_doc_base := GREATEST(
  1030000000,
  COALESCE(MAX(CAST(documento AS UNSIGNED)), 0)
) FROM cliente WHERE tipo='NAT' AND documento REGEXP '^[0-9]+$';

-- Insertar NAT faltantes
INSERT INTO cliente (tipo, nombre, apellido, documento, email, telefono, activo)
SELECT 'NAT',
       CONCAT('ClienteNat', LPAD(@nat_existing + n, 2, '0')),
       CONCAT('Apellido', LPAD(@nat_existing + n, 2, '0')),
       @nat_doc_base + n,
       CONCAT('nat', LPAD(@nat_existing + n, 2, '0'), '@mail.com'),
       CONCAT('311', LPAD(@nat_existing + n, 7, '0')),
       1
FROM (
  SELECT 1 AS n UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5
  UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9 UNION ALL SELECT 10
  UNION ALL SELECT 11 UNION ALL SELECT 12 UNION ALL SELECT 13 UNION ALL SELECT 14 UNION ALL SELECT 15
  UNION ALL SELECT 16 UNION ALL SELECT 17 UNION ALL SELECT 18 UNION ALL SELECT 19 UNION ALL SELECT 20
) AS nums
WHERE n <= @nat_missing;

-- Crear usuarios para todos los clientes que aún no tengan
INSERT INTO usuario (cliente_id, username, password_hash, activo)
SELECT c.id,
       CONCAT('cli.', LPAD(c.id, 4, '0')),
       'hashed:seed',
       1
FROM cliente c
LEFT JOIN usuario u ON u.cliente_id = c.id
WHERE u.id IS NULL;

-- Asignar rol CLIENTE a esos usuarios si no lo tienen
INSERT INTO usuario_rol (usuario_id, rol_id)
SELECT u.id, (SELECT id FROM rol WHERE codigo='CLIENTE')
FROM usuario u
LEFT JOIN usuario_rol ur
  ON ur.usuario_id = u.id
 AND ur.rol_id = (SELECT id FROM rol WHERE codigo='CLIENTE')
WHERE u.cliente_id IS NOT NULL
  AND ur.usuario_id IS NULL;

COMMIT;
