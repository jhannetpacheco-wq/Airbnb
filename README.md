# Airbnb en Barcelona: ¿qué ha cambiado entre 2019 y 2026?

![SQL Server](https://img.shields.io/badge/SQL_Server-T--SQL-CC2927?logo=microsoftsqlserver&logoColor=white)
![Power BI](https://img.shields.io/badge/Power_BI-DAX-F2C811?logo=powerbi&logoColor=black)
![Datos](https://img.shields.io/badge/Datos-Inside_Airbnb-FF5A5F)

![Vista previa del proyecto](https://raw.githubusercontent.com/jhannetpacheco-wq/Airbnb/gh-pages/img/social-preview.png)

<p align="center">
  <a href="https://jhannetpacheco-wq.github.io/Airbnb/"><img src="https://img.shields.io/badge/Ver_el_informe_de_Power_BI-ef6f5e?style=for-the-badge&logo=powerbi&logoColor=white" alt="Ver el informe de Power BI"></a>
</p>

Barcelona lleva años regulando los pisos turísticos. En este proyecto limpié y analicé más de **35.000 anuncios** de Airbnb con **SQL Server** y **Power BI** para contar, con datos, cómo ha cambiado Airbnb en la ciudad entre dos momentos: **julio de 2019** y **septiembre de 2026**.

## 🧭 Índice

<p align="center">
  <a href="#datos"><img src="https://raw.githubusercontent.com/jhannetpacheco-wq/Airbnb/gh-pages/img/indice_1.png" width="32%" alt="01 · Los datos"></a>
  <a href="#preguntas"><img src="https://raw.githubusercontent.com/jhannetpacheco-wq/Airbnb/gh-pages/img/indice_2.png" width="32%" alt="02 · Las preguntas"></a>
  <a href="#proceso"><img src="https://raw.githubusercontent.com/jhannetpacheco-wq/Airbnb/gh-pages/img/indice_3.png" width="32%" alt="03 · Proceso"></a>
  <br>
  <a href="#resultados"><img src="https://raw.githubusercontent.com/jhannetpacheco-wq/Airbnb/gh-pages/img/indice_4.png" width="32%" alt="04 · Resultados"></a>
  <a href="#power-bi"><img src="https://raw.githubusercontent.com/jhannetpacheco-wq/Airbnb/gh-pages/img/indice_5.png" width="32%" alt="05 · Modelo de Power BI"></a>
  <a href="#estructura"><img src="https://raw.githubusercontent.com/jhannetpacheco-wq/Airbnb/gh-pages/img/indice_6.png" width="32%" alt="06 · Estructura del repositorio"></a>
  <br>
  <a href="#reproducir"><img src="https://raw.githubusercontent.com/jhannetpacheco-wq/Airbnb/gh-pages/img/indice_7.png" width="32%" alt="07 · Cómo reproducirlo"></a>
  <a href="#limites"><img src="https://raw.githubusercontent.com/jhannetpacheco-wq/Airbnb/gh-pages/img/indice_8.png" width="32%" alt="08 · Límites del análisis"></a>
  <a href="#proximos"><img src="https://raw.githubusercontent.com/jhannetpacheco-wq/Airbnb/gh-pages/img/indice_9.png" width="32%" alt="09 · Próximos pasos"></a>
</p>

<a id="datos"></a>

![01 · Los datos](https://raw.githubusercontent.com/jhannetpacheco-wq/Airbnb/gh-pages/img/seccion_1.png)

- **Fuente:** [Inside Airbnb](https://insideairbnb.com/), datos públicos extraídos de la web de Airbnb para Barcelona.
- **Base de datos:** SQL Server, base `Airbnb`, de solo lectura. Por eso la limpieza se hace con tablas temporales (`#`).

| Tabla de origen | Contenido | Filas |
|---|---|---|
| `dbo.listings_kaggle_2019` | Anuncios de julio de 2019 | 19.833 |
| `dbo.listings` | Anuncios de septiembre de 2026 | 15.236 |
| `dbo.neighbourhoods` | Relación barrio → distrito (73 barrios, 10 distritos) | 73 |

Cada fila es **un anuncio en un año concreto**. Un mismo anuncio puede aparecer en los dos años, así que la clave única es `anio` + `id`.

> ![Nota](https://img.shields.io/badge/%E2%84%B9%EF%B8%8F_NOTA-0969da?style=for-the-badge)
>
> Para comparar años solo se usan los anuncios **activos** (`activo = Sí`), es decir, los que tuvieron al menos una reseña en los últimos 12 meses. Así se compara lo que de verdad se alquila en cada año y no los anuncios abandonados.

<details>
<summary><b>Ver las variables principales</b></summary>

<br>

| Variable | Qué es |
|---|---|
| `anio` | Año de la foto de los datos (2019 o 2026). |
| `distrito`, `barrio`, `latitud`, `longitud` | Ubicación del anuncio. |
| `tipo_alojamiento_es` | Piso entero, habitación privada, habitación compartida u habitación de hotel. |
| `tipo_anfitrion` | 1 anuncio (particular), de 2 a 10 anuncios o más de 10 anuncios (profesional). |
| `tipo_alquiler` | Turístico (menos de 32 noches mínimas), temporada (32 o más) o sin dato. |
| `precio_original` | Precio por noche publicado, sin limpiar. |
| `precio` | **Precio limpio.** Es el original si es normal y queda vacío si es atípico. Es el que se usa para medianas y promedios. |
| `precio_valido` / `calidad_precio` | Marca de calidad del precio: normal, atípico alto, atípico bajo o sin precio. |
| `tramo_precio` | Rango de precio, para histogramas. |
| `tiene_licencia` / `codigo_licencia` | Si el anuncio muestra un código de licencia turística `HUTB-XXXXXX`. |
| `activo` | `Sí` si el anuncio tuvo al menos una reseña en los últimos 12 meses. |

</details>

<a id="preguntas"></a>

![02 · Las preguntas](https://raw.githubusercontent.com/jhannetpacheco-wq/Airbnb/gh-pages/img/seccion_2.png)

| Pregunta | Qué se mide |
|---|---|
| **¿Hay más o menos Airbnb?** | Anuncios activos y anfitriones en 2019 frente a 2026. |
| **¿Es más caro?** | Precio mediano por noche según el tipo de alojamiento. |
| **¿Quién alquila y dónde?** | Particulares frente a profesionales, licencias y reparto por barrios y distritos. |

<a id="proceso"></a>

![03 · Proceso](https://raw.githubusercontent.com/jhannetpacheco-wq/Airbnb/gh-pages/img/seccion_3.png)

El flujo de trabajo tiene seis etapas: las cuatro primeras preparan **cada periodo por separado** en SQL, la quinta integra 2019 y 2026 en una sola tabla y la sexta la lleva al modelo de Power BI.

```mermaid
flowchart TB
    A[("🗄️ Fuentes<br>de datos")]

    subgraph SQL1["Preparación de datos en SQL · por periodo"]
        direction TB
        B["<b>1</b><br>Normalización y<br>estandarización de datos"] --> C["<b>2</b><br>Validación de<br>calidad de datos"]
        C --> D["<b>3</b><br>Detección de valores<br>atípicos en el precio"]
        D --> E["<b>4</b><br>Enriquecimiento<br>de datos"]
    end

    subgraph SQL2["Integración"]
        F["<b>5</b><br>Consolidación<br>2019 + 2026"]
    end

    subgraph PBI["Modelado y visualización"]
        direction TB
        G["<b>6</b><br>Carga de datos<br>a Power BI"] --> H[["📊 Informe"]]
    end

    A --> B
    E --> F
    F --> G

    classDef origen fill:#3a4452,stroke:#1d232d,color:#ffffff
    classDef sql fill:#1F9E8F,stroke:#14695f,color:#ffffff
    classDef ric fill:#E0533F,stroke:#a33a2b,color:#ffffff
    classDef union fill:#f2b36b,stroke:#b9803f,color:#1d232d
    classDef pbi fill:#F2C811,stroke:#b39200,color:#1d232d
    class A origen
    class B,C,E sql
    class D ric
    class F union
    class G,H pbi
```

| Etapa | Descripción | Resultado | Script |
|:---:|---|---|---|
| **1** | **Normalización y estandarización de datos:** mismas columnas, nomenclatura y tipos de dato en ambos periodos | Estructura común para 2019 y 2026 | [`05`](1.%20SQL/05_limpieza_por_anio_RIC.sql) |
| **2** | **Validación de calidad de datos:** duplicados, valores nulos, rangos y consistencia de categorías | Incidencias de calidad identificadas | [`05`](1.%20SQL/05_limpieza_por_anio_RIC.sql) |
| **3** | **Detección de valores atípicos en el precio:** método del rango intercuartílico (RIC) | Cada precio clasificado como normal o atípico | [`05`](1.%20SQL/05_limpieza_por_anio_RIC.sql) |
| **4** | **Enriquecimiento de datos:** filtros, distrito, licencia y variables derivadas | `#limpio_2019` y `#limpio_2026` | [`05`](1.%20SQL/05_limpieza_por_anio_RIC.sql) |
| **5** | **Consolidación de periodos:** integración con `UNION ALL` | `#listings_comparativa`, 35.064 anuncios | [`05`](1.%20SQL/05_limpieza_por_anio_RIC.sql) |
| **6** | **Carga de datos a Power BI:** la misma lógica en una sola consulta | Tabla `Anuncios` del modelo | [`06`](1.%20SQL/06_power_bi_comparativa.sql) |

### 1️⃣ Normalización y estandarización de datos
Las dos tablas de origen tienen columnas y formatos distintos. Se llevan a un **esquema común**, con la misma nomenclatura en español y los mismos tipos de dato, para poder integrarlas.
- En 2019 el precio es un campo de texto (`'$1,200.00'`). Se eliminan `$` y `,` y se convierte a número con `TRY_CAST`.
- En 2019 se usa `neighbourhood_cleansed`, el nombre oficial del barrio, para garantizar la correspondencia con `neighbourhoods`.

### 2️⃣ Validación de calidad de datos
En cada periodo se analiza:
- **Unicidad:** existencia de registros duplicados.
- **Completitud:** anuncios sin precio, sin reseñas o sin licencia.
- **Validez de rangos:** noches mínimas de temporada (32 o más), imposibles (más de 365) o sin dato.
- **Consistencia de categorías:** tipos de alojamiento correctamente escritos.
- **Integridad referencial:** que todos los barrios existan en `neighbourhoods`.

### 3️⃣ Detección de valores atípicos en el precio
El precio presenta valores extremos (de más de 11.000 € la noche) que sesgan las medidas de tendencia central. Para identificarlos se aplica el método del **rango intercuartílico (RIC)**:

```
RIC        = P75 − P25
valla_baja = P25 − 1,5 × RIC
valla_alta = P75 + 1,5 × RIC
```

Un precio fuera de los límites (vallas) se clasifica como **valor atípico**.

> ![Nota](https://img.shields.io/badge/%E2%84%B9%EF%B8%8F_NOTA-0969da?style=for-the-badge)
>
> **Clave del análisis:** el RIC se calcula **segmentado por año y por tipo de alojamiento**. Por año, porque los precios de 2019 y de 2026 corresponden a mercados distintos. Por tipo, porque un piso entero y una habitación tienen distribuciones de precio diferentes: con un único RIC global, las habitaciones (más baratas) reducían el límite superior y la mayoría de los "atípicos" eran pisos enteros con precios normales para su categoría.

<details>
<summary><b>Ver el código SQL del cálculo de los límites</b></summary>

<br>

```sql
WITH cuartiles AS (
    SELECT DISTINCT
        tipo_alojamiento,
        PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY precio_original)
            OVER (PARTITION BY tipo_alojamiento) AS p25,
        PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY precio_original)
            OVER (PARTITION BY tipo_alojamiento) AS p75
    FROM #anuncios_2026
    WHERE precio_original > 0
),
vallas AS (
    SELECT
        tipo_alojamiento,
        p25 - 1.5 * (p75 - p25) AS valla_baja,
        p75 + 1.5 * (p75 - p25) AS valla_alta
    FROM cuartiles
)
SELECT
    a.id,
    a.tipo_alojamiento,
    a.precio_original,
    CASE
        WHEN a.precio_original > 0
         AND a.precio_original BETWEEN v.valla_baja AND v.valla_alta THEN 1
        ELSE 0
    END AS precio_valido
FROM #anuncios_2026 AS a
LEFT JOIN vallas AS v
       ON v.tipo_alojamiento = a.tipo_alojamiento;
```

El script completo está en [`1. SQL/05_limpieza_por_anio_RIC.sql`](1.%20SQL/05_limpieza_por_anio_RIC.sql).

</details>

> ![Importante](https://img.shields.io/badge/%E2%9D%97_IMPORTANTE-8250df?style=for-the-badge)
>
> Los anuncios con precio atípico **no se eliminan**. Se marcan con `precio_valido = 0` y su precio depurado queda como nulo. Así se mantienen en los recuentos, pero no sesgan la mediana.

### 4️⃣ Enriquecimiento de datos
- **Filtrado:** se excluyen los anuncios con **más de 365 noches mínimas** y se **conservan** los que no tienen dato.
- **Enriquecimiento geográfico:** se incorpora el **distrito** a partir del barrio.
- **Extracción de texto:** se obtiene el **código de licencia turística** de Barcelona (`HUTB-` + 6 dígitos) con `PATINDEX` y `SUBSTRING`.
- **Variables derivadas:** tipo de anfitrión, tipo de alquiler, tramo de precio y anuncio activo.

### 5️⃣ Consolidación de periodos
Con ambos periodos preparados, se integran con `UNION ALL` en una sola tabla de **35.064 anuncios** (19.832 de 2019 y 15.232 de 2026).

### 6️⃣ Carga de datos a Power BI
Power BI no admite tablas temporales, así que la misma lógica se implementa en **una única consulta** con subconsultas anidadas. Esa consulta alimenta la tabla `Anuncios` del modelo.

<a id="resultados"></a>

![04 · Resultados](https://raw.githubusercontent.com/jhannetpacheco-wq/Airbnb/gh-pages/img/seccion_4.png)

![Cinco cambios en siete años](https://raw.githubusercontent.com/jhannetpacheco-wq/Airbnb/gh-pages/img/resultado_conclusiones.png)

### 📉 ¿Hay más o menos Airbnb?
![Anuncios activos en 2019 y 2026](https://raw.githubusercontent.com/jhannetpacheco-wq/Airbnb/gh-pages/img/resultado_anuncios.png)

En 2026 hay **3.611 anuncios activos menos** que en 2019. La oferta de Airbnb en Barcelona se ha reducido un 27 %.

### 🏠 ¿Qué se alquila, quién y dónde?
![Pisos enteros, profesionales y Eixample en 2019 y 2026](https://raw.githubusercontent.com/jhannetpacheco-wq/Airbnb/gh-pages/img/resultado_mercado.png)

- **Pisos enteros:** pasan de ser la mitad de los anuncios a ser 8 de cada 10.
- **Profesionales:** casi la mitad de los anuncios ya son de anfitriones con más de 10 pisos. En 2019 era uno de cada cuatro.
- **Eixample:** el distrito del centro concentra cada vez más anuncios.

### 💶 ¿Es más caro?
![Precio mediano de un piso entero en 2019 y 2026](https://raw.githubusercontent.com/jhannetpacheco-wq/Airbnb/gh-pages/img/resultado_precio.png)

El precio mediano de un piso entero por noche pasa de **100 € a 228 €**: sube un **128 %**. Por cada 100 € que costaba una noche en 2019, hoy cuesta 228 €.

### 📋 En resumen

| | Cambio | 2019 | 2026 |
|---|---|:---:|:---:|
| 📉 | **Hay menos Airbnb:** anuncios activos | 13.549 | **9.938** (−27 %) |
| 🏠 | **Más pisos enteros:** % de anuncios que son un piso completo | 49 % | **80 %** |
| 📍 | **Más en el centro:** % de anuncios en el distrito del Eixample | 35 % | **40 %** |
| 💼 | **Más profesionales:** % de anuncios de anfitriones con más de 10 pisos | 24 % | **46 %** |
| 💶 | **Más caro:** mediana de un piso entero por noche | 100 € | **228 €** (+128 %) |

> ![Importante](https://img.shields.io/badge/%E2%9D%97_IMPORTANTE-8250df?style=for-the-badge)
>
> **Conclusión:** hoy hay menos anuncios, pero son más caros, son sobre todo pisos enteros, se concentran en el centro y están cada vez más en manos de anfitriones profesionales.

<a id="power-bi"></a>

![05 · Modelo de Power BI](https://raw.githubusercontent.com/jhannetpacheco-wq/Airbnb/gh-pages/img/seccion_5.png)

El informe usa la tabla `Anuncios` y una tabla de medidas DAX. Responde a las tres preguntas: **cuántos hay**, **qué se alquila y a qué precio**, y **quién alquila y dónde**, con un mapa por barrio.

📊 **[Ver las 6 páginas del informe en la web](https://jhannetpacheco-wq.github.io/Airbnb/)** o [descargarlo en PDF](https://jhannetpacheco-wq.github.io/Airbnb/informe_airbnb_barcelona.pdf).

[![Página 1 del informe de Power BI](https://raw.githubusercontent.com/jhannetpacheco-wq/Airbnb/gh-pages/img/pagina_1.png)](https://jhannetpacheco-wq.github.io/Airbnb/)

<details>
<summary><b>Ver las medidas DAX principales</b></summary>

<br>

| Medida | Para qué sirve |
|---|---|
| `Total anuncios`, `Anfitriones` | Contar anuncios y anfitriones distintos. |
| `Mediana precio`, `Promedio precio` | Precio por noche, calculado con el precio limpio. |
| `% Pisos enteros`, `% Profesionales`, `% Con licencia`, `% Eixample` | Cuotas del mercado. |
| `… 2019`, `… 2026`, `Var % …` | Comparar años con `CALCULATE` y calcular la variación porcentual. |
| `Anuncios publicados`, `Anuncios activos` | Publicados frente a activos, quitando el filtro con `REMOVEFILTERS`. |
| `Color var …` | Colores condicionales: rojo si baja y verde azulado si sube. |

Ejemplo:

```dax
Mediana piso entero 2026 =
CALCULATE(
    [Mediana precio],
    Anuncios[anio] = "2026",
    Anuncios[tipo_alojamiento_es] = "Piso entero"
)
```

</details>

<a id="estructura"></a>

![06 · Estructura del repositorio](https://raw.githubusercontent.com/jhannetpacheco-wq/Airbnb/gh-pages/img/seccion_6.png)

```
Airbnb/
├── 1. SQL/
│   ├── 05_limpieza_por_anio_RIC.sql    Calidad, detección de atípicos (RIC) y consolidación 2019 + 2026
│   └── 06_power_bi_comparativa.sql     La misma lógica en una sola consulta, para Power BI
├── 2. POWER BI/
│   └── Modelo Airbnb Power BI.pbix     Modelo e informe de Power BI
└── README.md
```

La galería web del informe y las imágenes de este README se publican desde la rama `gh-pages`.

<a id="reproducir"></a>

![07 · Cómo reproducirlo](https://raw.githubusercontent.com/jhannetpacheco-wq/Airbnb/gh-pages/img/seccion_7.png)

1. Tener en SQL Server una base `Airbnb` con las tablas `listings`, `listings_kaggle_2019` y `neighbourhoods` (datos de Inside Airbnb).
2. **SQL:** abrir [`1. SQL/05_limpieza_por_anio_RIC.sql`](1.%20SQL/05_limpieza_por_anio_RIC.sql) en DBeaver o SSMS y ejecutarlo de arriba abajo en la **misma pestaña**, porque las tablas `#` solo existen en esa conexión.
3. **Power BI:** abrir [`2. POWER BI/Modelo Airbnb Power BI.pbix`](2.%20POWER%20BI/Modelo%20Airbnb%20Power%20BI.pbix) con Power BI Desktop. Para conectarlo a otra base, ir a *Obtener datos → SQL Server → Opciones avanzadas* y pegar la consulta de [`1. SQL/06_power_bi_comparativa.sql`](1.%20SQL/06_power_bi_comparativa.sql). Después, cambiar la columna `anio` a tipo **Texto**.

<a id="limites"></a>

![08 · Límites del análisis](https://raw.githubusercontent.com/jhannetpacheco-wq/Airbnb/gh-pages/img/seccion_8.png)

> ![Precaución](https://img.shields.io/badge/%E2%9A%A0%EF%B8%8F_PRECAUCI%C3%93N-cf222e?style=for-the-badge)
>
> - Son **dos fotos** de fechas distintas, no la evolución año a año. Puede haber efecto de temporada (julio frente a septiembre).
> - El precio es el que publica el anfitrión para esa fecha, no el que realmente se cobra.
> - "Activo" se mide con reseñas, así que es una aproximación. Un piso alquilado sin reseñas aparecería como no activo.
> - Las habitaciones de hotel no se comparan entre años, porque en 2019 esa categoría no existía.
> - Los datos muestran **el cambio, no su causa**.

<a id="proximos"></a>

![09 · Próximos pasos](https://raw.githubusercontent.com/jhannetpacheco-wq/Airbnb/gh-pages/img/seccion_9.png)

- Añadir años intermedios para ver la tendencia.
- Cruzar los datos con el registro oficial de licencias turísticas.
- Comparar con el precio del alquiler de larga duración.

---

## ✍️ Autora

**Jhannet Pacheco**, analista de datos. [github.com/jhannetpacheco-wq](https://github.com/jhannetpacheco-wq)
