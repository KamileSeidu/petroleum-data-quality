USE petroleum_data_quality;

-- E. Detect rows lost or multiplied during lookups.
SELECT COUNT(*) AS reviewed_rows, COUNT(DISTINCT source_row) AS unique_rows,
       SUM(source_row = first_row) AS first_copies,
       SUM(source_row > first_row) AS later_copies
FROM v_sales_review;

-- F. Inspect each reason separately. Totals alone can hide misclassifications.
SELECT disposition, reason, COUNT(*) AS records
FROM v_sales_review
GROUP BY disposition, reason
ORDER BY disposition, reason;

-- G. Compare reporting totals with the independently prepared Excel baseline.
SELECT COUNT(*) AS accepted_rows, COUNT(DISTINCT sale_id) AS unique_sales,
       SUM(litres) AS accepted_litres, SUM(amount_ghs) AS revenue_ghs,
       SUM(cost_ghs) AS cost_ghs, SUM(gross_profit_ghs) AS profit_ghs
FROM v_sales_accepted;

-- H. Aggregate each view separately to avoid a many-to-many join.
-- The amount check covers recorded amounts only. Count missing values explicitly.
WITH rev AS (
    SELECT COUNT(*) AS n, SUM(litres) AS vol, SUM(amount_ghs) AS amt
    FROM v_sales_review
), acc AS (
    SELECT COUNT(*) AS n, SUM(litres) AS vol, SUM(amount_ghs) AS amt
    FROM v_sales_accepted
), exc AS (
    SELECT COUNT(*) AS n, SUM(litres) AS vol, SUM(amount_ghs) AS amt,
           SUM(disposition = 'HOLD') AS held,
           SUM(disposition = 'EXCLUDE') AS excluded,
           SUM(amount_ghs IS NULL) AS missing_amounts
    FROM v_sales_exceptions
)
SELECT exc.n AS exceptions, exc.held, exc.excluded, exc.missing_amounts,
       rev.n - acc.n - exc.n AS row_gap,
       rev.vol - acc.vol - exc.vol AS litre_gap,
       rev.amt - acc.amt - exc.amt AS amount_gap
FROM rev CROSS JOIN acc CROSS JOIN exc;