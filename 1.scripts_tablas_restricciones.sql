-- =====================================================================
-- Script de creacion de tablas de FitUS
-- =====================================================================

DROP TABLE IF EXISTS Accesos;
DROP TABLE IF EXISTS DispensacionesBebida;
DROP TABLE IF EXISTS Ventas;
DROP TABLE IF EXISTS Productos;
DROP TABLE IF EXISTS SesionesEntreno;
DROP TABLE IF EXISTS Bonos;
DROP TABLE IF EXISTS Reservas;
DROP TABLE IF EXISTS ClasesDirigidas;
DROP TABLE IF EXISTS EntrenadoresPersonales;
DROP TABLE IF EXISTS Monitores;
DROP TABLE IF EXISTS Empleados;
DROP TABLE IF EXISTS Salas;
DROP TABLE IF EXISTS Subscripciones;
DROP TABLE IF EXISTS Socios;

CREATE TABLE Socios (
    id INT NOT NULL AUTO_INCREMENT,
    dni VARCHAR(9) NOT NULL,
    nombre VARCHAR(50) NOT NULL,
    apellidos VARCHAR(100) NOT NULL,
    fecha_nacimiento DATE NOT NULL,
    email VARCHAR(100) NOT NULL,
    telefono VARCHAR(15),
    estado ENUM('ACTIVO', 'SUSPENDIDO', 'INACTIVO') NOT NULL,
    saldo_sesiones INT DEFAULT 0 NOT NULL,
    CONSTRAINT pk_socios PRIMARY KEY (id), -- CONST-01
    CONSTRAINT uq_socios_dni UNIQUE (dni), -- CONST-27
    CONSTRAINT uq_socios_email UNIQUE (email), -- CONST-02
    CONSTRAINT chk_saldo_sesiones CHECK (saldo_sesiones >= 0) -- CONST-19
);

CREATE TABLE Subscripciones (
    id INT NOT NULL AUTO_INCREMENT,
    id_socio INT NOT NULL,
    tipo_plan ENUM('BASICO', 'ULTIMATE') NOT NULL,
    fecha_alta DATE NOT NULL,
    fecha_prox_renov DATE NOT NULL,
    estado_pago ENUM('PENDIENTE', 'PAGADO', 'VENCIDO') NOT NULL,
    CONSTRAINT pk_subscripciones PRIMARY KEY (id), -- CONST-01
    CONSTRAINT uq_sub_socio UNIQUE (id_socio), -- CONST-03
    CONSTRAINT fk_sub_socio FOREIGN KEY (id_socio)
        REFERENCES Socios (id) -- CONST-05
);

CREATE TABLE Salas (
    id INT NOT NULL AUTO_INCREMENT,
    nombre VARCHAR(50) NOT NULL,
    aforo_maximo INT NOT NULL,
    CONSTRAINT pk_salas PRIMARY KEY (id), -- CONST-01
    CONSTRAINT chk_aforo_sala CHECK (aforo_maximo > 0) -- CONST-20
);

CREATE TABLE Empleados (
    id INT NOT NULL AUTO_INCREMENT,
    dni VARCHAR(9) NOT NULL,
    nombre VARCHAR(50) NOT NULL,
    apellidos VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL,
    telefono VARCHAR(15) NOT NULL,
    especialidad ENUM('ZUMBA', 'AEROBIC', 'CROSSFIT') NOT NULL,
    CONSTRAINT pk_empleados PRIMARY KEY (id), -- CONST-01
    CONSTRAINT uq_empleados_dni UNIQUE (dni), -- CONST-28
    CONSTRAINT uq_empleados_email UNIQUE (email) -- CONST-04
);

CREATE TABLE Monitores (
    id_empleado INT NOT NULL,
    CONSTRAINT pk_monitores PRIMARY KEY (id_empleado), -- CONST-01
    CONSTRAINT fk_mon_emp FOREIGN KEY (id_empleado)
        REFERENCES Empleados (id) -- CONST-06
);

CREATE TABLE EntrenadoresPersonales (
    id_empleado INT NOT NULL,
    CONSTRAINT pk_entrenadores PRIMARY KEY (id_empleado), -- CONST-01
    CONSTRAINT fk_ent_emp FOREIGN KEY (id_empleado)
        REFERENCES Empleados (id) -- CONST-07
);

CREATE TABLE ClasesDirigidas (
    id INT NOT NULL AUTO_INCREMENT,
    id_sala INT NOT NULL,
    id_monitor INT NOT NULL,
    actividad ENUM('ZUMBA', 'AEROBIC', 'CROSSFIT') NOT NULL,
    fecha DATE NOT NULL,
    hora_inicio TIME NOT NULL,
    duracion_mins INT NOT NULL,
    CONSTRAINT pk_clases PRIMARY KEY (id), -- CONST-01
    CONSTRAINT fk_clase_sala FOREIGN KEY (id_sala)
        REFERENCES Salas (id), -- CONST-08
    CONSTRAINT fk_clase_mon FOREIGN KEY (id_monitor)
        REFERENCES Monitores (id_empleado), -- CONST-09
    CONSTRAINT chk_duracion_clase CHECK (duracion_mins > 0) -- CONST-21
);

CREATE TABLE Reservas (
    id INT NOT NULL AUTO_INCREMENT,
    id_socio INT NOT NULL,
    id_clase INT NOT NULL,
    fecha_reserva DATETIME NOT NULL,
    confirmacion_asistencia BOOLEAN DEFAULT FALSE NOT NULL,
    CONSTRAINT pk_reservas PRIMARY KEY (id), -- CONST-01
    CONSTRAINT fk_res_socio FOREIGN KEY (id_socio)
        REFERENCES Socios (id), -- CONST-10
    CONSTRAINT fk_res_clase FOREIGN KEY (id_clase)
        REFERENCES ClasesDirigidas (id) -- CONST-11
);

CREATE TABLE Bonos (
    id INT NOT NULL AUTO_INCREMENT,
    id_socio INT NOT NULL,
    n_sesiones_incluidas INT NOT NULL,
    precio DECIMAL(8,2) NOT NULL,
    fecha_adquisicion DATE NOT NULL,
    CONSTRAINT pk_bonos PRIMARY KEY (id), -- CONST-01
    CONSTRAINT fk_bono_socio FOREIGN KEY (id_socio)
        REFERENCES Socios (id), -- CONST-12
    CONSTRAINT chk_bono_sesiones CHECK (n_sesiones_incluidas > 0), -- CONST-22
    CONSTRAINT chk_bono_precio CHECK (precio >= 0) -- CONST-22
);

CREATE TABLE SesionesEntreno (
    id INT NOT NULL AUTO_INCREMENT,
    id_socio INT NOT NULL,
    id_empleado INT NOT NULL,
    fecha DATE NOT NULL,
    hora_inicio TIME NOT NULL,
    duracion INT NOT NULL, -- en minutos
    estado_cita ENUM('PENDIENTE', 'REALIZADA', 'CANCELADA', 'NO_PRESENTADO') NOT NULL,
    CONSTRAINT pk_sesiones PRIMARY KEY (id), -- CONST-01
    CONSTRAINT fk_ses_socio FOREIGN KEY (id_socio)
        REFERENCES Socios (id), -- CONST-13
    CONSTRAINT fk_ses_ent FOREIGN KEY (id_empleado)
        REFERENCES EntrenadoresPersonales (id_empleado), -- CONST-14
    CONSTRAINT chk_duracion_sesion CHECK (duracion > 0) -- CONST-23
);

CREATE TABLE Productos (
    id INT NOT NULL AUTO_INCREMENT,
    nombre VARCHAR(100) NOT NULL,
    categoria VARCHAR(50) NOT NULL,
    precio_unitario DECIMAL(8,2) NOT NULL,
    stock INT DEFAULT 0 NOT NULL,
    CONSTRAINT pk_productos PRIMARY KEY (id), -- CONST-01
    CONSTRAINT chk_prod_stock CHECK (stock >= 0), -- CONST-24
    CONSTRAINT chk_prod_precio CHECK (precio_unitario > 0) -- CONST-24
);

CREATE TABLE Ventas (
    id INT NOT NULL AUTO_INCREMENT,
    id_socio INT NOT NULL,
    id_producto INT NOT NULL,
    fecha_hora DATETIME NOT NULL,
    cantidad INT NOT NULL,
    porcentaje_descuento INT DEFAULT 0 NOT NULL,
    importe_total DECIMAL(10,2) NOT NULL,
    CONSTRAINT pk_ventas PRIMARY KEY (id), -- CONST-01
    CONSTRAINT fk_venta_socio FOREIGN KEY (id_socio)
        REFERENCES Socios (id), -- CONST-15
    CONSTRAINT fk_venta_prod FOREIGN KEY (id_producto)
        REFERENCES Productos (id), -- CONST-16
    CONSTRAINT chk_venta_cant CHECK (cantidad > 0), -- CONST-25
    CONSTRAINT chk_venta_dto
        CHECK (porcentaje_descuento BETWEEN 0 AND 100) -- CONST-25
);

CREATE TABLE DispensacionesBebida (
    id INT NOT NULL AUTO_INCREMENT,
    id_socio INT NOT NULL,
    tipo ENUM('AGUA', 'COCO', 'FRUTOS DEL BOSQUE', 'ENERGIZANTE') NOT NULL,
    volumen DECIMAL(6,2) NOT NULL,
    fecha_hora DATETIME NOT NULL,
    CONSTRAINT pk_dispensaciones PRIMARY KEY (id), -- CONST-01
    CONSTRAINT fk_disp_socio FOREIGN KEY (id_socio)
        REFERENCES Socios (id), -- CONST-17
    CONSTRAINT chk_disp_vol CHECK (volumen > 0) -- CONST-26
);

CREATE TABLE Accesos (
    id INT NOT NULL AUTO_INCREMENT,
    id_socio INT NOT NULL,
    codigo_qr VARCHAR(255) NOT NULL,
    fecha_hora DATETIME NOT NULL,
    acceso_permitido BOOLEAN NOT NULL,
    CONSTRAINT pk_accesos PRIMARY KEY (id), -- CONST-01
    CONSTRAINT fk_acc_socio FOREIGN KEY (id_socio)
        REFERENCES Socios (id) -- CONST-18
);
