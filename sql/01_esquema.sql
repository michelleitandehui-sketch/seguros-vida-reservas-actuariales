-- ============================================================
-- Sistema de Gestión Actuarial de Seguros de Vida
-- Base de datos: SEGUROS_VIDA_DB  |  MySQL 8.0
-- Autora: Michelle Itandehui Fuentes Zavala
-- UMSNH, 5.º semestre, Sección 1
-- Tasa de interés: i = 5% (v = 0.952381, d = 0.047619)
-- Tabla de mortalidad: qx = 0.0008 * exp(0.085*(x-30)), q100 = 1,
-- l30 = 100,000. Ver docs/documento-teorico.md, sección 3.
-- Ejecución: mysql -u root -p < sql/01_esquema.sql
-- ============================================================
CREATE DATABASE IF NOT EXISTS SEGUROS_VIDA_DB
    CHARACTER SET utf8mb4 COLLATE utf8mb4_spanish_ci;
USE SEGUROS_VIDA_DB;

-- Tabla 1: Asegurados
CREATE TABLE ASEGURADOS (
    asegurado_id INT AUTO_INCREMENT PRIMARY KEY,
    nombre_completo VARCHAR(120) NOT NULL,
    fecha_nacimiento DATE NOT NULL,
    sexo ENUM('F', 'M') NOT NULL,
    fumador ENUM('SI', 'NO') NOT NULL DEFAULT 'NO',
    estado ENUM('ACTIVO', 'FALLECIDO') DEFAULT 'ACTIVO'
);

-- Tabla 2: Pólizas de vida
CREATE TABLE POLIZAS_VIDA (
    poliza_id INT AUTO_INCREMENT PRIMARY KEY,
    asegurado_id INT NOT NULL,
    tipo_poliza ENUM('VIDA_ENTERA', 'TEMPORAL_20', 'DOTAL_MIXTO_20') NOT NULL,
    suma_asegurada DECIMAL(15,2) NOT NULL CHECK (suma_asegurada > 0),
    fecha_emision DATE NOT NULL,
    edad_emision INT NOT NULL CHECK (edad_emision BETWEEN 18 AND 70),
    prima_anual DECIMAL(12,2) NOT NULL CHECK (prima_anual > 0),
    estado ENUM('ACTIVA', 'SINIESTRADA', 'VENCIDA', 'CANCELADA') DEFAULT 'ACTIVA',
    FOREIGN KEY (asegurado_id) REFERENCES ASEGURADOS(asegurado_id) ON DELETE RESTRICT
);

-- Tabla 3: Tabla de mortalidad (edades 30 a 100)
CREATE TABLE TABLA_MORTALIDAD (
    edad INT PRIMARY KEY,
    l_x DECIMAL(12,2) NOT NULL CHECK (l_x >= 0),
    q_x DECIMAL(8,6) NOT NULL CHECK (q_x BETWEEN 0 AND 1),
    p_x DECIMAL(8,6) NOT NULL CHECK (p_x BETWEEN 0 AND 1),
    e_x_curtate DECIMAL(6,2) NOT NULL CHECK (e_x_curtate >= 0)
);

-- Tabla 4: Primas y reservas (valuación al 2026-06-30)
CREATE TABLE PRIMAS_RESERVAS (
    poliza_id INT NOT NULL,
    fecha_valuacion DATE NOT NULL,
    duracion_anios INT NOT NULL CHECK (duracion_anios >= 0),
    edad_alcanzada INT NOT NULL CHECK (edad_alcanzada BETWEEN 18 AND 100),
    prima_anual DECIMAL(12,2) NOT NULL CHECK (prima_anual > 0),
    factor_a_emision DECIMAL(8,4) NOT NULL CHECK (factor_a_emision BETWEEN 0 AND 1),
    factor_add_emision DECIMAL(8,4) NOT NULL,
    factor_a_valuacion DECIMAL(8,4) NOT NULL CHECK (factor_a_valuacion BETWEEN 0 AND 1),
    factor_add_valuacion DECIMAL(8,4) NOT NULL,
    reserva_matematica DECIMAL(15,2) NOT NULL CHECK (reserva_matematica >= 0),
    PRIMARY KEY (poliza_id, fecha_valuacion),
    FOREIGN KEY (poliza_id) REFERENCES POLIZAS_VIDA(poliza_id) ON DELETE CASCADE
);

-- Tabla 5: Siniestros de vida
CREATE TABLE SINIESTROS_VIDA (
    siniestro_id INT AUTO_INCREMENT PRIMARY KEY,
    poliza_id INT NOT NULL,
    fecha_siniestro DATE NOT NULL,
    tipo_siniestro ENUM('FALLECIMIENTO', 'INVALIDEZ') NOT NULL,
    monto_reclamado DECIMAL(15,2) NOT NULL CHECK (monto_reclamado > 0),
    monto_pagado DECIMAL(15,2) NOT NULL DEFAULT 0 CHECK (monto_pagado >= 0),
    estatus ENUM('PENDIENTE', 'EN_REVISION', 'PAGADO', 'RECHAZADO') DEFAULT 'PENDIENTE',
    FOREIGN KEY (poliza_id) REFERENCES POLIZAS_VIDA(poliza_id) ON DELETE RESTRICT,
    CHECK (monto_pagado <= monto_reclamado)
);
