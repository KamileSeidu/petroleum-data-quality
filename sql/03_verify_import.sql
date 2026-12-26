USE petroleum_data_quality;

-- Grid A. Each original line must appear once, including duplicate transactions.
SELECT COUNT(*) AS raw_rows,
       COUNT(DISTINCT source_row) AS distinct_source_rows,
       MIN(source_row) AS first_row, MAX(source_row) AS last_row,
       COUNT(DISTINCT sale_id) AS distinct_sales,
       SUM(CASE WHEN NULLIF(TRIM(sale_id), '') IS NULL THEN 1 ELSE 0 END) AS missing_ids
FROM raw_sales;

-- Grid B. A group of three copies contributes two excess rows.
SELECT COUNT(*) AS repeated_ids,
       COALESCE(SUM(copies - 1), 0) AS excess_rows,
       COALESCE(MAX(copies), 0) AS largest_group
FROM (
    SELECT sale_id, COUNT(*) AS copies
    FROM raw_sales
    WHERE NULLIF(TRIM(sale_id), '') IS NOT NULL
    GROUP BY sale_id
    HAVING COUNT(*) > 1
) AS repeated;

-- Grid C. Known examples reveal silent conversions even when row counts match.
SELECT source_row, sale_id, sold_on, station_raw, litres_raw, price_ghs, amount_raw
FROM raw_sales
WHERE source_row IN (45, 123, 197, 216, 257)
ORDER BY source_row;

-- Grid D. Check calendar coverage, month labels and both fuel rates per month.
WITH months AS (
    SELECT DISTINCT month_id FROM calendar
), products AS (
    SELECT DISTINCT product_id FROM sku_map
)
SELECT (SELECT MIN(sale_day) FROM calendar) AS first_day,
       (SELECT MAX(sale_day) FROM calendar) AS last_day,
       (SELECT COUNT(*) FROM calendar
        WHERE month_id <> DATE_FORMAT(sale_day, '%Y-%m')) AS wrong_months,
       COUNT(*) AS expected_rate_pairs,
       COUNT(*) - COUNT(r.product_id) AS missing_rate_pairs
FROM months AS m
CROSS JOIN products AS p
LEFT JOIN rates AS r
  ON r.month_id = m.month_id AND r.product_id = p.product_id;