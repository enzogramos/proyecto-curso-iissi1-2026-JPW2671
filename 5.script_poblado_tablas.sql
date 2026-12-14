-- =====================================================================
-- Script de poblacion de tablas de FitUS
-- =====================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

TRUNCATE TABLE Accesos;
TRUNCATE TABLE DispensacionesBebida;
TRUNCATE TABLE Ventas;
TRUNCATE TABLE Productos;
TRUNCATE TABLE SesionesEntreno;
TRUNCATE TABLE Bonos;
TRUNCATE TABLE Reservas;
TRUNCATE TABLE ClasesDirigidas;
TRUNCATE TABLE EntrenadoresPersonales;
TRUNCATE TABLE Monitores;
TRUNCATE TABLE Empleados;
TRUNCATE TABLE Salas;
TRUNCATE TABLE Subscripciones;
TRUNCATE TABLE Socios;

SET FOREIGN_KEY_CHECKS = 1;

START TRANSACTION;

-- ------ --
-- Socios --
-- ------ --
INSERT INTO Socios (id, dni, nombre, apellidos, fecha_nacimiento, email, telefono, estado, saldo_sesiones) VALUES
(1,  '28451736T', 'Lucía',        'Fernández Ruiz',    '1992-03-14', 'lucia.fernandez@example.com',  '600111001', 'ACTIVO',     15),
(2,  '30125874Z', 'Antonio',      'García López',      '1985-07-22', 'antonio.garcia@example.com',   '600111002', 'ACTIVO',      5),
(3,  '77412563Z', 'María',        'Sánchez Torres',    '1998-11-05', 'maria.sanchez@example.com',    '600111003', 'ACTIVO',      5),
(4,  '45238791E', 'Pablo',        'Martín Díaz',       '1990-01-30', 'pablo.martin@example.com',     '600111004', 'ACTIVO',      5),
(5,  '53671249J', 'Carmen',       'Ruiz Alonso',       '2001-09-17', 'carmen.ruiz@example.com',      NULL,        'ACTIVO',      0),
(6,  '31987654J', 'Sergio',       'Delgado Prieto',    '1988-05-09', 'sergio.delgado@example.com',   '600111006', 'ACTIVO',      0),
(7,  '74125896R', 'Ana Belén',    'Molina Cruz',       '1995-12-02', 'anabelen.molina@example.com',  '600111007', 'ACTIVO',     10),
(8,  '25369874T', 'Rubén',        'Cabrera Vidal',     '1979-08-25', 'ruben.cabrera@example.com',    '600111008', 'SUSPENDIDO',  0),
(9,  '49852136G', 'Isabel',       'Ramos Ortiz',       '1993-04-18', 'isabel.ramos@example.com',     '600111009', 'ACTIVO',     10),
(10, '60214785A', 'Miguel Ángel', 'Serrano Gómez',     '1983-10-11', 'miguelangel.serrano@example.com', NULL,     'INACTIVO',    0),
(11, '38745219V', 'Natalia',      'Vázquez Reyes',     '1999-06-27', 'natalia.vazquez@example.com',  '600111011', 'ACTIVO',      5),
(12, '52963147N', 'Francisco José','Ortega Bravo',     '1987-02-03', 'franciscojose.ortega@example.com', '600111012', 'ACTIVO',   0);

-- -------------- --
-- Subscripciones --
-- -------------- --
INSERT INTO Subscripciones (id, id_socio, tipo_plan, fecha_alta, fecha_prox_renov, estado_pago) VALUES
(1,  1,  'ULTIMATE', '2025-09-05', '2027-01-05', 'PAGADO'),
(2,  2,  'BASICO',   '2026-03-10', '2027-01-10', 'PAGADO'),
(3,  3,  'ULTIMATE', '2025-11-15', '2027-01-15', 'PAGADO'),
(4,  4,  'BASICO',   '2026-01-20', '2027-01-20', 'PAGADO'),
(5,  5,  'ULTIMATE', '2026-05-12', '2027-01-12', 'PENDIENTE'),
(6,  6,  'BASICO',   '2026-06-03', '2027-01-03', 'PENDIENTE'),
(7,  7,  'ULTIMATE', '2025-06-20', '2027-01-20', 'PAGADO'),
(8,  8,  'BASICO',   '2025-10-08', '2026-11-08', 'VENCIDO'),
(9,  9,  'BASICO',   '2026-02-14', '2027-01-14', 'PAGADO'),
(10, 11, 'ULTIMATE', '2026-08-01', '2027-01-01', 'PAGADO'),
(11, 12, 'BASICO',   '2026-09-25', '2027-01-25', 'PAGADO');

-- ----- --
-- Salas --
-- ----- --
INSERT INTO Salas (id, nombre, aforo_maximo) VALUES
(1, 'Sala Zumba',     20),
(2, 'Sala Aerobic',   25),
(3, 'Box Crossfit',    6),
(4, 'Sala Multiusos', 30);

-- --------- --
-- Empleados --
-- --------- --
INSERT INTO Empleados (id, dni, nombre, apellidos, email, telefono, especialidad) VALUES
(1, '11223344B', 'Carlos',  'Moreno Gil',     'carlos.moreno@fitus.es',   '655000001', 'ZUMBA'),
(2, '22334455Y', 'Marta',   'Jiménez Soto',   'marta.jimenez@fitus.es',   '655000002', 'AEROBIC'),
(3, '33445566R', 'David',   'Romero Vega',    'david.romero@fitus.es',    '655000003', 'CROSSFIT'),
(4, '44556677L', 'Laura',   'Ortega Pardo',   'laura.ortega@fitus.es',    '655000004', 'ZUMBA'),
(5, '55667788Z', 'Javier',  'Navarro León',   'javier.navarro@fitus.es',  '655000005', 'CROSSFIT'),
(6, '66778899D', 'Elena',   'Castillo Marín', 'elena.castillo@fitus.es',  '655000006', 'AEROBIC'),
(7, '77889900D', 'Pablo',   'Herrera Díaz',   'pablo.herrera@fitus.es',   '655000007', 'CROSSFIT');

INSERT INTO Monitores (id_empleado) VALUES (1), (2), (3), (4);

INSERT INTO EntrenadoresPersonales (id_empleado) VALUES (5), (6), (7);

-- ---------------- --
-- Clases dirigidas --
-- ---------------- --
INSERT INTO ClasesDirigidas (id, id_sala, id_monitor, actividad, fecha, hora_inicio, duracion_mins) VALUES
(1,  1, 1, 'ZUMBA',    '2026-11-23', '19:00:00', 60),
(2,  2, 2, 'AEROBIC',  '2026-11-25', '18:00:00', 45),
(3,  3, 3, 'CROSSFIT', '2026-11-26', '20:00:00', 60),
(4,  1, 4, 'ZUMBA',    '2026-12-01', '19:30:00', 60),
(5,  2, 2, 'AEROBIC',  '2026-12-09', '18:00:00', 45),
(6,  3, 3, 'CROSSFIT', '2026-12-10', '20:00:00', 60),
(7,  1, 1, 'ZUMBA',    '2026-12-16', '19:00:00', 60),
(8,  2, 2, 'AEROBIC',  '2026-12-17', '18:00:00', 45),
(9,  3, 3, 'CROSSFIT', '2026-12-18', '20:00:00', 60),
(10, 4, 4, 'ZUMBA',    '2026-12-19', '11:00:00', 60),
(11, 4, 2, 'AEROBIC',  '2026-12-22', '10:00:00', 45);

-- -------- --
-- Reservas --
-- -------- --
INSERT INTO Reservas (id_socio, id_clase, fecha_reserva, confirmacion_asistencia) VALUES
-- Clase 1
(1,  1,  '2026-11-18 09:10:00', TRUE),
(3,  1,  '2026-11-19 20:30:00', TRUE),
(2,  1,  '2026-11-20 10:15:00', TRUE),
(9,  1,  '2026-11-21 08:30:00', FALSE),
-- Clase 2
(3,  2,  '2026-11-22 12:00:00', TRUE),
(4,  2,  '2026-11-23 20:00:00', TRUE),
(7,  2,  '2026-11-24 07:45:00', TRUE),
(11, 2,  '2026-11-24 18:30:00', FALSE),
-- Clase 3
(1,  3,  '2026-11-24 19:00:00', TRUE),
(5,  3,  '2026-11-25 08:20:00', TRUE),
(7,  3,  '2026-11-25 21:10:00', TRUE),
(11, 3,  '2026-11-25 22:00:00', TRUE),
-- Clase 4
(6,  4,  '2026-11-28 17:00:00', TRUE),
(3,  4,  '2026-11-29 10:00:00', TRUE),
(2,  4,  '2026-11-30 09:00:00', TRUE),
(12, 4,  '2026-11-30 13:15:00', FALSE),
-- Clase 5
(9,  5,  '2026-11-30 21:00:00', TRUE),
(1,  5,  '2026-12-05 15:00:00', TRUE),
(4,  5,  '2026-12-07 12:00:00', TRUE),
(11, 5,  '2026-12-08 19:00:00', TRUE),
-- Clase 6
(4,  6,  '2026-12-08 09:30:00', TRUE),
(5,  6,  '2026-12-09 08:00:00', TRUE),
(7,  6,  '2026-12-09 17:45:00', TRUE),
-- Clase 7 (futura)
(1,  7,  '2026-12-10 11:00:00', FALSE),
(3,  7,  '2026-12-11 09:00:00', FALSE),
(2,  7,  '2026-12-12 18:20:00', FALSE),
(7,  7,  '2026-12-13 10:30:00', FALSE),
(11, 7,  '2026-12-13 20:00:00', FALSE),
-- Clase 8 (futura)
(1,  8,  '2026-12-12 09:00:00', FALSE),
(5,  8,  '2026-12-13 18:00:00', FALSE),
(2,  8,  '2026-12-14 08:15:00', FALSE),
-- Clase 9 (futura, aforo completo: 6/6)
(12, 9,  '2026-12-10 08:00:00', FALSE),
(1,  9,  '2026-12-11 12:00:00', FALSE),
(3,  9,  '2026-12-12 08:00:00', FALSE),
(5,  9,  '2026-12-12 09:30:00', FALSE),
(7,  9,  '2026-12-13 12:00:00', FALSE),
(11, 9,  '2026-12-13 13:00:00', FALSE),
-- Clase 10 (futura)
(6,  10, '2026-12-12 10:00:00', FALSE),
(9,  10, '2026-12-13 09:00:00', FALSE),
(11, 10, '2026-12-14 07:30:00', FALSE),
-- Clase 11 (futura)
(12, 11, '2026-12-12 20:45:00', FALSE),
(3,  11, '2026-12-13 22:00:00', FALSE);

-- ----- --
-- Bonos --
-- ----- --
INSERT INTO Bonos (id, id_socio, n_sesiones_incluidas, precio, fecha_adquisicion) VALUES
(1, 1,  10, 120.00, '2026-09-05'),
(2, 3,   5,  65.00, '2026-10-01'),
(3, 4,   5,  65.00, '2026-10-10'),
(4, 7,  10, 120.00, '2026-09-20'),
(5, 11,  5,  65.00, '2026-11-02'),
(6, 2,   5,  65.00, '2026-11-05'),
(7, 9,  10, 120.00, '2026-10-15'),
(8, 1,   5,  65.00, '2026-11-20');

-- ---------------------------------- --
-- Sesiones de entrenamiento personal --
-- ---------------------------------- --
INSERT INTO SesionesEntreno (id_socio, id_empleado, fecha, hora_inicio, duracion, estado_cita) VALUES
(1,  5, '2026-10-05', '10:00:00', 60, 'REALIZADA'),
(1,  5, '2026-10-12', '10:00:00', 60, 'REALIZADA'),
(3,  5, '2026-10-12', '11:00:00', 60, 'REALIZADA'),      -- empieza justo al acabar la anterior (sin solape)
(7,  7, '2026-10-20', '19:00:00', 60, 'REALIZADA'),
(9,  6, '2026-10-22', '16:00:00', 45, 'REALIZADA'),
(1,  6, '2026-11-03', '18:00:00', 45, 'NO_PRESENTADO'),
(4,  6, '2026-11-04', '09:00:00', 45, 'REALIZADA'),
(3,  7, '2026-11-10', '17:30:00', 60, 'CANCELADA'),
(11, 5, '2026-11-10', '12:00:00', 60, 'REALIZADA'),
(3,  7, '2026-11-17', '17:30:00', 60, 'REALIZADA'),
(7,  7, '2026-11-17', '18:30:00', 60, 'REALIZADA'),      -- empieza justo al acabar la anterior (sin solape)
(2,  7, '2026-12-17', '20:00:00', 60, 'PENDIENTE'),
(1,  5, '2026-12-18', '10:00:00', 60, 'PENDIENTE'),
(7,  5, '2026-12-19', '12:00:00', 60, 'PENDIENTE'),
(4,  6, '2026-12-21', '09:30:00', 45, 'PENDIENTE'),
(9,  6, '2026-12-22', '16:00:00', 45, 'PENDIENTE');

-- --------- --
-- Productos --
-- --------- --
INSERT INTO Productos (id, nombre, categoria, precio_unitario, stock) VALUES
(1, 'Botella de agua 50 cl',        'Bebidas',     1.20, 100),
(2, 'Bebida isotónica 50 cl',       'Bebidas',     2.00,  60),
(3, 'Barrita proteica chocolate',   'Nutrición',   2.50,  80),
(4, 'Proteína whey 1 kg vainilla',  'Suplementos', 34.90, 20),
(5, 'Toalla microfibra gym',        'Accesorios',  9.99,  30),
(6, 'Guantes de entrenamiento',     'Accesorios', 14.50,  15),
(7, 'Camiseta técnica FitUS',       'Ropa',       18.00,  25),
(8, 'Shaker 700 ml',                'Accesorios',  6.50,  40),
(9, 'Creatina monohidrato 300 g',   'Suplementos', 24.90, 12);

-- ------ --
-- Ventas --
-- ------ --
INSERT INTO Ventas (id_socio, id_producto, fecha_hora, cantidad, porcentaje_descuento, importe_total) VALUES
(1,  4, '2026-11-18 11:10:00', 1, 0, 0.00),
(3,  3, '2026-11-19 21:45:00', 3, 0, 0.00),
(2,  1, '2026-11-23 18:30:00', 2, 0, 0.00),
(9,  5, '2026-11-23 20:10:00', 1, 0, 0.00),
(7,  7, '2026-11-24 09:00:00', 2, 0, 0.00),
(11, 6, '2026-11-24 20:30:00', 1, 0, 0.00),
(4,  2, '2026-11-25 19:00:00', 1, 0, 0.00),
(5,  9, '2026-11-26 21:30:00', 1, 0, 0.00),
(2,  2, '2026-12-01 20:20:00', 2, 0, 0.00),
(6,  8, '2026-12-01 20:45:00', 1, 0, 0.00),
(12, 1, '2026-12-01 20:50:00', 3, 0, 0.00),
(3,  4, '2026-12-01 21:15:00', 1, 0, 0.00),
(1,  3, '2026-12-05 16:30:00', 4, 0, 0.00),
(11, 8, '2026-12-08 21:30:00', 2, 0, 0.00),
(7,  9, '2026-12-09 19:50:00', 2, 0, 0.00),
(5,  1, '2026-12-12 09:45:00', 2, 0, 0.00);

-- ------------------------ --
-- Dispensaciones de bebida --
-- ------------------------ --
INSERT INTO DispensacionesBebida (id_socio, tipo, volumen, fecha_hora) VALUES
(1,  'AGUA',              500.00, '2026-11-18 09:45:00'),
(1,  'COCO',              330.00, '2026-11-18 10:40:00'),
(1,  'ENERGIZANTE',       250.00, '2026-11-24 19:10:00'),
(1,  'FRUTOS DEL BOSQUE', 330.00, '2026-12-05 15:50:00'),
(1,  'AGUA',              500.00, '2026-12-05 17:00:00'),
(3,  'AGUA',              500.00, '2026-11-19 21:30:00'),
(3,  'FRUTOS DEL BOSQUE', 330.00, '2026-11-22 12:50:00'),
(3,  'AGUA',              500.00, '2026-11-22 13:40:00'),
(3,  'ENERGIZANTE',       250.00, '2026-12-01 20:45:00'),
(7,  'AGUA',              500.00, '2026-11-24 08:40:00'),
(7,  'COCO',              330.00, '2026-11-25 22:10:00'),
(7,  'ENERGIZANTE',       250.00, '2026-12-09 18:30:00'),
(7,  'AGUA',              500.00, '2026-12-09 19:25:00'),
(11, 'FRUTOS DEL BOSQUE', 330.00, '2026-11-24 19:35:00'),
(11, 'AGUA',              500.00, '2026-12-08 20:00:00'),
(11, 'COCO',              330.00, '2026-12-08 20:50:00');

-- ------- --
-- Accesos --
-- ------- --
INSERT INTO Accesos (id_socio, codigo_qr, fecha_hora, acceso_permitido) VALUES
(1,  'QR-0001-8F3A9C21', '2026-11-18 09:30:00', TRUE),
(3,  'QR-0003-1B7D4E90', '2026-11-19 21:15:00', TRUE),
(3,  'QR-0003-6C2F81AA', '2026-11-22 12:30:00', TRUE),
(2,  'QR-0002-D41E5B07', '2026-11-23 18:40:00', TRUE),
(9,  'QR-0009-93A0C6F2', '2026-11-23 18:45:00', TRUE),
(7,  'QR-0007-2E8B7D13', '2026-11-24 08:30:00', TRUE),
(1,  'QR-0001-A5C93E48', '2026-11-24 18:55:00', TRUE),
(11, 'QR-0011-70F2B1D6', '2026-11-24 19:20:00', TRUE),
(4,  'QR-0004-4D6A8E35', '2026-11-25 17:40:00', TRUE),
(7,  'QR-0007-B93C0A5E', '2026-11-25 22:00:00', TRUE),
(5,  'QR-0005-E1470F9B', '2026-11-26 19:45:00', TRUE),
(3,  'QR-0003-58D2C7B4', '2026-12-01 19:15:00', TRUE),
(6,  'QR-0006-0A9E63D8', '2026-12-01 19:05:00', TRUE),
(12, 'QR-0012-C37B15E0', '2026-12-01 19:20:00', TRUE),
(8,  'QR-0008-7E04A2C9', '2026-12-02 18:10:00', FALSE),
(10, 'QR-0010-F68D3B71', '2026-12-03 10:15:00', FALSE),
(1,  'QR-0001-3A1C9D57', '2026-12-05 15:40:00', TRUE),
(11, 'QR-0011-9B5E2F04', '2026-12-08 19:45:00', TRUE),
(7,  'QR-0007-14C8E6A3', '2026-12-09 17:30:00', TRUE),
(10, 'QR-0010-D20F7A68', '2026-12-10 11:05:00', FALSE),
(5,  'QR-0005-85B3D19C', '2026-12-12 09:20:00', TRUE);

COMMIT;
