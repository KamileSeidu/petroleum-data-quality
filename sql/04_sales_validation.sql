USE petroleum_data_quality;

-- Preserve all source rows. The lowest source position identifies the first copy.
CREATE OR REPLACE VIEW v_sale_tokens AS
SELECT s.*,
       MIN(source_row) OVER (PARTITION BY sale_id) AS first_row,
       TRIM(COALESCE(station_raw, '')) AS station_key,
       UPPER(TRIM(COALESCE(product_raw, ''))) AS product_key,
       CASE WHEN RIGHT(TRIM(litres_raw), 2) = ' L'
            THEN LEFT(TRIM(litres_raw), CHAR_LENGTH(TRIM(litres_raw)) - 2)
            ELSE TRIM(litres_raw) END AS litres_token
FROM raw_sales AS s;

-- Parse only complete numeric strings. Preserve the original fields for investigation.
-- Match the valid calendar as ISO text so impossible dates remain visible.
CREATE OR REPLACE VIEW v_sale_fields AS
SELECT t.*, c.sale_day, c.month_id, a.station_id, k.product_id,
       r.unit_price_ghs, r.unit_cost_ghs,
       CASE WHEN litres_token REGEXP '^[0-9]{1,7}$'
            THEN CAST(litres_token AS DECIMAL(7,0)) END AS litres,
       CASE WHEN price_ghs REGEXP '^[0-9]{1,7}[.][0-9]{2}$'
            THEN CAST(price_ghs AS DECIMAL(9,2)) END AS price_paid,
       CASE WHEN amount_raw REGEXP '^[0-9]{1,10}[.][0-9]{2}$'
            THEN CAST(amount_raw AS DECIMAL(12,2)) END AS amount_ghs
FROM v_sale_tokens AS t
LEFT JOIN calendar AS c ON t.sold_on = CAST(c.sale_day AS CHAR)
LEFT JOIN stations AS a ON a.station_id = t.station_key
LEFT JOIN sku_map AS k ON k.input_code = t.product_key
LEFT JOIN rates AS r ON r.month_id = c.month_id AND r.product_id = k.product_id;

-- Calculate the expected sale once. An absent input leaves a NULL result.
CREATE OR REPLACE VIEW v_sale_amounts AS
SELECT f.*, ROUND(litres * price_paid, 2) AS expected_amount
FROM v_sale_fields AS f;

-- Assign one primary reason per row in the same order as Power Query.
CREATE OR REPLACE VIEW v_sale_reasons AS
SELECT x.*, amount_ghs - expected_amount AS amount_difference,
       CASE
         WHEN source_row > first_row THEN 'DUPLICATE'
         WHEN month_id IS NULL THEN 'BAD_DATE'
         WHEN station_key = '' THEN 'MISSING_STATION'
         WHEN station_id IS NULL THEN 'UNKNOWN_STATION'
         WHEN product_id IS NULL THEN 'UNKNOWN_PRODUCT'
         WHEN litres IS NULL OR litres <= 0 THEN 'BAD_VOLUME'
         WHEN NULLIF(TRIM(amount_raw), '') IS NULL THEN 'BLANK_AMOUNT'
         WHEN price_paid IS NULL OR unit_price_ghs IS NULL
              OR price_paid <> unit_price_ghs THEN 'BAD_PRICE'
         WHEN amount_ghs IS NULL OR amount_ghs <> expected_amount THEN 'BAD_AMOUNT'
         WHEN product_key <> product_id THEN 'ALIAS'
         WHEN TRIM(litres_raw) <> litres_token THEN 'UNIT'
         ELSE 'CLEAN'
       END AS reason
FROM v_sale_amounts AS x;

-- Separate the reason a row was flagged from the decision about its use.
CREATE OR REPLACE VIEW v_sales_review AS
SELECT v.*,
       CASE WHEN reason = 'CLEAN' THEN 'RETAIN'
            WHEN reason IN ('ALIAS','UNIT') THEN 'NORMALISE'
            WHEN reason = 'DUPLICATE' THEN 'EXCLUDE'
            ELSE 'HOLD' END AS disposition
FROM v_sale_reasons AS v;

-- Report approved identifiers, a typed date and the modelled product cost.
CREATE OR REPLACE VIEW v_sales_accepted AS
SELECT source_row, sale_id, sale_day AS sold_on, month_id, station_id,
       product_id, litres, price_paid, amount_ghs, unit_cost_ghs,
       ROUND(litres * unit_cost_ghs, 2) AS cost_ghs,
       amount_ghs - ROUND(litres * unit_cost_ghs, 2) AS gross_profit_ghs,
       reason, disposition
FROM v_sales_review
WHERE disposition IN ('RETAIN','NORMALISE');

-- Keep both groups for reconciliation. Only HOLD needs source-owner follow-up.
CREATE OR REPLACE VIEW v_sales_exceptions AS
SELECT source_row, sale_id, sold_on, station_raw, product_raw, litres_raw,
       price_ghs, amount_raw, litres, amount_ghs, expected_amount,
       amount_difference, reason, disposition
FROM v_sales_review
WHERE disposition IN ('HOLD','EXCLUDE');