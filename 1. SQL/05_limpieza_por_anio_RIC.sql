/* =====================================================================
   Airbnb Barcelona · Limpieza por año con RIC y unión 2019 + 2026
   SQL Server (T-SQL) · Base: Airbnb
   Precios atípicos: fuera de [P25 - 1,5·RIC ; P75 + 1,5·RIC],
   calculado por año y por tipo de alojamiento.
   ===================================================================== */

USE Airbnb;


/* ===================== 2026 ===================== */

-- 1. Estandarizar
DROP TABLE IF EXISTS #anuncios_2026;

SELECT
    2026                                          AS anio,
    CAST(id      AS BIGINT)                       AS id,
    CAST(host_id AS BIGINT)                       AS host_id,
    CAST(host_name AS NVARCHAR(200))              AS anfitrion,
    CAST(neighbourhood AS NVARCHAR(100))          AS barrio,
    CAST(latitude  AS DECIMAL(9,6))               AS latitud,
    CAST(longitude AS DECIMAL(9,6))               AS longitud,
    CAST(room_type AS NVARCHAR(50))               AS tipo_alojamiento,
    CAST(price AS DECIMAL(10,2))                  AS precio_original,
    minimum_nights                                AS noches_minimas,
    number_of_reviews                             AS num_resenas,
    number_of_reviews_ltm                         AS resenas_ultimo_anio,
    last_review                                   AS fecha_ultima_resena,
    availability_365                              AS dias_disponibles,
    calculated_host_listings_count                AS anuncios_del_anfitrion,
    CAST(license AS NVARCHAR(MAX))                AS licencia_texto
INTO #anuncios_2026
FROM dbo.listings;


-- 2. Calidad
SELECT COUNT(*)           AS total_filas,
       COUNT(DISTINCT id) AS ids_distintos
FROM #anuncios_2026;

SELECT COUNT(*) AS sin_precio
FROM #anuncios_2026
WHERE precio_original IS NULL OR precio_original = 0;

SELECT SUM(CASE WHEN noches_minimas >= 32  THEN 1 ELSE 0 END) AS temporada,
       SUM(CASE WHEN noches_minimas > 365  THEN 1 ELSE 0 END) AS mas_de_365,
       SUM(CASE WHEN noches_minimas IS NULL THEN 1 ELSE 0 END) AS sin_dato
FROM #anuncios_2026;

SELECT SUM(CASE WHEN num_resenas = 0        THEN 1 ELSE 0 END) AS sin_resenas,
       SUM(CASE WHEN licencia_texto IS NULL THEN 1 ELSE 0 END) AS sin_licencia
FROM #anuncios_2026;

SELECT tipo_alojamiento, COUNT(*) AS anuncios
FROM #anuncios_2026
GROUP BY tipo_alojamiento
ORDER BY anuncios DESC;

SELECT COUNT(*) AS barrio_desconocido
FROM #anuncios_2026 AS a
LEFT JOIN dbo.neighbourhoods AS n ON n.neighbourhood = a.barrio
WHERE n.neighbourhood IS NULL;


-- 3. Distribución del precio
SELECT DISTINCT
    COUNT(*)                                                      OVER () AS anuncios_con_precio,
    MIN(precio_original)                                          OVER () AS minimo,
    PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY precio_original) OVER () AS p25,
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY precio_original) OVER () AS mediana,
    AVG(precio_original)                                          OVER () AS promedio,
    PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY precio_original) OVER () AS p75,
    PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY precio_original) OVER () AS p95,
    MAX(precio_original)                                          OVER () AS maximo
FROM #anuncios_2026
WHERE precio_original > 0;


-- 4. RIC y vallas por tipo de alojamiento
WITH cuartiles AS (
    SELECT DISTINCT
        tipo_alojamiento,
        PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY precio_original)
            OVER (PARTITION BY tipo_alojamiento) AS p25,
        PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY precio_original)
            OVER (PARTITION BY tipo_alojamiento) AS p75
    FROM #anuncios_2026
    WHERE precio_original > 0
)
SELECT
    tipo_alojamiento,
    CAST(p25                         AS DECIMAL(10,2)) AS p25,
    CAST(p75                         AS DECIMAL(10,2)) AS p75,
    CAST(p75 - p25                   AS DECIMAL(10,2)) AS ric,
    CAST(p25 - 1.5 * (p75 - p25)     AS DECIMAL(10,2)) AS valla_baja,
    CAST(p75 + 1.5 * (p75 - p25)     AS DECIMAL(10,2)) AS valla_alta
FROM cuartiles
ORDER BY tipo_alojamiento;


-- 5. Tabla limpia
DROP TABLE IF EXISTS #limpio_2026;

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
    a.anio,
    a.id,
    a.host_id,
    a.anfitrion,
    n.neighbourhood_group                       AS distrito,
    a.barrio,
    a.latitud,
    a.longitud,
    a.tipo_alojamiento,
    a.noches_minimas,
    a.num_resenas,
    a.resenas_ultimo_anio,
    a.fecha_ultima_resena,
    a.dias_disponibles,
    a.anuncios_del_anfitrion,
    a.precio_original,
    CAST(v.valla_baja AS DECIMAL(10,2))         AS valla_baja,
    CAST(v.valla_alta AS DECIMAL(10,2))         AS valla_alta,

    CASE
        WHEN a.precio_original > 0
         AND a.precio_original BETWEEN v.valla_baja AND v.valla_alta THEN 1
        ELSE 0
    END                                         AS precio_valido,

    CASE
        WHEN a.precio_original > 0
         AND a.precio_original BETWEEN v.valla_baja AND v.valla_alta
        THEN a.precio_original
    END                                         AS precio,

    CASE
        WHEN a.precio_original IS NULL OR a.precio_original = 0 THEN N'Sin precio'
        WHEN a.precio_original > v.valla_alta                   THEN N'Atípico alto'
        WHEN a.precio_original < v.valla_baja                   THEN N'Atípico bajo'
        ELSE N'Normal'
    END                                         AS calidad_precio,

    CASE
        WHEN a.precio_original IS NULL OR a.precio_original = 0 THEN N'Sin precio'
        WHEN a.precio_original <  50 THEN N'1. Menos de 50 €'
        WHEN a.precio_original < 100 THEN N'2. 50 a 99 €'
        WHEN a.precio_original < 200 THEN N'3. 100 a 199 €'
        WHEN a.precio_original < 400 THEN N'4. 200 a 399 €'
        ELSE N'5. 400 € o más'
    END                                         AS tramo_precio,

    CASE
        WHEN a.noches_minimas IS NULL THEN N'Sin dato'
        WHEN a.noches_minimas >= 32   THEN N'Temporada'
        ELSE N'Turístico'
    END                                         AS tipo_alquiler,

    CASE
        WHEN a.anuncios_del_anfitrion = 1   THEN N'1 anuncio (particular)'
        WHEN a.anuncios_del_anfitrion <= 10 THEN N'2 a 10 anuncios'
        ELSE N'Más de 10 anuncios (profesional)'
    END                                         AS tipo_anfitrion,

    CASE
        WHEN PATINDEX('%HUTB-[0-9][0-9][0-9][0-9][0-9][0-9]%', a.licencia_texto) > 0
        THEN N'Sí' ELSE N'No'
    END                                         AS tiene_licencia,

    CASE
        WHEN PATINDEX('%HUTB-[0-9][0-9][0-9][0-9][0-9][0-9]%', a.licencia_texto) > 0
        THEN SUBSTRING(a.licencia_texto,
                       PATINDEX('%HUTB-[0-9][0-9][0-9][0-9][0-9][0-9]%', a.licencia_texto), 11)
    END                                         AS codigo_licencia,

    CASE
        WHEN a.resenas_ultimo_anio > 0 THEN N'Sí' ELSE N'No'
    END                                         AS activo

INTO #limpio_2026
FROM #anuncios_2026 AS a
LEFT JOIN vallas AS v
       ON v.tipo_alojamiento = a.tipo_alojamiento
INNER JOIN dbo.neighbourhoods AS n
        ON n.neighbourhood = a.barrio
WHERE a.noches_minimas <= 365
   OR a.noches_minimas IS NULL;


-- 6. Comprobación
SELECT calidad_precio,
       precio_valido,
       COUNT(*)             AS anuncios,
       MIN(precio_original) AS precio_min,
       MAX(precio_original) AS precio_max
FROM #limpio_2026
GROUP BY calidad_precio, precio_valido
ORDER BY precio_valido DESC, calidad_precio;


/* ===================== 2019 ===================== */

-- 7. Estandarizar (precio en texto '$1,200.00')
DROP TABLE IF EXISTS #anuncios_2019;

SELECT
    2019                                          AS anio,
    CAST(id      AS BIGINT)                       AS id,
    CAST(host_id AS BIGINT)                       AS host_id,
    CAST(host_name AS NVARCHAR(200))              AS anfitrion,
    CAST(neighbourhood_cleansed AS NVARCHAR(100)) AS barrio,
    CAST(latitude  AS DECIMAL(9,6))               AS latitud,
    CAST(longitude AS DECIMAL(9,6))               AS longitud,
    CAST(room_type AS NVARCHAR(50))               AS tipo_alojamiento,
    TRY_CAST(REPLACE(REPLACE(price, '$', ''), ',', '') AS DECIMAL(10,2))
                                                  AS precio_original,
    minimum_nights                                AS noches_minimas,
    number_of_reviews                             AS num_resenas,
    number_of_reviews_ltm                         AS resenas_ultimo_anio,
    last_review                                   AS fecha_ultima_resena,
    availability_365                              AS dias_disponibles,
    calculated_host_listings_count                AS anuncios_del_anfitrion,
    CAST(license AS NVARCHAR(MAX))                AS licencia_texto
INTO #anuncios_2019
FROM dbo.listings_kaggle_2019;


-- 8. Calidad
SELECT COUNT(*)           AS total_filas,
       COUNT(DISTINCT id) AS ids_distintos
FROM #anuncios_2019;

SELECT COUNT(*) AS sin_precio
FROM #anuncios_2019
WHERE precio_original IS NULL OR precio_original = 0;

SELECT SUM(CASE WHEN noches_minimas >= 32  THEN 1 ELSE 0 END) AS temporada,
       SUM(CASE WHEN noches_minimas > 365  THEN 1 ELSE 0 END) AS mas_de_365,
       SUM(CASE WHEN noches_minimas IS NULL THEN 1 ELSE 0 END) AS sin_dato
FROM #anuncios_2019;

SELECT SUM(CASE WHEN num_resenas = 0        THEN 1 ELSE 0 END) AS sin_resenas,
       SUM(CASE WHEN licencia_texto IS NULL THEN 1 ELSE 0 END) AS sin_licencia
FROM #anuncios_2019;

SELECT tipo_alojamiento, COUNT(*) AS anuncios
FROM #anuncios_2019
GROUP BY tipo_alojamiento
ORDER BY anuncios DESC;

SELECT COUNT(*) AS barrio_desconocido
FROM #anuncios_2019 AS a
LEFT JOIN dbo.neighbourhoods AS n ON n.neighbourhood = a.barrio
WHERE n.neighbourhood IS NULL;


-- 9. Distribución del precio
SELECT DISTINCT
    COUNT(*)                                                      OVER () AS anuncios_con_precio,
    MIN(precio_original)                                          OVER () AS minimo,
    PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY precio_original) OVER () AS p25,
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY precio_original) OVER () AS mediana,
    AVG(precio_original)                                          OVER () AS promedio,
    PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY precio_original) OVER () AS p75,
    PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY precio_original) OVER () AS p95,
    MAX(precio_original)                                          OVER () AS maximo
FROM #anuncios_2019
WHERE precio_original > 0;


-- 10. RIC y vallas por tipo de alojamiento
WITH cuartiles AS (
    SELECT DISTINCT
        tipo_alojamiento,
        PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY precio_original)
            OVER (PARTITION BY tipo_alojamiento) AS p25,
        PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY precio_original)
            OVER (PARTITION BY tipo_alojamiento) AS p75
    FROM #anuncios_2019
    WHERE precio_original > 0
)
SELECT
    tipo_alojamiento,
    CAST(p25                         AS DECIMAL(10,2)) AS p25,
    CAST(p75                         AS DECIMAL(10,2)) AS p75,
    CAST(p75 - p25                   AS DECIMAL(10,2)) AS ric,
    CAST(p25 - 1.5 * (p75 - p25)     AS DECIMAL(10,2)) AS valla_baja,
    CAST(p75 + 1.5 * (p75 - p25)     AS DECIMAL(10,2)) AS valla_alta
FROM cuartiles
ORDER BY tipo_alojamiento;


-- 11. Tabla limpia
DROP TABLE IF EXISTS #limpio_2019;

WITH cuartiles AS (
    SELECT DISTINCT
        tipo_alojamiento,
        PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY precio_original)
            OVER (PARTITION BY tipo_alojamiento) AS p25,
        PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY precio_original)
            OVER (PARTITION BY tipo_alojamiento) AS p75
    FROM #anuncios_2019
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
    a.anio,
    a.id,
    a.host_id,
    a.anfitrion,
    n.neighbourhood_group                       AS distrito,
    a.barrio,
    a.latitud,
    a.longitud,
    a.tipo_alojamiento,
    a.noches_minimas,
    a.num_resenas,
    a.resenas_ultimo_anio,
    a.fecha_ultima_resena,
    a.dias_disponibles,
    a.anuncios_del_anfitrion,
    a.precio_original,
    CAST(v.valla_baja AS DECIMAL(10,2))         AS valla_baja,
    CAST(v.valla_alta AS DECIMAL(10,2))         AS valla_alta,

    CASE
        WHEN a.precio_original > 0
         AND a.precio_original BETWEEN v.valla_baja AND v.valla_alta THEN 1
        ELSE 0
    END                                         AS precio_valido,

    CASE
        WHEN a.precio_original > 0
         AND a.precio_original BETWEEN v.valla_baja AND v.valla_alta
        THEN a.precio_original
    END                                         AS precio,

    CASE
        WHEN a.precio_original IS NULL OR a.precio_original = 0 THEN N'Sin precio'
        WHEN a.precio_original > v.valla_alta                   THEN N'Atípico alto'
        WHEN a.precio_original < v.valla_baja                   THEN N'Atípico bajo'
        ELSE N'Normal'
    END                                         AS calidad_precio,

    CASE
        WHEN a.precio_original IS NULL OR a.precio_original = 0 THEN N'Sin precio'
        WHEN a.precio_original <  50 THEN N'1. Menos de 50 €'
        WHEN a.precio_original < 100 THEN N'2. 50 a 99 €'
        WHEN a.precio_original < 200 THEN N'3. 100 a 199 €'
        WHEN a.precio_original < 400 THEN N'4. 200 a 399 €'
        ELSE N'5. 400 € o más'
    END                                         AS tramo_precio,

    CASE
        WHEN a.noches_minimas IS NULL THEN N'Sin dato'
        WHEN a.noches_minimas >= 32   THEN N'Temporada'
        ELSE N'Turístico'
    END                                         AS tipo_alquiler,

    CASE
        WHEN a.anuncios_del_anfitrion = 1   THEN N'1 anuncio (particular)'
        WHEN a.anuncios_del_anfitrion <= 10 THEN N'2 a 10 anuncios'
        ELSE N'Más de 10 anuncios (profesional)'
    END                                         AS tipo_anfitrion,

    CASE
        WHEN PATINDEX('%HUTB-[0-9][0-9][0-9][0-9][0-9][0-9]%', a.licencia_texto) > 0
        THEN N'Sí' ELSE N'No'
    END                                         AS tiene_licencia,

    CASE
        WHEN PATINDEX('%HUTB-[0-9][0-9][0-9][0-9][0-9][0-9]%', a.licencia_texto) > 0
        THEN SUBSTRING(a.licencia_texto,
                       PATINDEX('%HUTB-[0-9][0-9][0-9][0-9][0-9][0-9]%', a.licencia_texto), 11)
    END                                         AS codigo_licencia,

    CASE
        WHEN a.resenas_ultimo_anio > 0 THEN N'Sí' ELSE N'No'
    END                                         AS activo

INTO #limpio_2019
FROM #anuncios_2019 AS a
LEFT JOIN vallas AS v
       ON v.tipo_alojamiento = a.tipo_alojamiento
INNER JOIN dbo.neighbourhoods AS n
        ON n.neighbourhood = a.barrio
WHERE a.noches_minimas <= 365
   OR a.noches_minimas IS NULL;


-- 12. Comprobación
SELECT calidad_precio,
       precio_valido,
       COUNT(*)             AS anuncios,
       MIN(precio_original) AS precio_min,
       MAX(precio_original) AS precio_max
FROM #limpio_2019
GROUP BY calidad_precio, precio_valido
ORDER BY precio_valido DESC, calidad_precio;


/* ===================== Unión 2019 + 2026 ===================== */

-- 13. Unión
DROP TABLE IF EXISTS #listings_comparativa;

SELECT * INTO #listings_comparativa FROM #limpio_2019
UNION ALL
SELECT * FROM #limpio_2026;


-- 14. Comprobación por año y por tipo
SELECT anio,
       COUNT(*)                                         AS anuncios,
       SUM(precio_valido)                               AS precio_normal,
       SUM(CASE WHEN activo = N'Sí' THEN 1 ELSE 0 END)  AS activos
FROM #listings_comparativa
GROUP BY anio
ORDER BY anio;

SELECT anio,
       tipo_alojamiento,
       MAX(valla_alta)                                                   AS valla_alta,
       SUM(CASE WHEN calidad_precio = N'Normal'       THEN 1 ELSE 0 END) AS normales,
       SUM(CASE WHEN calidad_precio = N'Atípico alto' THEN 1 ELSE 0 END) AS atipicos,
       SUM(CASE WHEN calidad_precio = N'Sin precio'   THEN 1 ELSE 0 END) AS sin_precio
FROM #listings_comparativa
GROUP BY anio, tipo_alojamiento
ORDER BY anio, tipo_alojamiento;


-- 15. Resumen de precio por año
SELECT DISTINCT
    anio,
    COUNT(*)                                                      OVER (PARTITION BY anio) AS anuncios,
    MIN(precio_original)                                          OVER (PARTITION BY anio) AS minimo,
    PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY precio_original) OVER (PARTITION BY anio) AS p25,
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY precio_original) OVER (PARTITION BY anio) AS mediana,
    CAST(AVG(precio_original)                                     OVER (PARTITION BY anio) AS DECIMAL(10,2)) AS promedio,
    PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY precio_original) OVER (PARTITION BY anio) AS p75,
    MAX(precio_original)                                          OVER (PARTITION BY anio) AS maximo
FROM #listings_comparativa
WHERE precio_valido = 1
ORDER BY anio;


-- 16. Promedio y mediana por año y tipo de alojamiento
SELECT DISTINCT
    anio,
    tipo_alojamiento,
    COUNT(*) OVER (PARTITION BY anio, tipo_alojamiento)                      AS anuncios,
    CAST(AVG(precio_original) OVER (PARTITION BY anio, tipo_alojamiento)
         AS DECIMAL(10,2))                                                   AS promedio,
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY precio_original)
        OVER (PARTITION BY anio, tipo_alojamiento)                           AS mediana
FROM #listings_comparativa
WHERE precio_valido = 1
ORDER BY tipo_alojamiento, anio;
