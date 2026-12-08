
# Sistema de Gestión Actuarial de Seguros de Vida

Base de datos en **MySQL 8.0** (`SEGUROS_VIDA_DB`) para una aseguradora de vida: asegurados, pólizas, tabla de mortalidad, primas y reservas matemáticas, y siniestros. Las primas y las reservas se calculan con las fórmulas del cálculo actuarial, no se inventan: prima neta anual `P = A_x / ä_x` y reserva prospectiva `_tV_x = A_{x+t} − P · ä_{x+t}`, con tasa de interés `i = 5%`.

> Autora: **Michelle Itandehui Fuentes Zavala** — UMSNH, 5.º semestre, Sección 1, Administración y manejo de Bases de Datos.
> Este es el proyecto 2 de mi portafolio. Los otros dos son [gestion-riesgos-financieros](https://github.com/michelleitandehui-sketch/gestion-riesgos-financieros) y [pensiones-anualidades](https://github.com/michelleitandehui-sketch/pensiones-anualidades).

## Qué resuelve

- **Tarificación:** cuánto debe pagar al año cada asegurado según su edad, el tipo de póliza y la suma asegurada.
- **Reservas:** cuánto debe tener guardada la aseguradora por cada póliza para poder pagarla en el futuro.
- **Mortalidad:** una tabla de mortalidad propia y coherente (edades 30 a 100), de donde salen todos los factores `A_x` y `ä_x`.
- **Siniestros:** qué se reclamó, qué se pagó y qué sigue pendiente, sin que un siniestro se pague por más de la suma asegurada.

## Estructura del repositorio

```text
seguros-vida-reservas-actuariales/
├── README.md
├── docs/
│   └── documento-teorico.md       # por qué, para qué y cómo (fórmulas y metodología)
├── sql/
│   ├── 01_esquema.sql             # creación de la base y las 5 tablas
│   ├── 02_datos.sql               # datos de prueba (6 asegurados, 8 pólizas, tabla 30-100, 8 valuaciones, 4 siniestros)
│   ├── 03_consultas.sql           # 15 consultas de análisis
│   └── 04_vistas_procedimientos.sql  # índices, 2 vistas y 2 procedimientos con transacciones
├── data/
│   ├── asegurados.csv
│   ├── polizas_vida.csv
│   ├── tabla_mortalidad.csv
│   ├── primas_reservas.csv
│   └── siniestros_vida.csv
└── verificacion/
    └── resultados.md              # resultados esperados, ya verificados en Python
```

## Requisitos

- MySQL 8.0 (o MariaDB 10.6+) y un cliente MySQL.
- No se necesita ninguna librería extra. Todas las rutas son relativas (`./sql/...`, `./data/...`).

## Cómo ejecutarlo, paso a paso

```bash
cd seguros-vida-reservas-actuariales
mysql -u root -p < sql/01_esquema.sql
mysql -u root -p SEGUROS_VIDA_DB < sql/02_datos.sql
mysql -u root -p SEGUROS_VIDA_DB < sql/04_vistas_procedimientos.sql
mysql -u root -p SEGUROS_VIDA_DB < sql/03_consultas.sql
```

## Para probar los procedimientos:

```sql
USE SEGUROS_VIDA_DB;
CALL SP_RegistrarSiniestro(6, '2026-12-01', 'FALLECIMIENTO', 1200000.00);
CALL SP_RegistrarSiniestro(6, '2026-12-01', 'FALLECIMIENTO', 2000000.00); -- falla y hace ROLLBACK
CALL SP_PagarSiniestro(4, 1000000.00);
```

## Resultados principales (verificados)

| Dato | Valor |
|---|---|
| Suma asegurada total (8 pólizas) | $8,600,000 MXN |
| Prima anual total | $141,267.39 MXN |
| Reserva matemática total (al 2026-06-30) | $973,809.04 MXN |
| Siniestros reclamados | $4,300,000 MXN |
| Siniestros pagados | $1,300,000 MXN |

Ejemplos de prima y reserva, con `i = 5%`: una póliza de vida entera a los 35 años por $1,000,000 tiene `A_35 = 0.1452`, `ä_35 = 17.9515` y prima anual de **$8,086.55**; a los 10 años (45 años) su reserva es **$85,393.61**. Una póliza dotal mixto a 20 años a los 45 años por $1,000,000 tiene prima anual de **$31,785.80** y a los 10 años su reserva es **$378,017.86**. Todos los valores están en [`verificacion/resultados.md`](verificacion/resultados.md) y en `data/primas_reservas.csv`, con los factores usados para que se puedan replicar.

## Diseño (resumen)

5 tablas en 3FN: un asegurado puede tener varias pólizas, cada póliza tiene su valuación de prima y reserva, y cada póliza puede tener siniestros. La tabla de mortalidad es una sola fuente de verdad: de ella salen `q_x`, `l_x`, `A_x` y `ä_x`. El documento teórico en [`docs/documento-teorico.md`](docs/documento-teorico.md) explica las fórmulas, la tabla de mortalidad y la metodología paso a paso.