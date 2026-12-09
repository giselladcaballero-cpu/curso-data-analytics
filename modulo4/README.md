# Módulo 4 — Conectividad y transformación de datos en Power BI

Práctica: preparar un set de ventas (`Ventas_export_legacy.xlsx`, hoja `VENTAS_EXPORT`) para su análisis, conectándolo a Power BI Desktop y transformándolo en Power Query hasta dejarlo listo para el modelo de datos.

## 1. Carga del origen

Se conectó Power BI Desktop al archivo Excel mediante el conector **Libro de Excel** (`Excel.Workbook`), apuntando a la hoja `VENTAS_EXPORT`. Antes de cargar, se revisó la vista previa del navegador para confirmar que la tabla se leía de forma coherente (encabezados técnicos en la primera fila, datos tabulares sin desplazamientos). Se eligió **Transformar datos** (no "Cargar" directo) para poder aplicar todas las limpiezas en Power Query antes de llevar la tabla al modelo.

El archivo cargó sin errores: la consulta base `VENTAS_EXPORT` quedó con 20 columnas y, luego de la limpieza, 900 filas.

## 2. Transformaciones aplicadas (consulta `VENTAS_EXPORT`)

Los pasos se aplicaron en este orden exacto (ver panel "Pasos aplicados" en las capturas de la carpeta `screenshots/`):

| # | Paso | Qué hace | Por qué |
|---|---|---|---|
| 1 | Origen / Navegación | Conecta al archivo y selecciona la hoja `VENTAS_EXPORT` | Punto de entrada de los datos |
| 2 | Encabezados promovidos | Usa la primera fila como nombres de columna | El origen traía los encabezados como una fila de datos en vez de como metadatos de columna |
| 3 | Columnas renombradas | Cambia los 19 nombres técnicos (`COD_OP`, `COD_CLI`, `NOM_CLI`, `FLG_ACT`, `COD_PROD`, etc.) por nombres descriptivos en snake_case/español (`id_operacion`, `id_cliente`, `nombre_cliente`, `cliente_activo`, `id_producto`, etc.) | Nombres como `COD_PRO` o `FLG_ACT` no son autoexplicativos y dificultan el mantenimiento del modelo; un nombre descriptivo documenta el dato por sí mismo |
| 4 | Filas completamente vacías quitadas | Elimina filas donde **todos** los campos son nulos o cadena vacía | El archivo traía filas en blanco (probablemente de un export mal delimitado); no se trata de datos faltantes de un registro real, sino de "ruido" del archivo, así que se eliminan en vez de imputarse |
| 5 | Tipos de datos corregidos | Asigna tipo explícito a cada columna (ver sección 3) | El origen traía todo como texto; sin tipos correctos, Power BI no puede sumar importes, graficar fechas en el eje temporal ni validar enteros |
| 6 | Fechas convertidas | Convierte `fecha_alta_cliente` y `fecha_venta` a tipo `Date` | Ver sección 3.1 — requirió un paso propio porque la conversión directa fallaba |
| 7 | Canal de venta normalizado | Aplica `Text.Proper(Text.Trim(_))` sobre `canal_venta` | El campo traía inconsistencias de mayúsculas/minúsculas y espacios (`"Sucursal"`, `"SUCURSAL "`, `"online"`, `"ONLINE"`) que harían que Power BI tratara "Online" y "ONLINE" como categorías distintas en cualquier tabla o gráfico |
| 8 | Teléfono nulo reemplazado | Nulos de `telefono_cliente` → `"Sin dato"` | Es un dato de contacto opcional; un teléfono ausente no es un error de carga sino la ausencia real del dato, así que se etiqueta en vez de eliminar la fila |
| 9 | Ciudad nula reemplazada | Nulos de `ciudad_cliente` → `"Sin especificar"` | Mismo criterio que el teléfono: dato descriptivo del cliente, no crítico para el cálculo de ventas |
| 10 | Total venta nulo reemplazado | Nulos de `total_venta` → `0` | `total_venta` es un campo numérico que alimenta sumas y promedios; dejarlo en `null` rompe las agregaciones (Power BI las ignora silenciosamente) y un string vacío directamente impide tipar la columna como numérica. `0` es el valor neutro para una suma |
| 11 | Descuento nulo reemplazado | Nulos de `descuento_pct` → `0` | Mismo razonamiento que `total_venta`: ausencia de descuento registrado se interpreta como "no se aplicó descuento", que es `0%`, no un dato faltante |
| 12 | Duplicados quitados | `Table.Distinct` sobre la tabla completa | Elimina operaciones repetidas exactas (mismo id de operación y mismos valores en todas las columnas), que habían quedado en el export por un problema de origen |

Resultado: de ~949 filas originales (tras promover encabezados) se pasó a **900 filas limpias**, sin filas vacías ni duplicados, con 20 columnas correctamente tipadas y sin valores nulos en los campos clave.

## 3. Tipos de datos y justificación

| Columna | Tipo asignado | Justificación |
|---|---|---|
| `id_operacion`, `id_cliente`, `id_producto` | Texto | Son identificadores/códigos (`OP-100820`, `COD_CLI_005`), no cantidades: no tienen sentido aritmético y un `0` inicial se perdería si se tipan como número |
| `nombre_cliente`, `email_cliente`, `telefono_cliente`, `ciudad_cliente`, `provincia_cliente`, `segmento_cliente`, `cliente_activo`, `descripcion_producto`, `rubro_producto`, `moneda`, `canal_venta` | Texto | Son atributos descriptivos/categóricos. `cliente_activo` se mantuvo como texto (flag "S"/"N") en vez de booleano porque así venía codificado en el origen y no se requería lógica booleana para la consigna |
| `cantidad` | Número entero (`Int64.Type`) | Representa unidades vendidas; no puede ser fraccionaria |
| `precio_unitario`, `descuento_pct`, `total_venta` | Número decimal | Son importes y porcentajes que admiten decimales (precios con centavos, descuentos como 0,05 = 5%) |
| `fecha_alta_cliente`, `fecha_venta` | Fecha (`Date`) | Necesarias para análisis temporal (antigüedad de cliente, evolución de ventas por período); dejarlas como texto impediría usarlas en un eje de tiempo o en cálculos de fecha |

### 3.1 Problema con las fechas y solución

El origen almacenaba las fechas como texto con formato `"2024-10-15 00:00:00.000"`. Tanto la conversión directa a tipo `Date` como `Date.From(_)` fallaban con error `DataFormat.Error` (ambigüedad de formato/cultura). La solución fue extraer únicamente el prefijo ISO `yyyy-MM-dd` (los primeros 10 caracteres) con `Text.Start(Text.From(_), 10)` y parsear ese substring con `Date.FromText(...)`, evitando así la parte de hora (siempre en `00:00:00.000`, sin información útil) y la ambigüedad de interpretación.

## 4. Separación en dos tablas

La tabla `VENTAS_EXPORT`, ya limpia, mezclaba en cada fila datos de **cliente** (que se repiten en cada venta que hizo ese cliente) con datos de **transacción** (únicos por operación). Mantenerla así genera redundancia: el nombre, email, ciudad, etc. de un cliente se repite tantas veces como ventas tenga, lo que infla el modelo y complica el mantenimiento (si cambia el email de un cliente, habría que actualizarlo en todas sus filas de venta).

**Criterio de separación:** cualquier columna cuyo valor depende únicamente del cliente (no cambia entre una venta y otra del mismo cliente) pasa a la tabla `Clientes`; cualquier columna que describe una operación de venta puntual (y que varía incluso para el mismo cliente) pasa a la tabla `Transacciones`, que queda vinculada a `Clientes` por `id_cliente` como clave foránea.

- **`Clientes`** (consulta de referencia de `VENTAS_EXPORT`, columnas elegidas con "Elegir columnas"): `id_cliente`, `nombre_cliente`, `email_cliente`, `telefono_cliente`, `ciudad_cliente`, `provincia_cliente`, `segmento_cliente`, `cliente_activo`, `fecha_alta_cliente`. Como la tabla de origen está a nivel de venta, un mismo cliente aparecía repetido una vez por cada operación; se aplicó **Quitar duplicados** sobre `id_cliente` para dejar un único registro por cliente. Resultado: **119 clientes únicos**, 9 columnas.
- **`Transacciones`** (otra consulta de referencia de `VENTAS_EXPORT`): `id_operacion`, `id_cliente` (clave foránea hacia `Clientes`), `fecha_venta`, `id_producto`, `descripcion_producto`, `rubro_producto`, `cantidad`, `precio_unitario`, `descuento_pct`, `total_venta`, `moneda`, `canal_venta`. Cada fila es una operación de venta distinta, por lo que no se quitaron duplicados adicionales. Resultado: **900 transacciones**, 12 columnas.

La consulta intermedia `VENTAS_EXPORT` se dejó con la carga deshabilitada ("Habilitar carga" desactivado): solo existe como paso de limpieza del que derivan `Clientes` y `Transacciones`; al modelo de datos de Power BI solo se cargan estas dos tablas finales.

## 5. Evidencia (capturas del panel "Pasos aplicados")

- [`screenshots/01_ventas_export_pasos_completos.jpg`](screenshots/01_ventas_export_pasos_completos.jpg) — consulta `VENTAS_EXPORT` con los 12 pasos de limpieza aplicados y la vista previa de datos.
- [`screenshots/02_ventas_export_pasos_aplicados_zoom.jpg`](screenshots/02_ventas_export_pasos_aplicados_zoom.jpg) — detalle ampliado del panel "Pasos aplicados" de `VENTAS_EXPORT`.
- [`screenshots/03_clientes_pasos_y_preview.jpg`](screenshots/03_clientes_pasos_y_preview.jpg) — consulta `Clientes`: columnas elegidas + duplicados quitados, 119 filas.
- [`screenshots/04_transacciones_pasos_y_preview.jpg`](screenshots/04_transacciones_pasos_y_preview.jpg) — consulta `Transacciones`: columnas elegidas, 900 filas.
- [`screenshots/05_modelo_datos_cargado_powerbi.jpg`](screenshots/05_modelo_datos_cargado_powerbi.jpg) — Power BI Desktop con ambas tablas (`Clientes` y `Transacciones`) cargadas sin errores en el panel de datos del informe.

## 6. Impacto del tipado `Date` en el modelo

Para verificar en la práctica que el tipado de `fecha_venta` como `Date` (sección 3.1) realmente habilita análisis temporal y no es solo un requisito formal, se armó un gráfico de líneas de "Suma de total_venta por Mes" en el lienzo del informe: al arrastrar `fecha_venta` al eje X, Power BI generó automáticamente la jerarquía de fecha (`Año` → `Trimestre` → `Mes` → `Día`, ver `screenshots/06_impacto_tipado_date_grafico_mensual.jpg`), algo que **solo está disponible cuando la columna es de tipo `Date`** — con texto, Power BI la habría tratado como una categoría más y no habría ofrecido ninguna jerarquía temporal ni la opción de perforar (drill down) por mes.

Haciendo drill down hasta el nivel "Mes" se obtiene una serie temporal legible de la evolución mensual de ventas (eje X con `enero`, `febrero`, `marzo`, ... en orden cronológico real, no alfabético), lo que permite detectar a simple vista los meses de mayor y menor facturación. Si `fecha_venta` hubiera quedado como texto, el eje habría ordenado los meses alfabéticamente (`abril`, `agosto`, `diciembre`...) en lugar de cronológicamente, haciendo el gráfico inútil para el análisis.

- [`screenshots/06_impacto_tipado_date_grafico_mensual.jpg`](screenshots/06_impacto_tipado_date_grafico_mensual.jpg) — gráfico de líneas de ventas por mes construido sobre `fecha_venta` (tipo `Date`), junto con el pozo "Eje X" mostrando la jerarquía `Año/Trimestre/Mes` que Power BI generó automáticamente a partir del tipo de dato.

## 7. Conector alternativo: Google Sheets

El origen de este ejercicio (`Ventas_export_legacy.xlsx`) se recibió como un archivo de Google Sheets y se decidió descargarlo como `.xlsx` para conectarlo con el conector **Libro de Excel**. Una alternativa, sin descargar el archivo, habría sido usar el conector **Web** apuntando a la URL de publicación de la hoja (`Archivo > Publicar en la Web` en Google Sheets, eligiendo formato CSV o XLSX), o el conector nativo de **Google Sheets** si estuviera disponible en la versión de Power BI Desktop utilizada.

Diferencias relevantes entre ambos enfoques:

| | Libro de Excel (archivo local) | Google Sheets / Web (URL publicada) |
|---|---|---|
| Actualización de datos | Manual: hay que volver a descargar el archivo y actualizar el origen cada vez que cambian los datos en la planilla | Automática al actualizar la consulta: Power BI vuelve a leer la URL publicada, trayendo los cambios hechos en Google Sheets sin pasos manuales |
| Dependencia de conexión | Ninguna una vez descargado el archivo; funciona sin internet | Requiere que la hoja siga publicada y accesible por URL; si se despublica o cambia el link, la consulta falla |
| Control de versión del origen | El archivo queda fijo en el momento de la descarga (snapshot) | Siempre refleja el estado más reciente de la hoja, lo que puede ser una ventaja o un riesgo si alguien edita la planilla sin avisar |
| Configuración | Más simple: solo se indica una ruta de archivo | Requiere publicar la hoja con los permisos correctos y mantener la URL estable |

Para este ejercicio se priorizó el conector de Excel porque el enunciado pedía trabajar sobre un archivo exportado ("legacy") y no sobre la planilla viva, pero en un escenario de actualización periódica del dashboard, el conector Web/Google Sheets sería preferible por evitar el paso manual de descarga.

## 8. Resumen de criterios (checklist de la consigna)

- ✅ Carga sin errores en Power BI Desktop (captura 05).
- ✅ Todas las columnas con nombres descriptivos y en minúsculas/snake_case, sin nombres técnicos (`COD_CLI_001`, `FLG_ACT`, etc.).
- ✅ Tipos de datos correctos: fechas como `Date`, importes como decimal, cantidades como entero, ids como texto.
- ✅ Sin filas completamente vacías ni duplicados en las tablas finales.
- ✅ Nulos resueltos con un criterio justificado por columna (ver sección 3 y paso 8-11), no ignorados.
- ✅ Separación en dos tablas independientes (`Clientes` y `Transacciones`) según el criterio de dependencia funcional descrito en la sección 4.
- ✅ Impacto del tipado `Date` demostrado con un gráfico temporal real (sección 6).
- ✅ Conector alternativo (Google Sheets/Web) documentado y comparado con el usado (sección 7).
