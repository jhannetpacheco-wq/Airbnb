/* =====================================================================
   Airbnb Barcelona · Consulta de Power BI: comparativa 2019 vs 2026
   SQL Server (T-SQL) · Base: Airbnb
   Misma limpieza que 05_limpieza_por_anio_RIC.sql en una sola consulta
   (sin tablas temporales ni CTE, para usarla en Power BI).
   ===================================================================== */

SELECT
    v.anio,
    v.id,
    v.host_id,
    v.anfitrion,
    n.neighbourhood_group                       AS distrito,
    v.barrio,
    v.latitud,
    v.longitud,
    v.tipo_alojamiento,

    CASE v.tipo_alojamiento
        WHEN 'Entire home/apt' THEN N'Piso entero'
        WHEN 'Private room'    THEN N'Habitación privada'
        WHEN 'Shared room'     THEN N'Habitación compartida'
        WHEN 'Hotel room'      THEN N'Habitación de hotel'
    END                                         AS tipo_alojamiento_es,

    v.noches_minimas,
    v.num_resenas,
    v.resenas_ultimo_anio,
    v.fecha_ultima_resena,
    v.dias_disponibles,
    v.anuncios_del_anfitrion,
    v.precio_original,
    CAST(v.valla_alta AS DECIMAL(10,2))         AS valla_alta,

    CASE
        WHEN v.precio_original > 0
         AND v.precio_original BETWEEN v.valla_baja AND v.valla_alta THEN 1
        ELSE 0
    END                                         AS precio_valido,

    CASE
        WHEN v.precio_original > 0
         AND v.precio_original BETWEEN v.valla_baja AND v.valla_alta
        THEN v.precio_original
    END                                         AS precio,

    CASE
        WHEN v.precio_original IS NULL OR v.precio_original = 0 THEN N'Sin precio'
        WHEN v.precio_original > v.valla_alta                   THEN N'Atípico alto'
        WHEN v.precio_original < v.valla_baja                   THEN N'Atípico bajo'
        ELSE N'Normal'
    END                                         AS calidad_precio,

    CASE
        WHEN v.precio_original IS NULL OR v.precio_original = 0 THEN N'Sin precio'
        WHEN v.precio_original <  50 THEN N'1. Menos de 50 €'
        WHEN v.precio_original < 100 THEN N'2. 50 a 99 €'
        WHEN v.precio_original < 200 THEN N'3. 100 a 199 €'
        WHEN v.precio_original < 400 THEN N'4. 200 a 399 €'
        ELSE N'5. 400 € o más'
    END                                         AS tramo_precio,

    CASE
        WHEN v.noches_minimas IS NULL THEN N'Sin dato'
        WHEN v.noches_minimas >= 32   THEN N'Temporada'
        ELSE N'Turístico'
    END                                         AS tipo_alquiler,

    CASE
        WHEN v.anuncios_del_anfitrion = 1   THEN N'1 anuncio (particular)'
        WHEN v.anuncios_del_anfitrion <= 10 THEN N'2 a 10 anuncios'
        ELSE N'Más de 10 anuncios (profesional)'
    END                                         AS tipo_anfitrion,

    CASE
        WHEN PATINDEX('%HUTB-[0-9][0-9][0-9][0-9][0-9][0-9]%', v.licencia_texto) > 0
        THEN N'Sí' ELSE N'No'
    END                                         AS tiene_licencia,

    CASE
        WHEN PATINDEX('%HUTB-[0-9][0-9][0-9][0-9][0-9][0-9]%', v.licencia_texto) > 0
        THEN SUBSTRING(v.licencia_texto,
                       PATINDEX('%HUTB-[0-9][0-9][0-9][0-9][0-9][0-9]%', v.licencia_texto), 11)
    END                                         AS codigo_licencia,

    CASE
        WHEN v.resenas_ultimo_anio > 0 THEN N'Sí' ELSE N'No'
    END                                         AS activo

FROM (
    SELECT
        c.*,
        c.p25 - 1.5 * (c.p75 - c.p25) AS valla_baja,
        c.p75 + 1.5 * (c.p75 - c.p25) AS valla_alta
    FROM (
        SELECT
            b.*,
            PERCENTILE_CONT(0.25) WITHIN GROUP (
                ORDER BY CASE WHEN b.precio_original > 0 THEN b.precio_original END)
                OVER (PARTITION BY b.anio, b.tipo_alojamiento) AS p25,
            PERCENTILE_CONT(0.75) WITHIN GROUP (
                ORDER BY CASE WHEN b.precio_original > 0 THEN b.precio_original END)
                OVER (PARTITION BY b.anio, b.tipo_alojamiento) AS p75
        FROM (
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
            FROM dbo.listings_kaggle_2019

            UNION ALL

            SELECT
                2026,
                CAST(id      AS BIGINT),
                CAST(host_id AS BIGINT),
                CAST(host_name AS NVARCHAR(200)),
                CAST(neighbourhood AS NVARCHAR(100)),
                CAST(latitude  AS DECIMAL(9,6)),
                CAST(longitude AS DECIMAL(9,6)),
                CAST(room_type AS NVARCHAR(50)),
                CAST(price AS DECIMAL(10,2)),
                minimum_nights,
                number_of_reviews,
                number_of_reviews_ltm,
                last_review,
                availability_365,
                calculated_host_listings_count,
                CAST(license AS NVARCHAR(MAX))
            FROM dbo.listings
        ) AS b
    ) AS c
) AS v
INNER JOIN dbo.neighbourhoods AS n
        ON n.neighbourhood = v.barrio
WHERE v.noches_minimas <= 365
   OR v.noches_minimas IS NULL
