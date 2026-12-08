-- ============================================================
-- 15 consultas de análisis — SEGUROS_VIDA_DB
-- Ejecución: mysql -u root -p SEGUROS_VIDA_DB < sql/03_consultas.sql
-- Los resultados esperados están en verificacion/resultados.md
-- ============================================================
USE SEGUROS_VIDA_DB;

-- Consulta 1: Asegurados activos ordenados por edad (edad al 2026-06-30)
SELECT asegurado_id, nombre_completo,
    TIMESTAMPDIFF(YEAR, fecha_nacimiento, '2026-06-30') AS edad_actual,
    sexo, fumador
FROM ASEGURADOS
WHERE estado = 'ACTIVO'
ORDER BY edad_actual DESC;

-- Consulta 2: Suma asegurada y prima anual por tipo de póliza
SELECT tipo_poliza AS Tipo, COUNT(*) AS Num_Polizas,
    SUM(suma_asegurada) AS Suma_Asegurada_Total,
    SUM(prima_anual) AS Prima_Anual_Total,
    ROUND(AVG(prima_anual), 2) AS Prima_Promedio
FROM POLIZAS_VIDA
GROUP BY tipo_poliza
ORDER BY Suma_Asegurada_Total DESC;

-- Consulta 3: Prima anual total y reserva total por asegurado
SELECT a.nombre_completo AS Asegurado,
    COUNT(p.poliza_id) AS Num_Polizas,
    SUM(p.prima_anual) AS Prima_Anual_Total,
    SUM(r.reserva_matematica) AS Reserva_Total
FROM ASEGURADOS a
JOIN POLIZAS_VIDA p ON a.asegurado_id = p.asegurado_id
JOIN PRIMAS_RESERVAS r ON p.poliza_id = r.poliza_id
GROUP BY a.asegurado_id, a.nombre_completo
ORDER BY Reserva_Total DESC;

-- Consulta 4: Reservas por póliza, con edad alcanzada y duración
SELECT p.poliza_id, a.nombre_completo AS Asegurado, p.tipo_poliza AS Tipo,
    p.suma_asegurada AS Suma_Asegurada, r.duracion_anios AS Duracion,
    r.edad_alcanzada AS Edad_Alcanzada, r.reserva_matematica AS Reserva
FROM PRIMAS_RESERVAS r
JOIN POLIZAS_VIDA p ON r.poliza_id = p.poliza_id
JOIN ASEGURADOS a ON p.asegurado_id = a.asegurado_id
ORDER BY Reserva DESC;

-- Consulta 5: Pólizas con reserva mayor a $100,000
SELECT p.poliza_id, a.nombre_completo AS Asegurado, p.tipo_poliza AS Tipo,
    r.reserva_matematica AS Reserva
FROM PRIMAS_RESERVAS r
JOIN POLIZAS_VIDA p ON r.poliza_id = p.poliza_id
JOIN ASEGURADOS a ON p.asegurado_id = a.asegurado_id
WHERE r.reserva_matematica > 100000
ORDER BY Reserva DESC;

-- Consulta 6: Siniestralidad: reclamado vs. pagado y proporción pagada
SELECT estatus AS Estatus, COUNT(*) AS Num_Siniestros,
    SUM(monto_reclamado) AS Monto_Reclamado, SUM(monto_pagado) AS Monto_Pagado
FROM SINIESTROS_VIDA
GROUP BY estatus
ORDER BY Monto_Reclamado DESC;

-- Consulta 7: Siniestros con detalle de póliza y asegurado
SELECT s.siniestro_id, a.nombre_completo AS Asegurado, p.tipo_poliza AS Tipo,
    p.suma_asegurada AS Suma_Asegurada, s.fecha_siniestro AS Fecha,
    s.monto_reclamado AS Reclamado, s.monto_pagado AS Pagado, s.estatus AS Estatus
FROM SINIESTROS_VIDA s
JOIN POLIZAS_VIDA p ON s.poliza_id = p.poliza_id
JOIN ASEGURADOS a ON p.asegurado_id = a.asegurado_id
ORDER BY s.fecha_siniestro ASC;

-- Consulta 8: Pólizas temporales y dotales que vencen en los próximos 5 años
SELECT p.poliza_id, a.nombre_completo AS Asegurado, p.tipo_poliza AS Tipo,
    p.fecha_emision AS Emision,
    DATE_ADD(p.fecha_emision, INTERVAL 20 YEAR) AS Fecha_Vencimiento
FROM POLIZAS_VIDA p
JOIN ASEGURADOS a ON p.asegurado_id = a.asegurado_id
WHERE p.tipo_poliza IN ('TEMPORAL_20', 'DOTAL_MIXTO_20')
  AND DATE_ADD(p.fecha_emision, INTERVAL 20 YEAR) BETWEEN '2026-06-30' AND '2031-06-30'
ORDER BY Fecha_Vencimiento ASC;

-- Consulta 9: Asegurados por fumador y por sexo
SELECT fumador AS Fumador, sexo AS Sexo, COUNT(*) AS Num_Asegurados
FROM ASEGURADOS
GROUP BY fumador, sexo;

-- Consulta 10: Top 3 de pólizas por suma asegurada
SELECT p.poliza_id, a.nombre_completo AS Asegurado, p.tipo_poliza AS Tipo,
    p.suma_asegurada AS Suma_Asegurada, p.prima_anual AS Prima_Anual
FROM POLIZAS_VIDA p
JOIN ASEGURADOS a ON p.asegurado_id = a.asegurado_id
ORDER BY p.suma_asegurada DESC
LIMIT 3;

-- Consulta 11: Reserva total por año de emisión
SELECT YEAR(p.fecha_emision) AS Anio_Emision, COUNT(*) AS Num_Polizas,
    SUM(r.reserva_matematica) AS Reserva_Total
FROM POLIZAS_VIDA p
JOIN PRIMAS_RESERVAS r ON p.poliza_id = r.poliza_id
GROUP BY YEAR(p.fecha_emision)
ORDER BY Anio_Emision ASC;

-- Consulta 12: Asegurados activos sin siniestros
SELECT a.asegurado_id, a.nombre_completo AS Asegurado
FROM ASEGURADOS a
WHERE a.asegurado_id NOT IN (
    SELECT DISTINCT p.asegurado_id
    FROM POLIZAS_VIDA p
    JOIN SINIESTROS_VIDA s ON p.poliza_id = s.poliza_id
);

-- Consulta 13: Prima promedio por grupo de edad de emisión
SELECT CASE
    WHEN edad_emision < 40 THEN 'Menor de 40'
    WHEN edad_emision < 50 THEN '40 a 49'
    ELSE '50 o más'
  END AS Grupo_Edad,
  COUNT(*) AS Num_Polizas, ROUND(AVG(prima_anual), 2) AS Prima_Promedio,
  ROUND(AVG(suma_asegurada), 2) AS Suma_Promedio
FROM POLIZAS_VIDA
GROUP BY Grupo_Edad
ORDER BY Grupo_Edad;

-- Consulta 14: Pólizas de vida entera con su prima y su reserva
SELECT p.poliza_id, a.nombre_completo AS Asegurado,
    p.suma_asegurada AS Suma_Asegurada, p.prima_anual AS Prima_Anual,
    r.reserva_matematica AS Reserva,
    ROUND((r.reserva_matematica / p.suma_asegurada) * 100, 2) AS Reserva_Pct_Suma
FROM POLIZAS_VIDA p
JOIN ASEGURADOS a ON p.asegurado_id = a.asegurado_id
JOIN PRIMAS_RESERVAS r ON p.poliza_id = r.poliza_id
WHERE p.tipo_poliza = 'VIDA_ENTERA'
ORDER BY Reserva DESC;

-- Consulta 15: Resumen general de todo el sistema
SELECT
    (SELECT COUNT(*) FROM ASEGURADOS WHERE estado = 'ACTIVO') AS Asegurados_Activos,
    (SELECT COUNT(*) FROM POLIZAS_VIDA WHERE estado = 'ACTIVA') AS Polizas_Activas,
    (SELECT ROUND(SUM(suma_asegurada), 2) FROM POLIZAS_VIDA) AS Suma_Asegurada_Total,
    (SELECT ROUND(SUM(prima_anual), 2) FROM POLIZAS_VIDA) AS Prima_Anual_Total,
    (SELECT ROUND(SUM(reserva_matematica), 2) FROM PRIMAS_RESERVAS) AS Reserva_Total,
    (SELECT ROUND(SUM(monto_pagado), 2) FROM SINIESTROS_VIDA) AS Siniestros_Pagados;
