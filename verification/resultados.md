# Verificación — Sistema de Gestión Actuarial de Seguros de Vida

Cómo se verificó: la tabla de mortalidad, los factores `A_x` y `ä_x`, las primas anuales y las reservas se calcularon en Python (tasa `i = 5%`, `q_x = 0.0008 · exp(0.085·(x−30))`, `q_100 = 1`, `l_30 = 100,000`) antes de escribir los datos. Las 15 consultas se recalcularon a partir de los archivos `./data/*.csv`.

## Tabla de mortalidad (muestra)

| Edad | l_x | q_x | e_x curtate |
|---|---|---|---|
| 30 | 100,000.00 | 0.000800 | 48.35 |
| 40 | 98,798.49 | 0.001872 | 38.88 |
| 50 | 96,041.13 | 0.004379 | 29.85 |
| 60 | 89,874.81 | 0.010246 | 21.54 |
| 70 | 76,893.68 | 0.023971 | 14.32 |

Los valores exactos por edad (30 a 100) están en `data/tabla_mortalidad.csv`.

## Factores y primas por póliza

| Póliza | Tipo | Edad em. | Suma | A (emisión) | ä (emisión) | Prima anual |
|---|---|---|---|---|---|---|
| 1 | VIDA_ENTERA | 35 | $1,000,000 | 0.1452 | 17.9515 | $8,086.55 |
| 2 | VIDA_ENTERA | 40 | $2,000,000 | 0.1786 | 17.2496 | $20,706.48 |
| 3 | TEMPORAL_20 | 45 | $500,000 | 0.0743 | 12.5937 | $2,949.49 |
| 4 | DOTAL_MIXTO_20 | 50 | $1,500,000 | 0.4121 | 12.3461 | $50,066.81 |
| 5 | VIDA_ENTERA | 55 | $800,000 | 0.3172 | 14.3393 | $17,695.57 |
| 6 | TEMPORAL_20 | 30 | $1,200,000 | 0.0216 | 12.9447 | $2,004.14 |
| 7 | VIDA_ENTERA | 45 | $600,000 | 0.2182 | 16.4186 | $7,972.55 |
| 8 | DOTAL_MIXTO_20 | 45 | $1,000,000 | 0.4003 | 12.5937 | $31,785.80 |

## Reservas al 2026-06-30

| Póliza | Duración | Edad alcanzada | Reserva |
|---|---|---|---|
| 1 | 10 años | 45 | $85,393.61 |
| 2 | 5 años | 45 | $96,355.60 |
| 3 | 9 años | 54 | $12,397.61 |
| 4 | 5 años | 55 | $251,820.15 |
| 5 | 10 años | 65 | $145,440.36 |
| 6 | 4 años | 34 | $4,383.85 |
| 7 | 0 años | 45 | $0.00 |
| 8 | 10 años | 55 | $378,017.86 |

Reserva total: **$973,809.04 MXN**. La póliza 7 tiene reserva $0.00 porque su duración es 0 años (se emitió en 2026), como exige la fórmula prospectiva.

## Resultados de las 15 consultas (resumen)

1. **Asegurados activos por edad:** el mayor es Carmen Alicia Ruiz Navarro (65 años al 2026-06-30) y el menor Diego Alejandro Morales Paz (35 años).
2. **Por tipo de póliza:** VIDA_ENTERA 4 pólizas, suma $4,400,000, prima $54,461.15; DOTAL_MIXTO_20 2 pólizas, suma $2,500,000, prima $81,852.61; TEMPORAL_20 2 pólizas, suma $1,700,000, prima $4,953.63.
3. **Prima y reserva por asegurado:** la reserva mayor es la de Roberto Carlos Vega Hernández (pólizas 4 y 8): $629,838.01.
4. **Reservas por póliza:** la mayor es la póliza 8 ($378,017.86), seguida de la póliza 4 ($251,820.15).
5. **Reservas mayores a $100,000:** pólizas 8, 4 y 5 (3 pólizas).
6. **Siniestralidad por estatus:** PAGADO 2 siniestros ($1,300,000), EN_REVISION 1 ($2,000,000), PENDIENTE 1 ($1,000,000).
7. **Siniestros con detalle:** 4 siniestros en noviembre de 2026, todos por fallecimiento.
8. **Vencimientos en 5 años:** la póliza 3 (temporal, vence 2036-09-01) y la póliza 8 (dotal, vence 2036-06-01) no vencen antes del 2031-06-30; ninguna póliza temporal/dotal vence en los próximos 5 años, el vencimiento más cercano es en 2036.
9. **Asegurados por fumador y sexo:** 1 fumador (M), 5 no fumadores (3 F y 2 M).
10. **Top 3 por suma asegurada:** póliza 2 ($2,000,000), póliza 4 ($1,500,000), póliza 6 ($1,200,000).
11. **Reserva por año de emisión:** 2016: 4 pólizas, $621,249.44; 2021: 3 pólizas, $352,559.60; 2026: 1 póliza, $0.00.
12. **Asegurados sin siniestros:** María Fernanda López García y Diego Alejandro Morales Paz. Los demás asegurados tienen al menos una póliza con siniestro.
13. **Prima promedio por grupo de edad:** menor de 40 años: 2 pólizas, prima promedio $5,045.35; 40 a 49 años: 4 pólizas, $15,853.58; 50 o más: 2 pólizas, $33,881.19.
14. **Vida entera:** 4 pólizas, reserva total $327,189.57; la mayor es la póliza 5 ($145,440.36, 18.18% de su suma).
15. **Resumen general:** 6 asegurados activos, 4 pólizas activas, suma asegurada $8,600,000, prima anual $141,267.39, reserva total $973,809.04, siniestros pagados $1,300,000.

## Nota sobre la consulta 12
La consulta usa `NOT IN` sobre los asegurados de las pólizas siniestradas. María Fernanda López García tiene 2 pólizas (1 y 7) y ninguna tiene siniestro, así que aparece en el resultado; Diego Alejandro Morales Paz también.
