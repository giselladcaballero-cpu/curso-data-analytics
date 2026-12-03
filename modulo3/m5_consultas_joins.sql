-- Motor utilizado: SQL Server (SSMS)
-- ==========================================
-- M5 - Consultas con JOINs para el proyecto RetailPro
-- Cruza la vista enriquecida de ventas sobre el esquema creado en el
-- Checkpoint del Módulo 3 (Ventas_Tech_DB).
-- Autora: Gisella Caballero
-- ==========================================

USE Ventas_Tech_DB;
GO


-- === CONSULTA 1: Vista base del proyecto (INNER JOIN) ===
-- Propósito: enriquecer cada venta con los datos descriptivos de cliente y
-- producto en una sola fila (materia prima para el dashboard de Power BI).
-- Columnas para agrupar: ciudad, nombre_categoria. Columna para filtrar: fecha_venta.
SELECT
    v.fecha_venta,
    v.id_cliente,
    c.nombre            AS nombre_cliente,
    c.ciudad,
    p.nombre_producto,
    cat.nombre_categoria,
    v.cantidad,
    v.precio_unitario,
    (v.cantidad * v.precio_unitario) AS total_venta
FROM ventas v
INNER JOIN clientes c   ON v.id_cliente = c.id_cliente
INNER JOIN productos p  ON v.id_producto = p.id_producto
INNER JOIN categorias cat ON p.id_categoria = cat.id_categoria
ORDER BY v.fecha_venta;
GO
-- Hallazgo: la vista devuelve las 10 ventas del período, por $6.444
-- facturados en total. Agrupando por ciudad, Buenos Aires concentra
-- $2.640 (~41% del total), la mayor participación de todas las ciudades.


-- === CONSULTA 2: Clientes sin ventas (LEFT JOIN) ===
-- Propósito: detectar clientes registrados que todavía no compraron, para
-- que CRM los contacte.
SELECT
    c.id_cliente,
    c.nombre,
    c.email,
    c.fecha_registro
FROM clientes c
LEFT JOIN ventas v ON c.id_cliente = v.id_cliente
WHERE v.id_venta IS NULL;
GO
-- Hallazgo: 1 de los 6 clientes registrados (Jorge Medina, ~17% de la
-- base) no tiene ninguna compra desde que se registró el 2024-03-20; es
-- el único caso que CRM tiene para contactar con una campaña de activación.


-- === CONSULTA 3: Productos sin ventas (LEFT JOIN) ===
-- Propósito: detectar productos del catálogo que no tuvieron ningún
-- movimiento, para que el área de producto los revise o los promocione.
SELECT
    p.id_producto,
    p.nombre_producto,
    cat.nombre_categoria,
    p.precio
FROM productos p
INNER JOIN categorias cat ON p.id_categoria = cat.id_categoria
LEFT JOIN ventas v ON p.id_producto = v.id_producto
WHERE v.id_venta IS NULL;
GO
-- Hallazgo: 1 de los 7 productos del catálogo (Webcam HD 1080p, ~14% del
-- catálogo) no registra ninguna venta en el período; es el único artículo
-- que el área de producto tendría que revisar o promocionar por falta de movimiento.


-- === CONSULTA 4: Consolidado por canal (UNION ALL) ===
-- Propósito: comparar la facturación entre dos quincenas de marzo 2024.
-- El canal ("Primera quincena" / "Segunda quincena") no existe en las
-- tablas: se genera como literal dentro de cada SELECT según la fecha.
SELECT
    canal,
    SUM(total) AS total_canal
FROM (
    SELECT fecha_venta, cantidad * precio_unitario AS total, 'Primera quincena' AS canal
    FROM ventas
    WHERE fecha_venta < '2024-03-10'

    UNION ALL

    SELECT fecha_venta, cantidad * precio_unitario AS total, 'Segunda quincena' AS canal
    FROM ventas
    WHERE fecha_venta >= '2024-03-10'
) AS consolidado
GROUP BY canal
ORDER BY canal;
GO
-- Hallazgo: la primera quincena facturó $3.230 (4 ventas) y la segunda
-- $3.214 (6 ventas) — una diferencia menor al 1% del total del mes, lo que
-- muestra una facturación pareja entre ambas quincenas, sin un período
-- claramente dominante.
