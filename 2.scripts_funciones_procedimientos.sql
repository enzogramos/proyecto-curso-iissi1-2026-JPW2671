-- ==========================================================
-- SCRIPT DE FUNCIONES Y PROCEDIMIENTOS ALMACENADOS (FitUS)
-- ==========================================================

DELIMITER //

-- FUNC-01: Devuelve el saldo actual de sesiones de entrenamiento de un socio
CREATE OR REPLACE FUNCTION fn_saldo_sesiones_socio(p_dni VARCHAR(9))
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_saldo INT;

    SELECT saldo_sesiones INTO v_saldo
    FROM Socios
    WHERE dni = p_dni;

    RETURN v_saldo;
END //

-- FUNC-02: Calcula el precio final de una compra aplicando 15% dto. a Ultimate pagados
CREATE OR REPLACE FUNCTION fn_calcular_precio_final(p_dni VARCHAR(9), p_id_producto INT, p_cantidad INT)
RETURNS DECIMAL(10, 2)
READS SQL DATA
BEGIN
    DECLARE v_id_socio INT;
    DECLARE v_precio DECIMAL(10, 2);
    DECLARE v_plan VARCHAR(20);
    DECLARE v_estado_pago VARCHAR(20);

    SELECT id INTO v_id_socio
    FROM Socios
    WHERE dni = p_dni;

    SELECT precio_unitario INTO v_precio
    FROM Productos
    WHERE id = p_id_producto;

    SET v_precio = v_precio * p_cantidad;

    SELECT tipo_plan, estado_pago INTO v_plan, v_estado_pago
    FROM Subscripciones
    WHERE id_socio = v_id_socio;

    IF v_estado_pago = 'PAGADO' AND v_plan = 'ULTIMATE' THEN
        SET v_precio = v_precio * 0.85;
    END IF;

    RETURN v_precio;
END //

-- FUNC-03: Devuelve las plazas libres de una clase dirigida
CREATE OR REPLACE FUNCTION fn_plazas_disponibles_clase(p_id_clase INT)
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
    FROM Reservas
    WHERE id_clase = p_id_clase;

    RETURN IFNULL(v_aforo_maximo, 0) - v_num_asistentes;
END //

-- FUNC-04: Cuenta las reservas grupales de un socio en la semana natural de p_fecha
CREATE OR REPLACE FUNCTION fn_reservas_semanales_socio(p_dni VARCHAR(9), p_fecha DATE)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_id_socio INT;
    DECLARE v_num_reservas INT;

    SELECT id INTO v_id_socio
    FROM Socios
    WHERE dni = p_dni;

    SELECT COUNT(*) INTO v_num_reservas
    FROM ClasesDirigidas C
    INNER JOIN Reservas R ON C.id = R.id_clase
    WHERE R.id_socio = v_id_socio
      AND YEARWEEK(C.fecha, 1) = YEARWEEK(p_fecha, 1);

    RETURN v_num_reservas;
END //

-- FUNC-05: Comprueba si un socio Ultimate pagado/activo puede dispensar bebida (cooldown 45 min)
CREATE OR REPLACE FUNCTION fn_puede_dispensar_bebida(p_dni VARCHAR(9))
RETURNS BOOLEAN
READS SQL DATA
BEGIN
    DECLARE v_id_socio INT;
    DECLARE v_puede_dispensar BOOLEAN DEFAULT FALSE;
    DECLARE v_ultima_disp DATETIME;
    DECLARE v_estado VARCHAR(20);
    DECLARE v_tipo_plan VARCHAR(20);
    DECLARE v_estado_pago VARCHAR(20);

    SELECT id, estado INTO v_id_socio, v_estado
    FROM Socios
    WHERE dni = p_dni;

    SELECT MAX(fecha_hora) INTO v_ultima_disp
    FROM DispensacionesBebida
    WHERE id_socio = v_id_socio;

    SELECT tipo_plan, estado_pago INTO v_tipo_plan, v_estado_pago
    FROM Subscripciones
    WHERE id_socio = v_id_socio;

    IF v_estado = 'ACTIVO'
       AND v_tipo_plan = 'ULTIMATE'
       AND v_estado_pago = 'PAGADO'
       AND (v_ultima_disp IS NULL OR TIMESTAMPDIFF(MINUTE, v_ultima_disp, NOW()) >= 45) THEN
        SET v_puede_dispensar = TRUE;
    END IF;

    RETURN v_puede_dispensar;
END //

-- PROC-01: Registra un nuevo socio y crea su suscripción inicial en una transacción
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
    DECLARE v_nuevo_id_socio INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error al registrar el socio y su suscripción';
    END;

    START TRANSACTION;
        INSERT INTO Socios (dni, nombre, apellidos, fecha_nacimiento, email, telefono, estado, saldo_sesiones)
        VALUES (p_dni, p_nombre, p_apellidos, p_fecha_nacimiento, p_email, p_telefono, 'ACTIVO', 0);

        SET v_nuevo_id_socio = LAST_INSERT_ID();

        INSERT INTO Subscripciones (id_socio, tipo_plan, fecha_alta, fecha_prox_renov, estado_pago)
        VALUES (v_nuevo_id_socio, p_tipo_plan, CURDATE(), DATE_ADD(CURDATE(), INTERVAL 1 MONTH), 'PAGADO');
    COMMIT;
END //

-- PROC-02: Registra la compra de un bono y suma las sesiones adquiridas al saldo del socio
CREATE OR REPLACE PROCEDURE sp_comprar_bono(
    p_dni_socio VARCHAR(9),
    p_n_sesiones_incluidas INT,
    p_precio DECIMAL(8, 2)
)
BEGIN
    DECLARE v_id_socio INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error al registrar la compra del bono';
    END;

    START TRANSACTION;
        SELECT id INTO v_id_socio
        FROM Socios
        WHERE dni = p_dni_socio;

        IF v_id_socio IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No existe ningún socio con ese DNI';
        END IF;

        INSERT INTO Bonos (id_socio, n_sesiones_incluidas, precio, fecha_adquisicion)
        VALUES (v_id_socio, p_n_sesiones_incluidas, p_precio, CURDATE());

        UPDATE Socios
        SET saldo_sesiones = saldo_sesiones + p_n_sesiones_incluidas
        WHERE id = v_id_socio;
    COMMIT;
END //

-- PROC-03: Valida el acceso por torno QR y deja registro tanto si entra como si se deniega
CREATE OR REPLACE PROCEDURE sp_validar_acceso_torno(
    p_dni_socio VARCHAR(9),
    p_codigo_qr VARCHAR(255)
)
BEGIN
    DECLARE v_id_socio INT;
    DECLARE v_estado VARCHAR(20);
    DECLARE v_estado_pago VARCHAR(20);
    DECLARE v_permitido BOOLEAN DEFAULT FALSE;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error al registrar el acceso en el torno';
    END;

    START TRANSACTION;
        SELECT id, estado INTO v_id_socio, v_estado
        FROM Socios
        WHERE dni = p_dni_socio;

        IF v_id_socio IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Socio no encontrado';
        END IF;

        SELECT estado_pago INTO v_estado_pago
        FROM Subscripciones
        WHERE id_socio = v_id_socio;

        IF v_estado = 'ACTIVO' AND v_estado_pago = 'PAGADO' THEN
            SET v_permitido = TRUE;
        END IF;

        INSERT INTO Accesos (id_socio, codigo_qr, fecha_hora, acceso_permitido)
        VALUES (v_id_socio, p_codigo_qr, NOW(), v_permitido);
    COMMIT;
END //

-- PROC-04: Cancela una sesión pendiente y reembolsa 1 sesión al saldo del socio
CREATE OR REPLACE PROCEDURE sp_cancelar_sesion_entreno(
    p_id_sesion INT
)
BEGIN
    DECLARE v_id_socio INT;
    DECLARE v_estado_cita VARCHAR(20);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error al cancelar la sesión de entrenamiento';
    END;

    START TRANSACTION;
        SELECT id_socio, estado_cita INTO v_id_socio, v_estado_cita
        FROM SesionesEntreno
        WHERE id = p_id_sesion;

        IF v_estado_cita = 'PENDIENTE' THEN
            UPDATE SesionesEntreno
            SET estado_cita = 'CANCELADA'
            WHERE id = p_id_sesion;

            UPDATE Socios
            SET saldo_sesiones = saldo_sesiones + 1
            WHERE id = v_id_socio;
        ELSE
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Solo se pueden cancelar citas pendientes';
        END IF;
    COMMIT;
END //

-- PROC-05: Renueva la suscripción mensual de un socio y lo reactiva
CREATE OR REPLACE PROCEDURE sp_renovar_subscripcion(
    p_dni_socio VARCHAR(9)
)
BEGIN
    DECLARE v_id_socio INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error al renovar la subscripción';
    END;

    START TRANSACTION;
        SELECT id INTO v_id_socio
        FROM Socios
        WHERE dni = p_dni_socio;

        IF v_id_socio IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No existe ningún socio con ese DNI';
        END IF;

        UPDATE Subscripciones
        SET estado_pago = 'PAGADO',
            fecha_prox_renov = DATE_ADD(CURDATE(), INTERVAL 1 MONTH)
        WHERE id_socio = v_id_socio;

        UPDATE Socios
        SET estado = 'ACTIVO'
        WHERE id = v_id_socio;
    COMMIT;
END //

DELIMITER ;

-- =====================================================================
-- FUNC-01: fn_saldo_sesiones_socio
-- =====================================================================
-- SELECT fn_saldo_sesiones_socio('28451736T') AS saldo_socio_1;          -- Esperado: 11
-- =====================================================================
-- FUNC-02: fn_calcular_precio_final (producto 4: proteina whey, 34.90 EUR)
-- =====================================================================
-- SELECT fn_calcular_precio_final('28451736T', 4, 2) AS precio_ultimate_pagado;   -- Esperado: 59.33
-- =====================================================================
-- FUNC-03: fn_plazas_disponibles_clase
-- =====================================================================
-- SELECT fn_plazas_disponibles_clase(7) AS plazas_clase_7;     -- Esperado: 15
-- =====================================================================
-- FUNC-04: fn_reservas_semanales_socio
-- =====================================================================
-- SELECT fn_reservas_semanales_socio('28451736T', '2026-12-16') AS reservas_socio_1_semana_16dic;  -- Esperado: 3
-- =====================================================================
-- FUNC-05: fn_puede_dispensar_bebida (usa NOW(); el reloj del servidor
--          debe ser posterior al 14/12/2026, ultimo dato del poblado)
-- =====================================================================
-- Socio 11: ULTIMATE + PAGADO + ACTIVO, ultima bebida el 08/12 -> puede
-- SELECT fn_puede_dispensar_bebida('38745219V') AS puede_socio_11;          -- Esperado: 1
-- =====================================================================
-- PROC-01: sp_registrar_socio_con_subscripcion
-- =====================================================================
-- CALL sp_registrar_socio_con_subscripcion(
--     '12345678Z', 'Raúl', 'Pérez Mora', '1996-08-19',
--     'raul.perez@example.com', '600111013', 'ULTIMATE'
-- );
-- 
-- SELECT s.id, s.dni, s.nombre, s.estado, s.saldo_sesiones, sc.tipo_plan, sc.fecha_alta, sc.fecha_prox_renov, sc.estado_pago
-- FROM Socios s
-- JOIN Subscripciones sc ON sc.id_socio = s.id
-- WHERE s.dni = '12345678Z';
-- =====================================================================
-- PROC-02: sp_comprar_bono (socio 3: 2 sesiones de saldo)
-- =====================================================================
-- SELECT fn_saldo_sesiones_socio('77412563Z') AS saldo_antes;     -- Esperado: 2
-- CALL sp_comprar_bono('77412563Z', 5, 65.00);
-- SELECT fn_saldo_sesiones_socio('77412563Z') AS saldo_despues;   -- Esperado: 7
-- SELECT * FROM Bonos WHERE id_socio = 3 ORDER BY id DESC LIMIT 1;
-- =====================================================================
-- PROC-03: sp_validar_acceso_torno
-- =====================================================================
-- CALL sp_validar_acceso_torno('28451736T', 'QR-0001-PRUEBA01'); -- Permitido
-- CALL sp_validar_acceso_torno('25369874T', 'QR-0008-PRUEBA02'); -- Denegado
-- SELECT * FROM Accesos ORDER BY fecha_hora DESC LIMIT 2;
-- =====================================================================
-- PROC-04: sp_cancelar_sesion_entreno
-- Sesion pendiente del socio 1 (entrenador 5, 18/12/2026 a las 10:00)
-- =====================================================================
-- SET @id_sesion = (SELECT id FROM SesionesEntreno
--                   WHERE id_socio = 1 AND fecha = '2026-12-18' AND hora_inicio = '10:00:00');
-- SELECT fn_saldo_sesiones_socio('28451736T') AS saldo_antes;     -- Esperado: 11
-- CALL sp_cancelar_sesion_entreno(@id_sesion);
-- SELECT fn_saldo_sesiones_socio('28451736T') AS saldo_despues;   -- Esperado: 12
-- 
-- SELECT id, id_socio, fecha, hora_inicio, estado_cita FROM SesionesEntreno WHERE id = @id_sesion;
-- =====================================================================
-- PROC-05: sp_renovar_subscripcion (socio 8: SUSPENDIDO + VENCIDO)
-- =====================================================================
-- SELECT s.estado, sc.estado_pago, sc.fecha_prox_renov
-- FROM Socios s JOIN Subscripciones sc ON sc.id_socio = s.id
-- WHERE s.dni = '25369874T';
-- CALL sp_renovar_subscripcion('25369874T');
-- SELECT s.estado, sc.estado_pago, sc.fecha_prox_renov
-- FROM Socios s JOIN Subscripciones sc ON sc.id_socio = s.id
-- WHERE s.dni = '25369874T';                                      
-- 
-- CALL sp_validar_acceso_torno('25369874T', 'QR-0008-PRUEBA03');
-- SELECT * FROM Accesos ORDER BY id DESC LIMIT 1;
