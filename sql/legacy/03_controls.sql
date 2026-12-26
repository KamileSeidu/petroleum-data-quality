-- Run these read-only checks after 02_review.sql. Compare to the reference controls.
SELECT disposition,reason,COUNT(*) AS row_count_actual
FROM v_sales_review GROUP BY disposition,reason ORDER BY disposition,reason;

SELECT COUNT(*) AS accepted_rows,COUNT(DISTINCT sale_id) AS unique_sales,
       SUM(litres) AS litres,ROUND(SUM(amount_ghs),2) AS revenue_ghs,
       ROUND(SUM(cost_ghs),2) AS cost_ghs
FROM v_sales_accepted;

SELECT COUNT(*) AS source_rows, COUNT(DISTINCT source_row) AS distinct_rows,
       SUM(CASE WHEN disposition IN ('RETAIN','NORMALISE') THEN 1 ELSE 0 END) AS accepted_rows,
       SUM(CASE WHEN disposition IN ('EXCLUDE','HOLD') THEN 1 ELSE 0 END) AS exception_rows
FROM v_sales_review;

-- Export this result as UTF-8 CSV with column headers, in the listed order.
SELECT source_row,sale_id,reason,disposition FROM v_sales_review ORDER BY source_row;
