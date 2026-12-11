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
	
CREATE OR REPLACE PROCEDURE sp_registrar_socio_con_subscripcion(
	p_dni VARCHAR(9),
	p_nombre VARCHAR(50),
	p_apellidos VARCHAR(100),
	p_fecha_nacimiento DATE,
	p_email VARCHAR(100),
	p_telefono VARCHAR(15),
	p_tipo_plan VARCHAR(20)
)
BEGIN
	DECLARE EXIT HANDLER FOR SQLEXCEPTION
	BEGIN
		ROLLBACK;
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error al registrar el socio y su suscripción';
	END;
	
	START TRANSACTION;
		INSERT INTO Socios(dni, nombre, apellidos, fecha_nacimiento, email, telefono, estado, saldo_sesiones)
		VALUES (p_dni, p_nombre, p_apellidos, p_fecha_nacimiento, p_email, p_telefono, 'ACTIVO', 0);
		
		INSERT INTO Subscripciones (dni_socio, tipo_plan, fecha_alta, fecha_prox_renov, estado_pago)
		VALUES (p_dni, p_tipo_plan, CURDATE(), DATE_ADD(CURDATE(), INTERVAL 1 MONTH), 'PAGADO');
	
	COMMIT;
END //

CREATE OR REPLACE PROCEDURE sp_comprar_bono(
	p_dni_socio VARCHAR(9),
	p_tipo VARCHAR(50),
	p_n_sesiones_incluidas INT,
	p_precio DECIMAL(10, 2),
	p_fecha_adiquisicion DATE
	)
BEGIN	
	DECLARE EXIT HANDLER FOR SQLEXCEPTION
	BEGIN
		ROLLBACK;
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error al registrar la compra del bono';
	END;
	
	START TRANSACTION;
		INSERT INTO Bonos(dni_socio, tipo, n_sesiones_incluidas, precio, fecha_adquisicion)
		VALUES (p_dni_socio, p_tipo, p_n_sesiones_incluidas, p_precio, CURDATE());
	
		UPDATE Socios 
		SET saldo_sesiones = saldo_sesiones + p_n_sesiones_incluidas
		WHERE dni = p_id_socio;
	COMMIT;
END //

CREATE OR REPLACE PROCEDURE sp_validar_acceso_torno(
	p_dni_socio VARCHAR(9),
	p_codigo_qr VARCHAR(100))
	
BEGIN
	
	DECLARE v_estado VARCHAR(16);
	DECLARE v_estado_pago VARCHAR(16);
	DECLARE v_permitido BOOLEAN DEFAULT FALSE;
	DECLARE EXIT HANDLER FOR SQLEXCEPTION
	
	BEGIN
		ROLLBACK;
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error al registrar el acceso';
	END;
	
	START TRANSACTION;
		SELECT estado INTO v_estado
		FROM Socios
		WHERE dni_socio = p_dni_socio;
		
		SELECT estado_pago INTO v_estado_pago
		FROM Subscripciones
		WHERE 
		
		IF v_estado_pago = 'PAGADO' AND v_estado = 'ACTIVO' THEN
		SET v_permitido = TRUE;
		INSERT INTO Accesos (dni_socio, codigo_qr, fecha_hora, acceso_permitido)
		VALUES (p_dni_socio, p_codigo_qr, NOW(), v_permitido);
		END IF
		
	COMMIT;
END //

CREATE OR REPLACE PROCEDURE sp_cancelar_sesion_entreno(
	p_id_sesion INT)
	
BEGIN
	
	DECLARE v_estado_cita VARCHAR(16);
	DECLARE v_dni_socio VARCHAR(9);
	DECLARE EXIT HANDLER FOR SQLEXCEPTION
	
	BEGIN
		ROLLBACK;
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error al registrar el acceso';
	END;
	
	START TRANSACTION;
		SELECT dni_socio, estado_cita INTO v_dni_socio, v_estado_cita
		FROM SesionesEntreno
		WHERE p_id_sesion = id_sesion;
		
		IF v_estado_cita = 'PENDIENTE' THEN
			UPDATE SesionesEntreno
			SET estado_cita = 'CANCELADA'
			WHERE p_id_sesion = id_sesion;
			
			UPDATE Socios
			SET saldo_sesiones = saldo_sesiones + 1
			WHERE dni_socio = v_dni_socio;
		
		ELSE
			SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Solo se pueden cancelar citas pendientes';
		END IF;
		
	COMMIT;
END //

CREATE OR REPLACE PROCEDURE sp_renovar_subscripcion(
	p_dni_socio VARCHAR(9))
	
BEGIN
	DECLARE EXIT HANDLER FOR SQLEXCEPTION
	
	BEGIN
		ROLLBACK;
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error al renovar la subscripción';
	END;
	
	START TRANSACTION;
		UPDATE Subscripciones
		SET estado_pago = 'PAGADO'
		WHERE dni_socio = p_dni_socio;
		
		UPDATE Subscripciones
		SET fecha_prox_renov = DATE_ADD(CURDATE(), INTERVAL 1 MONTH)
		WHERE dni_socio = p_dni_socio;
		
		UPDATE Socios
		SET estado = 'ACTIVO'
		WHERE dni = p_dni_socio;
		
	COMMIT;
END //
	
DELIMITER ;
