-- =========================================
-- 1. DATA EXPLORATION
-- =========================================

-- Preview sales data for 2017
SELECT *
FROM ventas_2017
LIMIT 10;

-- Preview product catalog
SELECT *
FROM productos
LIMIT 10;

-- Preview product categories mapping
SELECT *
FROM productos_categorias
LIMIT 10;

-- Preview sales territories
SELECT *
FROM territorios
LIMIT 10;

-- Preview marketing campaigns data
SELECT *
FROM campanas
LIMIT 10;

-- =========================================
-- 2. DATA PREPARATION & FEATURE ENGINEERING
-- =========================================

-- Combine sales, product, category, and territory data
-- This creates a unified dataset for analysis

SELECT
    v.numero_pedido,
    v.clave_producto,
    p.nombre_producto,
    pc.clave_categoria,
    COALESCE(p.precio_producto, 0) AS precio_producto,
    COALESCE(v.cantidad_pedido, 0) AS cantidad_pedido,
    COALESCE(p.costo_producto, 0) AS costo_producto,
    t.pais,
    t.continente,
    v.clave_territorio
FROM ventas_2017 v
LEFT JOIN productos AS p
    ON v.clave_producto = p.clave_producto
LEFT JOIN productos_categorias AS pc
    ON p.clave_subcategoria = pc.clave_subcategoria
LEFT JOIN territorios AS t
    ON v.clave_territorio = t.clave_territorio;

-- =========================================
-- 3. METRICS CALCULATION (REVENUE & COST)
-- =========================================

-- Calculate total revenue and total cost per transaction
-- These metrics will be used for profitability analysis

SELECT
    v.numero_pedido,
    v.clave_producto,
    p.nombre_producto,
    pc.clave_categoria,
    COALESCE(p.precio_producto, 0) AS precio_producto,
    COALESCE(v.cantidad_pedido, 0) AS cantidad_pedido,
    COALESCE(p.costo_producto, 0) AS costo_producto,
    t.pais,
    t.continente,
    v.clave_territorio,

    -- Business metrics
    COALESCE(p.precio_producto, 0) * COALESCE(v.cantidad_pedido, 0) AS ingreso_total,
    COALESCE(p.costo_producto, 0) * COALESCE(v.cantidad_pedido, 0) AS costo_total

FROM ventas_2017 AS v
JOIN productos AS p
    ON v.clave_producto = p.clave_producto
LEFT JOIN productos_categorias AS pc
    ON p.clave_subcategoria = pc.clave_subcategoria
LEFT JOIN territorios AS t
    ON v.clave_territorio = t.clave_territorio;
-- =========================================
-- 4. BUSINESS ANALYSIS (REVENUE, COST & PROFITABILITY)
-- =========================================

-- Aggregate revenue, cost, and campaign investment by territory
-- This provides a high-level financial overview per region

SELECT
    v.pais,
    v.clave_territorio,

    -- Core financial metrics
    SUM(v.ingreso_total)::integer AS ingresos,
    SUM(v.costo_total)::integer AS costos,

    -- Marketing investment
    COALESCE(SUM(c.costo_campana::integer), 0) AS costo_campana

FROM ventas_clean AS v
LEFT JOIN campanas AS c
    ON v.clave_territorio = c.clave_territorio::integer

GROUP BY
    v.pais,
    v.clave_territorio

ORDER BY
    ingresos DESC;


-- =========================================
-- 5. PROFITABILITY & ROI ANALYSIS
-- =========================================

-- Calculate gross profit, margin, and ROI by territory
-- This helps evaluate business performance and marketing efficiency

SELECT
    p.pais,
    p.clave_territorio,

    -- Revenue & cost
    SUM(p.ingresos)::integer AS ingresos,
    SUM(p.costos)::integer AS costos,

    -- Campaign cost
    COALESCE(SUM(c.costo_campana), 0)::integer AS costo_campana,

    -- Profitability metrics
    (SUM(p.ingresos) - SUM(p.costos))::integer AS beneficio_bruto,

    -- Margin (%)
    ((SUM(p.ingresos) - SUM(p.costos)) * 100 
        / NULLIF(SUM(p.ingresos), 0)) AS margen_pct,

    -- ROI (%)
    ((SUM(p.ingresos) - SUM(p.costos)) * 100 
        / NULLIF(SUM(c.costo_campana), 0)) AS roi_pct

FROM pais_ingreso_costo AS p
LEFT JOIN pais_campanas AS c
    ON p.clave_territorio = c.clave_territorio

GROUP BY
    p.pais,
    p.clave_territorio

ORDER BY
    roi_pct DESC NULLS LAST;

-- =========================================
-- 6. DATA QUALITY CHECKS
-- =========================================

-- Validate NULL values in key columns (sales table)
-- Ensures data completeness for critical fields

SELECT
    SUM(CASE WHEN numero_pedido IS NULL THEN 1 ELSE 0 END) AS nulos_num_pedidos,
    SUM(CASE WHEN clave_producto IS NULL THEN 1 ELSE 0 END) AS nulos_clave_producto,
    SUM(CASE WHEN clave_territorio IS NULL THEN 1 ELSE 0 END) AS nulos_clave_territorio
FROM ventas_2017;


-- Validate non-positive quantities (invalid sales records)
-- Quantity should always be greater than zero

SELECT
    COUNT(*) AS filas_cantidad_no_valida
FROM ventas_2017
WHERE cantidad_pedido <= 0;


-- Validate negative product prices (data inconsistency)
-- Prices should not be negative

SELECT
    COUNT(*) AS productos_precio_no_valido
FROM productos
WHERE precio_producto < 0;