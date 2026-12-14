-- =====================================================================
-- SCRIPT DE CONSULTAS (R.F.01 - R.F.10) Y CURSORES (FitUS)
-- =====================================================================

-- R.F.01. Consulta de recaudación total en tienda por categoría de producto
SELECT p.categoria, SUM(v.importe_total) AS recaudacion_total
FROM Productos p
INNER JOIN Ventas v ON p.id = v.id_producto
GROUP BY p.categoria
ORDER BY recaudacion_total DESC;

-- R.F.02. Consulta del número total de socios por plan de suscripción
SELECT tipo_plan, COUNT(*) AS total_socios
FROM Subscripciones
GROUP BY tipo_plan;

-- R.F.03. Consulta de asistencia media por actividad en clases dirigidas
-- (Requiere subconsulta: primero contamos asistentes por clase y luego hacemos la media por actividad)
SELECT actividad, AVG(num_asistencias) AS asistencia_media
FROM(
	SELECT c.id, c.actividad, COUNT(r.id) AS num_asistencias
	FROM ClasesDirigidas c
	LEFT JOIN reservas r ON c.id = r.id_clase AND r.confirmacion_asistencia = TRUE
	GROUP BY c.id, c.actividad
) AS AsistenciaPorClase
GROUP BY actividad;

-- R.F.04. Consulta de precios mínimo y máximo de productos por categoría
SELECT categoria,
	MIN(precio_unitario) AS precio_minimo,
	MAX(precio_unitario) AS precio_maximo
FROM Productos
GROUP BY categoria;

-- R.F.05. Consulta del total de sesiones impartidas por cada entrenador personal
SELECT e.id AS id_entrenador, e.dni, e.nombre, e.apellidos,
	COUNT(s.id) AS total_sesiones_realizadas
FROM EntrenadoresPersonales ep
INNER JOIN Empleados e ON ep.id_empleado = e.id
LEFT JOIN SesionesEntreno s ON ep.id_empleado = s.id_empleado AND s.estado_cita = 'REALIZADA'
GROUP BY e.id, e.dni, e.nombre, e.apellidos;

-- R.F.06. Consulta del gasto total y gasto medio en tienda por socio
SELECT s.id AS id_socio, s.dni, s.nombre, s.apellidos,
	SUM(v.importe_total) AS gasto_total,
	AVG(v.importe_total) AS gasto_medio
FROM Socios s
INNER JOIN Ventas v ON s.id=v.id_socio
GROUP BY s.id, s.dni, s.nombre, s.apellidos
ORDER BY gasto_total DESC;

-- R.F.07. Consulta de consumo total de bebidas isotónicas por socio (Plan Ultimate)
SELECT s.id AS id_socio, s.dni, s.nombre, s.apellidos,
	COUNT(d.id) AS total_dispensaciones,
	IFNULL(SUM(d.volumen),0) AS volumen_total_ml
FROM Socios s
INNER JOIN Subscripciones sub ON sub.id_socio = s.id
LEFT JOIN DispensacionesBebida d ON s.id=d.id_socio
WHERE sub.tipo_plan='ULTIMATE'
GROUP BY s.id,s.dni,s.nombre,s.apellidos;

-- R.F.08. Consulta de capacidad mínima y máxima de las salas por tipo de actividad
SELECT c.actividad, 
	MIN(sa.aforo_maximo) AS aforo_minimo,
	MAX(sa.aforo_maximo) AS aforo_maximo
FROM ClasesDirigidas c
INNER JOIN Salas sa ON c.id_sala=sa.id
GROUP BY c.actividad;

-- R.F.09. Consulta de facturación y cantidad de bonos vendidos por modalidad
-- (En CreacionTablasSQL.sql la tabla Bonos no tiene columna 'tipo', así que se agrupa por n_sesiones_incluidas)
SELECT b.n_sesiones_incluidas, 
	COUNT(*) AS bonos_vendidos,
	SUM(b.precio) AS importe_total_recaudado
FROM bonos b
GROUP BY b.n_sesiones_incluidas
ORDER BY b.n_sesiones_incluidas ASC;

-- R.F.10. Consulta de duración media, mínima y máxima de sesiones por entrenador (agrupadas por socio entrenado)
SELECT e.id AS id_entrenador, e.nombre AS nombre_entrenador, e.apellidos AS apellidos_entrenador, so.id AS id_socio, so.nombre AS nombre_socio, so.apellidos AS apellidos_socio,
	AVG(se.duracion) AS duracion_media_mins,
	MIN(se.duracion) AS duracion_minima_mins,
	MAX(se.duracion) AS duracion_maxima_mins
FROM SesionesEntreno se
INNER JOIN empleados e ON se.id_empleado=e.id
INNER JOIN socios so ON  se.id_socio=so.id
GROUP BY e.id,e.nombre,e.apellidos,so.id,so.nombre,so.apellidos;

-- Consulta extra para having: Producto/s más vendido/s en unidades
SELECT p.id, p.nombre, SUM(v.cantidad) AS total_unidades
FROM Productos p
INNER JOIN Ventas v ON p.id = v.id_producto
GROUP BY p.id, p.nombre
HAVING SUM(v.cantidad) >= ALL (
    SELECT SUM(v2.cantidad)
    FROM Ventas v2
    GROUP BY v2.id_producto
);
