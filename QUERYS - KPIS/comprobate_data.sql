-- Sucursales = 10 (BOG, MED, CALI, BAQ, BUC, CTG, PER, MZL, PST, CUC)
SELECT COUNT(*) AS sucursales FROM sucursal;

-- Bodegas = 50 (5 por sucursal)
SELECT s.codigo, COUNT(b.id) AS bodegas
FROM sucursal s
LEFT JOIN bodega b ON b.sucursal_id = s.id
GROUP BY s.id
ORDER BY s.codigo;

-- Clientes: 10 JUR y 20 NAT
SELECT tipo, COUNT(*) AS total FROM cliente GROUP BY tipo;

-- Empleados: 10 por sucursal
SELECT s.codigo, COUNT(e.id) AS empleados
FROM sucursal s
LEFT JOIN empleado e ON e.sucursal_id = s.id
GROUP BY s.id
ORDER BY s.codigo;

-- Contratos = empleados
SELECT (SELECT COUNT(*) FROM empleado) AS empleados,
       (SELECT COUNT(*) FROM contrato_empleado) AS contratos;

-- Usuarios por tipo
SELECT
  SUM(u.empleado_id IS NOT NULL) AS usuarios_empleados,
  SUM(u.cliente_id  IS NOT NULL) AS usuarios_clientes
FROM usuario u;

-- Roles asignados
SELECT r.codigo, COUNT(*) AS usuarios
FROM usuario_rol ur
JOIN rol r ON r.id = ur.rol_id
GROUP BY r.codigo;

-- Verificación opcional
SELECT COUNT(*) AS total_productos FROM producto;

-- Verificación opcional
SELECT COUNT(*) AS filas_inventario FROM inventario;

-- Verificación opcional
SELECT tipo, COUNT(*) AS movimientos FROM movimiento_inventario GROUP BY tipo;

-- Comprobación rápida
SELECT COUNT(*) AS total_vehiculos FROM vehiculo;
SELECT COUNT(*) AS vehiculos_conductor_hoy
FROM vehiculo_conductor WHERE vigente_desde = CURDATE();


-- Chequeos opcionales
SELECT COUNT(*) AS envios_09 FROM envio WHERE codigo_rastreo LIKE 'LS20250909%';
SELECT estado.nombre, COUNT(*) total
FROM envio e JOIN estado_envio estado ON estado.id=e.estado_actual_id
WHERE e.codigo_rastreo LIKE 'LS20250909%'
GROUP BY estado.nombre;

-- ===== Verificaciones rápidas =====
-- Totales de facturas nuevas por estado
SELECT estado, COUNT(*) AS facturas FROM factura
WHERE numero LIKE 'FAC-2025-CL%'
GROUP BY estado;

-- Muestras: 5 detalles
SELECT f.numero, fd.concepto, fd.cantidad, fd.precio_unitario, fd.total
FROM factura f JOIN factura_detalle fd ON fd.factura_id=f.id
WHERE f.numero LIKE 'FAC-2025-CL%'
ORDER BY f.id, fd.id
LIMIT 5;

-- Facturas con pagos
SELECT f.numero, f.total, p.monto, f.estado
FROM factura f
LEFT JOIN pago p ON p.factura_id = f.id
WHERE f.numero LIKE 'FAC-2025-CL%'
ORDER BY f.numero
LIMIT 10;





