# Checkpoint: Pipeline ETL con Power Query y M

Conexión de Power BI Desktop al archivo `Pipeline_ETL_Dataset.xlsx` (provisto por el curso), con limpieza, tipado, nomenclatura estándar y documentación en lenguaje M de las 4 tablas del modelo.

## Resultado final

| Consulta | Filas finales | Transformaciones clave |
|---|---|---|
| `Dim_Categorias` | 4 | Eliminación de filas vacías de relleno del rango de Excel |
| `Dim_Clientes` | 11 | Eliminación de filas vacías, duplicado por `id_cliente` quitado, 2 nulos resueltos |
| `Dim_Productos` | 12 | Eliminación de filas vacías, duplicado por `id_producto` quitado, 2 nulos resueltos |
| `Fact_Ventas` | 50 | Tipado de columnas (incluida `fecha_venta` como Date), eliminación de filas vacías, merge con `Dim_Productos` |

## Tabla de documentación — qué transformó cada paso y por qué

### Dim_Clientes

| Paso | Qué hace | Por qué |
|---|---|---|
| Tipos asignados | Asigna `Int64.Type` a `id_cliente`, `type date` a `fecha_registro`, `type text` al resto | Sin tipos correctos no se puede relacionar la tabla en el modelo ni construir líneas de tiempo |
| Filas vacías eliminadas | `Table.SelectRows` descarta filas donde todos los campos están vacíos o nulos | El rango de Excel incluye filas de relleno después de los clientes reales |
| Duplicados quitados | `Table.Distinct` sobre `id_cliente` (no toda la fila) | El cliente `id_cliente = 1` (María López) estaba cargado dos veces; la PK de una dimensión debe ser única para que las relaciones funcionen |
| Email completado | Reemplaza el nulo de Valentina Paz por `valentina@mail.com` | Se aplica la misma convención que usan el resto de los emails del dataset (nombre de pila en minúscula + `@mail.com`) |
| Ciudad completada | Reemplaza el nulo de Roberto Díaz por `Sin especificar` | No hay forma de inferir la ciudad real a partir de otros campos (el país, Argentina, tiene muchas ciudades posibles); se prefiere dejarlo explícito antes que inventar un dato |

### Dim_Productos

| Paso | Qué hace | Por qué |
|---|---|---|
| Tipos asignados | `Int64.Type` para IDs y stock, `type number` para precio/costo, `type text` para el resto | Necesario para poder operar los importes y relacionar por ID |
| Filas vacías eliminadas | Igual que en Clientes | Mismo problema de relleno del rango de Excel |
| Duplicados quitados | `Table.Distinct` sobre `id_producto` | El producto `id_producto = 103` (Monitor 4K 27") estaba duplicado |
| Categoría completada | Reemplaza el nulo de "Laptop Gaming Pro" por `Computación` | Se infiere por coincidencia: todos los demás productos con `subcategoria = "Laptops"` pertenecen a esa categoría |
| Precio estimado | Reemplaza el nulo de "SSD Externo 1TB" (costo=75) por `145` | Un precio nulo es un dato crítico porque impide calcular ingresos en Fact_Ventas; se estima aplicando el margen promedio del catálogo (precio/costo ≈ 1,93x → 75 × 1,93 ≈ 145) en lugar de dejarlo vacío o en 0 |

### Dim_Categorias

| Paso | Qué hace | Por qué |
|---|---|---|
| Tipos asignados | `Int64.Type` para `id_categoria`, `type text` para el resto | Tipado correcto de la dimensión más simple del modelo |
| Filas vacías eliminadas | Descarta filas de relleno | Mismo criterio que en el resto de las hojas; esta tabla no tenía duplicados ni nulos reales |

### Fact_Ventas

| Paso | Qué hace | Por qué |
|---|---|---|
| Tipos asignados | `type date` para `fecha_venta`, `Int64.Type` para IDs/cantidad, `type number` para montos | `fecha_venta` llegaba como entero (serial de Excel); sin convertirla a Date no se puede armar una línea de tiempo en el informe |
| Filas vacías eliminadas | Descarta filas de relleno | La hoja de ventas no tenía duplicados ni nulos en los datos reales, pero sí el mismo relleno de filas vacías |
| Consultas combinadas | `Table.NestedJoin` entre `Fact_Ventas` y `Dim_Productos` por `id_producto` (`LeftOuter`) | La tabla de hechos tenía el ID del producto pero no su nombre ni categoría |
| Dim_Productos expandida | `Table.ExpandTableColumn` trae únicamente `nombre_producto` y `categoria` | Se expanden solo esas dos columnas (no toda la dimensión) para no duplicar información ya modelada en `Dim_Productos` |

## Evidencia

Las capturas de pantalla (panel de Consultas, Pasos Aplicados, Vista de Datos de cada tabla) están incluidas en el PDF de entrega `Pipeline_ETL_Caballero_Gisella.pdf`.

## Archivo

[`Pipeline_ETL_Caballero_Gisella.pbix`](Pipeline_ETL_Caballero_Gisella.pbix)
