-- =====================================================================
-- Script de triggers de FitUS
-- =====================================================================

-- TRIG-01: Verifica que el socio esté activo y limita a 2 reservas semanales activas a los socios con Plan Básico (R.N.01).
DELIMITER //
CREATE OR REPLACE TRIGGER trg_limite_reservas_semanales BEFORE INSERT ON Reservas
FOR EACH ROW
BEGIN
	DECLARE v_estadoCliente VARCHAR(20);
	DECLARE v_numeroReservas INT;
	DECLARE v_tipoPlan VARCHAR(20);
	
	SELECT s.estado INTO v_estadoCliente
	FROM Socios s
	WHERE id = NEW.id_socio;
	
	IF v_estadoCliente != 'ACTIVO' THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El cliente debe tener estado "ACTIVO".';
	END IF;
	
	SELECT sc.tipo_plan INTO v_tipoPlan
	FROM Subscripciones sc
	WHERE sc.id_socio = NEW.id_socio;
	
	SELECT COUNT(*) INTO v_numeroReservas
	FROM Reservas r
	WHERE r.id_socio = NEW.id_socio
	AND r.fecha_reserva > NEW.fecha_reserva - INTERVAL 7 DAY
   AND r.fecha_reserva <= NEW.fecha_reserva;
	
	IF v_numeroReservas >= 2 AND v_tipoPlan = 'BASICO' THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Maximo de sesiones semanales alcanzadas para el plan Basico.';
	END IF;
END//
DELIMITER ;

-- TRIG-02: Comprueba que el número de inscritos no supere el aforo máximo de la sala antes de insertar una reserva (R.N.02).
DELIMITER //
CREATE OR REPLACE TRIGGER trg_control_aforo_clase BEFORE INSERT ON Reservas
FOR EACH ROW
BEGIN
	DECLARE v_numeroInscripciones INT;
	DECLARE v_aforoMaximo INT;
	
	SELECT COUNT(*) INTO v_numeroInscripciones
	FROM Reservas r
	WHERE r.id_clase = NEW.id_clase;
	
	SELECT s.aforo_maximo INTO v_aforoMaximo
	FROM Salas s
	JOIN ClasesDirigidas c ON s.id = c.id_sala
	WHERE c.id = NEW.id_clase;
	
	IF v_numeroInscripciones + 1 > v_aforoMaximo THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aforo maximo de la clase alcanzado.';
	END IF;
END//
DELIMITER ;

-- TRIG-03: Valida que el socio tenga Plan Ultimate activo/pagado y hayan pasado al menos 45 minutos desde su última dispensación (R.N.03).
DELIMITER //
CREATE OR REPLACE TRIGGER trg_restriccion_bebidas BEFORE INSERT ON DispensacionesBebida
FOR EACH ROW
BEGIN
	DECLARE v_minutosDesdeUltimaDispensacion INT;
	DECLARE v_ultimaDispensacion DATETIME;
	DECLARE v_estadoCliente VARCHAR(20);
	DECLARE v_estadoPago VARCHAR(20);
	DECLARE v_tipoPlan VARCHAR(20);
	
	SELECT s.estado INTO v_estadoCliente
	FROM Socios s
	WHERE id = NEW.id_socio;
	
	SELECT sc.estado_pago, sc.tipo_plan INTO v_estadoPago, v_tipoPlan
	FROM Subscripciones sc
	WHERE sc.id_socio = NEW.id_socio;
	
	IF v_estadoCliente != 'ACTIVO' OR IFNULL(v_estadoPago, '') != 'PAGADO' OR IFNULL(v_tipoPlan, '') != 'ULTIMATE' THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El cliente debe ser ULTIMATE y tener estado "ACTIVO" y subscripcion "PAGADO".';
	END IF;
	
	SELECT d.fecha_hora INTO v_ultimaDispensacion
	FROM DispensacionesBebida d
	WHERE d.id_socio = NEW.id_socio
	ORDER BY d.fecha_hora DESC
	LIMIT 1;
	
	SET v_minutosDesdeUltimaDispensacion = TIMESTAMPDIFF(MINUTE, v_ultimaDispensacion, NEW.fecha_hora);
	
	IF v_minutosDesdeUltimaDispensacion < 45 THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Deben pasar al menos 45 minutos desde la ultima dispensacion.';
	END IF;
END//
DELIMITER ;

-- TRIG-04: Comprueba stock suficiente, aplica el 15% de descuento a socios Ultimate, calcula el importe total y descuenta el stock (R.N.04).
DELIMITER //
CREATE OR REPLACE TRIGGER trg_venta_tienda_stock_descuento BEFORE INSERT ON Ventas
FOR EACH ROW
BEGIN
	DECLARE v_stock INT;
	DECLARE v_tipoPlan VARCHAR(20);
	DECLARE v_precioUnitario DECIMAL(8,2);
	
	SELECT stock, precio_unitario INTO v_stock, v_precioUnitario
	FROM Productos
	WHERE id = NEW.id_producto;
	
	IF NEW.cantidad > v_stock THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No hay stock suficiente del producto.';
	END IF;
	
	SELECT tipo_plan INTO v_tipoPlan
	FROM Subscripciones
	WHERE id_socio = NEW.id_socio;
	
	IF v_tipoPlan = 'ULTIMATE' THEN
		SET NEW.porcentaje_descuento = 15;
	ELSE 
		SET NEW.porcentaje_descuento = 0;
	END IF;
	
	SET NEW.importe_total = NEW.cantidad * v_precioUnitario * (100 - NEW.porcentaje_descuento) / 100;
	
	UPDATE Productos
	SET stock = stock - NEW.cantidad
	WHERE id = NEW.id_producto;
END//
DELIMITER ;

-- TRIG-05: Valida saldo positivo de sesiones, evita solapamientos horarios del entrenador y descuenta 1 sesión del saldo del socio (R.N.05).
DELIMITER //
CREATE OR REPLACE TRIGGER trg_reserva_sesion_personal BEFORE INSERT ON SesionesEntreno
FOR EACH ROW
BEGIN
	DECLARE v_saldoSesiones INT;
	DECLARE v_solapamientos INT;
	
	SELECT saldo_sesiones INTO v_saldoSesiones
	FROM Socios
	WHERE id = NEW.id_socio;
	
	IF v_saldoSesiones = 0 OR v_saldoSesiones IS NULL THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No tiene saldo de sesiones suficiente.';
	END IF;
	
	SELECT COUNT(*) INTO v_solapamientos
	FROM SesionesEntreno
	WHERE fecha = NEW.fecha
	AND id_empleado = NEW.id_empleado
	AND estado_cita != 'CANCELADA'
	AND NEW.hora_inicio < hora_inicio + INTERVAL duracion MINUTE
   AND hora_inicio < NEW.hora_inicio + INTERVAL NEW.duracion MINUTE;
	
	IF v_solapamientos > 0 THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El entrenador ya tiene una sesion a esa hora.';
	END IF;
	
	UPDATE Socios
	SET saldo_sesiones = saldo_sesiones - 1
	WHERE id = NEW.id_socio;
END//
DELIMITER ;

-- =====================================================================
-- Pruebas Triggers
-- =====================================================================
-- TRIG-01 (socio BASICO con 2 reservas en la semana):
-- INSERT INTO Reservas (id_socio, id_clase, fecha_reserva, confirmacion_asistencia)
--   VALUES (2, 10, '2026-12-14 12:00:00', FALSE);
-- TRIG-01 (socio suspendido):
-- INSERT INTO Reservas (id_socio, id_clase, fecha_reserva, confirmacion_asistencia)
--   VALUES (8, 7, '2026-12-14 12:00:00', FALSE);
-- TRIG-02 (clase 9 ya completa):
-- INSERT INTO Reservas (id_socio, id_clase, fecha_reserva, confirmacion_asistencia)
--   VALUES (9, 9, '2026-12-14 16:00:00', FALSE);
-- TRIG-03 (plan con pago PENDIENTE):
-- INSERT INTO DispensacionesBebida (id_socio, tipo, volumen, fecha_hora)
--   VALUES (5, 'AGUA', 500.00, '2026-12-14 10:00:00');
-- TRIG-03 (menos de 45 minutos desde la ultima dispensacion):
-- INSERT INTO DispensacionesBebida (id_socio, tipo, volumen, fecha_hora)
--   VALUES (1, 'AGUA', 500.00, '2026-12-05 17:20:00');
-- TRIG-04 (stock insuficiente):
-- INSERT INTO Ventas (id_socio, id_producto, fecha_hora, cantidad, porcentaje_descuento, importe_total)
--   VALUES (1, 9, '2026-12-14 12:00:00', 100, 0, 0.00);
-- TRIG-05 (saldo de sesiones = 0):
-- INSERT INTO SesionesEntreno (id_socio, id_empleado, fecha, hora_inicio, duracion, estado_cita)
--   VALUES (5, 5, '2026-12-23', '10:00:00', 60, 'PENDIENTE');
-- TRIG-05 (solapamiento con la sesion del entrenador 5 el 18/12 a las 10:00):
-- INSERT INTO SesionesEntreno (id_socio, id_empleado, fecha, hora_inicio, duracion, estado_cita)
--   VALUES (3, 5, '2026-12-18', '10:30:00', 45, 'PENDIENTE');
