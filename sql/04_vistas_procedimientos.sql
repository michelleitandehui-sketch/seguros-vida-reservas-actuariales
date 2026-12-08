-- ============================================================
-- Índices, vistas y procedimientos — SEGUROS_VIDA_DB
-- Ejecución: mysql -u root -p SEGUROS_VIDA_DB < sql/04_vistas_procedimientos.sql
-- ============================================================
USE SEGUROS_VIDA_DB;

-- Índices para acelerar búsquedas frecuentes
CREATE INDEX idx_polizas_asegurado ON POLIZAS_VIDA(asegurado_id, tipo_poliza);
CREATE INDEX idx_reservas_fecha ON PRIMAS_RESERVAS(fecha_valuacion, reserva_matematica);
CREATE INDEX idx_siniestros_estatus ON SINIESTROS_VIDA(estatus, fecha_siniestro);

-- Vista 1: Resumen actuarial por póliza (prima, reserva y proporción)
CREATE OR REPLACE VIEW VW_RESUMEN_ACTUARIAL AS
SELECT p.poliza_id, a.nombre_completo AS asegurado, p.tipo_poliza,
    p.suma_asegurada, p.prima_anual, r.duracion_anios, r.edad_alcanzada,
    r.reserva_matematica,
    ROUND((r.reserva_matematica / p.suma_asegurada) * 100, 2) AS reserva_pct_suma
FROM POLIZAS_VIDA p
JOIN ASEGURADOS a ON p.asegurado_id = a.asegurado_id
JOIN PRIMAS_RESERVAS r ON p.poliza_id = r.poliza_id;

-- Vista 2: Siniestros pendientes de pago
CREATE OR REPLACE VIEW VW_SINIESTROS_PENDIENTES AS
SELECT s.siniestro_id, a.nombre_completo AS asegurado, p.tipo_poliza,
    s.fecha_siniestro, s.monto_reclamado, s.monto_pagado, s.estatus
FROM SINIESTROS_VIDA s
JOIN POLIZAS_VIDA p ON s.poliza_id = p.poliza_id
JOIN ASEGURADOS a ON p.asegurado_id = a.asegurado_id
WHERE s.estatus IN ('PENDIENTE', 'EN_REVISION');

-- Consultas rápidas usando las vistas:
-- SELECT * FROM VW_RESUMEN_ACTUARIAL ORDER BY reserva_matematica DESC;
-- SELECT * FROM VW_SINIESTROS_PENDIENTES ORDER BY monto_reclamado DESC;

DELIMITER //

-- Procedimiento 1: Registrar un siniestro y marcar la póliza como SINIESTRADA
-- Si el monto reclamado es mayor que la suma asegurada, hace ROLLBACK.
CREATE PROCEDURE SP_RegistrarSiniestro(
    IN p_poliza_id INT, IN p_fecha DATE, IN p_tipo VARCHAR(20),
    IN p_monto DECIMAL(15,2)
)
BEGIN
    DECLARE v_suma DECIMAL(15,2);
    DECLARE v_error_msg VARCHAR(255);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        GET DIAGNOSTICS CONDITION 1 v_error_msg = MESSAGE_TEXT;
        SELECT CONCAT('ERROR (ROLLBACK ejecutado): ', v_error_msg) AS Resultado;
    END;
    START TRANSACTION;
    SELECT suma_asegurada INTO v_suma FROM POLIZAS_VIDA WHERE poliza_id = p_poliza_id;
    IF v_suma IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La póliza indicada no existe';
    END IF;
    IF p_monto <= 0 OR p_monto > v_suma THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Monto reclamado fuera de rango permitido';
    END IF;
    INSERT INTO SINIESTROS_VIDA (poliza_id, fecha_siniestro, tipo_siniestro, monto_reclamado, monto_pagado, estatus)
    VALUES (p_poliza_id, p_fecha, p_tipo, p_monto, 0, 'PENDIENTE');
    UPDATE POLIZAS_VIDA SET estado = 'SINIESTRADA' WHERE poliza_id = p_poliza_id;
    COMMIT;
    SELECT CONCAT('ÉXITO (COMMIT): Siniestro registrado para la póliza #', p_poliza_id) AS Resultado;
END //

-- Procedimiento 2: Pagar un siniestro (marca PAGADO y registra el monto pagado)
CREATE PROCEDURE SP_PagarSiniestro(
    IN p_siniestro_id INT, IN p_monto_pagado DECIMAL(15,2)
)
BEGIN
    DECLARE v_reclamado DECIMAL(15,2);
    DECLARE v_error_msg VARCHAR(255);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        GET DIAGNOSTICS CONDITION 1 v_error_msg = MESSAGE_TEXT;
        SELECT CONCAT('ERROR (ROLLBACK): ', v_error_msg) AS Resultado;
    END;
    START TRANSACTION;
    SELECT monto_reclamado INTO v_reclamado FROM SINIESTROS_VIDA WHERE siniestro_id = p_siniestro_id;
    IF v_reclamado IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El siniestro especificado no existe';
    END IF;
    IF p_monto_pagado < 0 OR p_monto_pagado > v_reclamado THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Monto pagado fuera de rango permitido';
    END IF;
    UPDATE SINIESTROS_VIDA
    SET monto_pagado = p_monto_pagado, estatus = 'PAGADO'
    WHERE siniestro_id = p_siniestro_id;
    COMMIT;
    SELECT CONCAT('ÉXITO (COMMIT): Siniestro #', p_siniestro_id, ' pagado.') AS Resultado;
END //

DELIMITER ;

-- Ejemplos de uso:
-- CALL SP_RegistrarSiniestro(6, '2026-12-01', 'FALLECIMIENTO', 1200000.00);
-- CALL SP_RegistrarSiniestro(6, '2026-12-01', 'FALLECIMIENTO', 2000000.00); -- Falla (mayor que la suma) y hace ROLLBACK
-- CALL SP_PagarSiniestro(4, 1000000.00);
