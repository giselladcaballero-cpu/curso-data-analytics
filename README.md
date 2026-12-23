# Curso de Análisis de Datos — Prácticas y proyecto RetailPro

Repositorio de prácticas y pre-entregas del curso de Análisis de Datos (SQL Server + Power BI).

**Alumna:** Gisella Caballero

## Estructura

| Carpeta | Contenido |
|---|---|
| `modulo1/` | Brief del proyecto RetailPro (pre-entrega 1) y ejercicio CoffeeInsight |
| `modulo2/` | Modelo de datos RetailPro (pre-entrega 2), normalización del videoclub RetroVibes y script `modulo2_unidad1_diseno.sql` |
| `modulo3/` | SQL Server: práctica DDL/DML BodegaTech (`ddl_dml_bodega.sql`); checkpoint Ventas_Tech_DB (`ventas_tech_db.sql`) — ver [`modulo3/README.md`](modulo3/README.md) para instrucciones de ejecución y checklist de la consigna con evidencia; Pre-entrega 4 (`m4_consultas_negocio.sql`) — resumen mensual, ranking de productos, clientes recurrentes y comparación contra el promedio de facturación; Pre-entrega 5 (`m5_consultas_joins.sql`) — vista enriquecida de ventas, clientes y productos sin ventas, consolidado por canal con UNION ALL |
| `modulo4/` | Power BI: conectividad y transformación de datos — carga de `Ventas_export_legacy.xlsx` en Power Query, limpieza y tipado de columnas, y separación en tablas `Clientes`/`Transacciones` — ver [`modulo4/README.md`](modulo4/README.md) para el detalle de cada paso con evidencia |
| `modulo6/` | Checkpoint Pipeline ETL con Power Query y M: conexión a `Pipeline_ETL_Dataset.xlsx`, limpieza de duplicados y nulos, nomenclatura `Dim_`/`Fact_`, merge y documentación en M — ver [`modulo6/README.md`](modulo6/README.md) |

## Proyecto integrador: RetailPro

Distribuidora de tecnología con datos de ventas, clientes, productos y territorios. El objetivo es construir el sistema de análisis completo, desde la base de datos hasta el dashboard ejecutivo.

**Pregunta diagnóstica:** ¿Por qué cayeron las ventas de la región Norte en el último trimestre, qué categorías lo explican y si se perdieron clientes o los clientes compran menos?

## Herramientas

- SQL Server + SQL Server Management Studio (SSMS)
- Power BI
