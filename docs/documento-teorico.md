# Documento teórico y metodológico — Sistema de Gestión Actuarial de Seguros de Vida

**Autora:** Michelle Itandehui Fuentes Zavala, matrícula 1825847D
**Universidad:** Universidad Michoacana de San Nicolás de Hidalgo (UMSNH), Escuela de Estudios Superiores Interdisciplinarios, 5.º semestre, Sección 1
**Materia:** Administración y manejo de Bases de Datos
**Base de datos:** `SEGUROS_VIDA_DB` (MySQL 8.0)

## 1. Por qué: problemática y contexto

Una aseguradora de vida cobra una prima hoy por un beneficio que quizá pagará dentro de 20 o 30 años. Si cobra de menos, no tendrá dinero cuando muera el asegurado; si cobra de más, nadie comprará la póliza. Y mientras tanto, tiene que guardar una reserva por cada póliza, porque ese dinero ya no es suyo: es el dinero que debe a los asegurados en el futuro.

El problema es que la prima y la reserva no se pueden inventar ni poner "a ojo": dependen de la edad del asegurado, de cuánto vivirá en promedio y de la tasa de interés. Por eso este proyecto une la base de datos con el cálculo actuarial: la misma tabla de mortalidad que guarda la base es la que produce los factores con los que se calculan la prima y la reserva.

## 2. Para qué: objetivo e impacto

**Objetivo general:** Diseñar e implementar en MySQL una base de datos normalizada para una aseguradora de vida, que tarifique pólizas y valúe reservas matemáticas con fórmulas actuariales verificables.

**Objetivos específicos:**
1. Registrar asegurados, pólizas, tabla de mortalidad, primas y reservas, y siniestros sin duplicar información.
2. Calcular la prima neta anual de vida entera, temporal a 20 años y dotal mixto a 20 años con `A_x` y `ä_x`.
3. Valuar la reserva matemática prospectiva de cada póliza a una fecha de valuación común (2026-06-30).
4. Controlar siniestros: que ningún pago supere la suma asegurada y que una póliza siniestrada quede marcada.

**Impacto:** la aseguradora sabe cuánto cobrar, cuánto reservar (en los datos de prueba, $973,809.04 MXN en total) y cuánto ha pagado en siniestros ($1,300,000 MXN de $4,300,000 MXN reclamados). Un reclutador puede replicar cada número con los factores guardados en la tabla `PRIMAS_RESERVAS`.

## 3. Cómo: fundamento teórico

### 3.1 Tabla de mortalidad
Se construyó una tabla propia, coherente, con `l_30 = 100,000` y fuerza de mortalidad creciente tipo Gompertz:

`q_x = 0.0008 · exp(0.085 · (x − 30))` para `30 ≤ x < 100`, y `q_100 = 1`.

Con ella: `q_40 = 0.00187`, `q_50 = 0.00438`, `q_60 = 0.01025`, `q_70 = 0.02397`. La esperanza de vida curtate resultante es `e_30 = 48.35`, `e_50 = 29.85` y `e_60 = 21.54` años, valores razonables para una población adulta. La tabla completa (edades 30 a 100, con `l_x`, `q_x`, `p_x` y `e_x`) está en `data/tabla_mortalidad.csv` y en la tabla `TABLA_MORTALIDAD`.

### 3.2 Prima neta única y prima anual
Con tasa efectiva `i = 5%` (`v = 0.952381`, `d = 0.047619`), los factores se calculan por recursión hacia atrás desde la edad 100, donde `A_100 = v` y `ä_100 = 1`:

`A_x = v·q_x + v·p_x·A_{x+1}` , `ä_x = 1 + v·p_x·ä_{x+1}`

- **Vida entera:** prima anual unitaria `P = A_x / ä_x`. Ejemplo: a los 35 años, `A_35 = 0.1452`, `ä_35 = 17.9515`, `P = 0.008087` por peso; por $1,000,000 son **$8,086.55** al año.
- **Temporal a 20 años:** `A¹_{x:20} = Σ v^(k+1) · _k p_x · q_{x+k}`, `ä_{x:20} = Σ v^k · _k p_x`, y `P = A¹ / ä`. Ejemplo: a los 45 años, `A¹ = 0.0743`, `ä = 12.5937`, prima de **$2,949.49** al año por $500,000.
- **Dotal mixto a 20 años:** `A_{x:20} = A¹_{x:20} + _20E_x`, con `_20E_x = v^20 · _20 p_x`, y `P = A / ä`. Ejemplo: a los 50 años, `A = 0.4121`, `ä = 12.3461`, prima de **$50,066.81** al año por $1,500,000.

### 3.3 Reserva matemática prospectiva
La reserva a la duración `t` es lo que la aseguradora debe tener guardado por esa póliza:

`_tV_x = A_{x+t} − P · ä_{x+t}` (vida entera)

Para temporal y dotal se usan los factores restantes a `n − t` años. Por construcción, en `t = 0` la reserva es $0 (la póliza 7, emitida en 2026, tiene reserva $0.00), y crece con la duración: la póliza 1, a los 10 años, tiene **$85,393.61**; la póliza 8 (dotal), a los 10 años, **$378,017.86**. La tabla `PRIMAS_RESERVAS` guarda, por póliza, los factores de emisión y de valuación, así que cualquier reserva se puede replicar.

### 3.4 Normalización hasta 3FN
- **1FN:** cada columna guarda un solo dato y cada tabla tiene su propio ID.
- **2FN:** la póliza une asegurado y tipo de cobertura, y la prima y la reserva viven en sus propias tablas por póliza y fecha, no repetidas en el asegurado.
- **3FN:** los datos biométricos viven únicamente en `TABLA_MORTALIDAD`; si cambia la tabla, cambian todos los factores en un solo lugar.

## 4. Metodología paso a paso

1. **Análisis:** se definieron las entidades (asegurado, póliza, tabla de mortalidad, prima/reserva, siniestro) y las preguntas: ¿cuánto cobrar?, ¿cuánto reservar?, ¿cuánto se ha pagado?
2. **Tabla de mortalidad:** se fijó la ley `q_x` de la sección 3.1 y se generó `l_x` por recursión desde `l_30 = 100,000`.
3. **Factores actuariales:** se calcularon `A_x` y `ä_x` a `i = 5%` por recursión hacia atrás desde los 100 años, y los factores temporales y dotales por suma directa. Todo se calculó en Python antes de escribir un solo dato, y los resultados están en `verificacion/resultados.md`.
4. **Diseño:** diagrama entidad-relación y normalización hasta 3FN; 5 tablas con `PRIMARY KEY`, `FOREIGN KEY`, `UNIQUE` y `CHECK` (por ejemplo, `monto_pagado <= monto_reclamado`).
5. **Implementación:** `sql/01_esquema.sql` crea la base y las tablas.
6. **Datos:** `sql/02_datos.sql` (y `./data/*.csv`) carga 6 asegurados, 8 pólizas, la tabla de mortalidad (71 edades), 8 valuaciones al 2026-06-30 y 4 siniestros. Los siniestros son de noviembre de 2026, posteriores a la valuación, así que las reservas de junio siguen siendo válidas y las pólizas siniestradas quedan marcadas después.
7. **Análisis:** `sql/03_consultas.sql` tiene 15 consultas: edades, prima y reserva por tipo y por asegurado, reservas mayores a $100,000, siniestralidad, vencimientos, top 3 por suma, reservas por año de emisión, asegurados sin siniestros, prima por grupo de edad y resumen general.
8. **Optimización:** índices en las columnas más buscadas y 2 vistas (`VW_RESUMEN_ACTUARIAL` y `VW_SINIESTROS_PENDIENTES`).
9. **Transacciones:** 2 procedimientos con `START TRANSACTION`, `COMMIT` y `ROLLBACK`: registrar un siniestro (y marcar la póliza) y pagar un siniestro. Si el monto reclamado supera la suma asegurada, se hace `ROLLBACK`.
10. **Verificación:** primas, reservas y consultas se recalcularon en Python a partir de los CSV; ver `verificacion/resultados.md`.

## 5. Análisis de resultados y conclusiones

- Suma asegurada total: **$8,600,000 MXN** en 8 pólizas; prima anual total **$141,267.39 MXN**; reserva total **$973,809.04 MXN**.
- Las pólizas dotales acumulan reserva mucho más rápido que las temporales: a los 10 años, la dotal de $1,000,000 ya reserva $378,017.86 (37.8% de la suma), mientras que la temporal de $500,000 reserva $12,397.61 a los 9 años.
- Siniestros: $4,300,000 MXN reclamados, $1,300,000 MXN pagados; 2 siniestros siguen pendientes de pago ($3,000,000 reclamados entre los dos).
- **Conclusión 1:** la prima crece con la edad y con la cobertura: a igual suma, el dotal mixto cuesta mucho más al año que el temporal, porque también paga si el asegurado sobrevive.
- **Conclusión 2:** la reserva es cero al emitir la póliza y crece con la duración; guardarla en una tabla con sus factores hace auditable la valuación.
- **Conclusión 3:** separar la tabla de mortalidad de las pólizas permite cambiar de tabla sin reescribir todo el sistema.
- **Limitación honesta:** la tabla de mortalidad es una tabla de prueba construida con una ley tipo Gompertz, no la tabla oficial de una aseguradora; los gastos, la comisión y el recargo de seguridad no están incluidos (es prima *neta*, no prima de tarifa).
