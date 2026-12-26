-- MySQL 8.0+. Run after inputs/mysql/01_inputs.sql in the same dedicated schema.
-- Reference implementation for this synthetic feed. One primary reason per row.
CREATE VIEW v_sale_tokens AS
SELECT s.*,
       ROW_NUMBER() OVER (PARTITION BY sale_id ORDER BY source_row) AS copy_number,
       CASE WHEN TRIM(litres_raw) REGEXP '^[0-9]{1,7} L$'
            THEN SUBSTR(TRIM(litres_raw),1,LENGTH(TRIM(litres_raw))-2)
            ELSE TRIM(litres_raw) END AS litres_token
FROM sales_raw s;

CREATE VIEW v_sale_fields AS
SELECT s.*, c.month_id, a.station_id, k.product_id, r.unit_price_ghs, r.unit_cost_ghs,
       CASE WHEN litres_token REGEXP '^[0-9]{1,7}$'
            THEN CAST(litres_token AS DECIMAL(9,0)) END AS litres,
       CASE WHEN price_ghs REGEXP '^[0-9]{1,7}[.][0-9]{2}$'
            THEN CAST(price_ghs AS DECIMAL(10,2)) END AS price_paid,
       CASE WHEN amount_raw REGEXP '^[0-9]{1,10}[.][0-9]{2}$'
            THEN CAST(amount_raw AS DECIMAL(14,2)) END AS amount_ghs
FROM v_sale_tokens s
LEFT JOIN calendar c ON c.sale_day=s.sold_on
LEFT JOIN stations a ON a.station_id=TRIM(s.station_raw)
LEFT JOIN sku_map k ON k.input_code=UPPER(TRIM(s.product_raw))
LEFT JOIN rates r ON c.month_id=r.month_id AND r.product_id=k.product_id;

CREATE VIEW v_sale_reasons AS
SELECT f.*,
       CASE WHEN copy_number>1 THEN 'DUPLICATE'
            WHEN month_id IS NULL THEN 'BAD_DATE'
            WHEN TRIM(station_raw)='' THEN 'MISSING_STATION'
            WHEN station_id IS NULL THEN 'UNKNOWN_STATION'
            WHEN product_id IS NULL THEN 'UNKNOWN_PRODUCT'
            WHEN litres IS NULL OR litres<=0 THEN 'BAD_VOLUME'
            WHEN TRIM(amount_raw)='' THEN 'BLANK_AMOUNT'
            WHEN price_paid IS NULL OR unit_price_ghs IS NULL OR price_paid<>unit_price_ghs THEN 'BAD_PRICE'
            WHEN amount_ghs IS NULL OR ROUND(amount_ghs,2)<>ROUND(litres*price_paid,2) THEN 'BAD_AMOUNT'
            WHEN UPPER(TRIM(product_raw))<>product_id THEN 'ALIAS'
            WHEN TRIM(litres_raw)<>litres_token THEN 'UNIT'
            ELSE 'CLEAN' END AS reason
FROM v_sale_fields f;

CREATE VIEW v_sales_review AS
SELECT v.*,
       CASE WHEN reason='CLEAN' THEN 'RETAIN'
            WHEN reason IN ('ALIAS','UNIT') THEN 'NORMALISE'
            WHEN reason='DUPLICATE' THEN 'EXCLUDE'
            ELSE 'HOLD' END AS disposition
FROM v_sale_reasons v;

CREATE VIEW v_sales_accepted AS
SELECT source_row,sale_id,sold_on,month_id,station_id,product_id,litres,
       price_paid,unit_cost_ghs,amount_ghs,ROUND(litres*unit_cost_ghs,2) AS cost_ghs
FROM v_sales_review WHERE disposition IN ('RETAIN','NORMALISE');

CREATE VIEW v_sales_exceptions AS
SELECT source_row,sale_id,sold_on,station_raw,product_raw,litres_raw,price_ghs,
       amount_raw,reason,disposition
FROM v_sales_review WHERE disposition IN ('EXCLUDE','HOLD');
