USE petroleum_data_quality;

-- Trace the same five source records shown in Lesson 4.1, Grid C.
SELECT source_row, sale_id, reason, disposition, expected_amount,
       amount_ghs, amount_difference
FROM v_sales_review
WHERE source_row IN (45,123,197,216,257)
ORDER BY source_row;

-- Preserve this exact column order for the project checker.
SELECT source_row, sale_id, reason, disposition
FROM v_sales_review
ORDER BY source_row
LIMIT 23600;