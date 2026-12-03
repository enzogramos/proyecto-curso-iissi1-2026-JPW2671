-- ==========================================================
-- SCRIPT DE FUNCIONES Y PROCEDIMIENTOS ALMACENADOS (FitUS)
-- ==========================================================

DELIMITER //

CREATE FUNCTION fn_saldo_sesiones_socio(p_dni VARCHAR(9))
RETURNS INT
READS SQL DATA
BEGIN
	DECLARE v_saldo INT;
	
	SELECT saldo_sesiones INTO v_saldo
	FROM socios
	WHERE dni = p.dni;
	
	RETURN v_saldo;
END //

CREATE FUNCTION fn_calcular_precio_final(p_dni VARCHAR(9), p_id_producto INT, p_cantidad INT)
RETURNS DECIMAL(10, 2)
READS SQL DATA
BEGIN 
	DECLARE v_precio DECIMAL(10, 2);
	DECLARE v_plan VARCHAR(20);
	DECLARE v_estado_pago VARCHAR(20);
	
	SELECT precio_unitario INTO v_precio
	FROM Productos
	WHERE id = p_id_producto;
	
	SET v_precio = v_precio * p_cantidad;
	
	SELECT tipo_plan, estado_pago INTO v_plan, v_estado_pago
	FROM Subscripciones
	WHERE dni_socio = p_dni;
	
	IF v_estado_pago = 'PAGADO' AND v_plan = 'ULTIMATE' THEN
		SET v_precio = v_precio * 0.85;
	END IF;
	
	RETURN v_precio;
END //

CREATE FUNCTION fn_plazas_disponibles_clase(p_id_clase INT)
RETURNS INT
READS SQL DATA
BEGIN
	DECLARE v_aforo_maximo INT;
	DECLARE v_num_asistentes INT;
	
	SELECT S.aforo_maximo INTO v_aforo_maximo
	FROM ClasesDirigidas C
	INNER JOIN Salas S ON C.id_sala = S.id
	WHERE C.id = p_id_clase;
	
	SELECT COUNT(*) INTO v_num_asistentes
	FROM ReservasGrupales
	WHERE id_clase = p_id_clase;
	
	RETURN IFNULL(v_aforo_maximo, 0) - v_num_asistentes;
END //

CREATE FUNCTION fn_reservas_semanales_socio(p_dni VARCHAR(9), p_fecha DATE)
RETURNS INT
READS SQL DATA
BEGIN
	DECLARE v_num_reservas INT;
	
	SELECT COUNT(*) INTO v_num_reservas
	FROM ClasesDirigidas C
	INNER JOIN ReservasGrupales R ON C.id = R.id_clase
	WHERE p_dni = R.dni_socio AND YEARWEEK(C.fecha, 1) = YEARWEEK(p_fecha, 1);
	
	RETURN v_num_reservas;
END //

CREATE FUNCTION fn_puede_dispensar_bebiba(p_dni VARCHAR(9))
RETURNS BOOLEAN
READS SQL DATA
BEGIN
	DECLARE v_puede_dispensar BOOLEAN DEFAULT FALSE;
	DECLARE v_ultima_disp DATETIME;
	DECLARE v_estado VARCHAR(20);
	DECLARE v_tipo_plan VARCHAR(20);
	DECLARE v_estado_pago VARCHAR(20);
	
	SELECT MAX(fecha_hora) INTO v_ultima_disp
	FROM DispensacionesBebida
	WHERE p_dni = dni_socio;
	
	SELECT tipo_plan, estado_pago INTO v_tipo_plan, v_estado_pago
	FROM Subscripciones
	WHERE p_dni = dni_socio;
	
	SELECT estado INTO v_estado
	FROM Socios
	WHERE p_dni = dni;
	
	IF v_estado = 'ACTIVO' AND v_tipo_plan = 'ULTIMATE' 
	AND v_estado_pago = 'PAGADO' 
	AND (v_ultima_disp IS NULL OR TIMESTAMPDIFF(MINUTE, v_ultima_disp, NOW()) >= 45) THEN
		SET v_puede_dispensar = TRUE;
	END IF;
	
	RETURN v_puede_dispensar;
END //
		
DELIMITER ;
