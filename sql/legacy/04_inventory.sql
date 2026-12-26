-- Aggregate sales and receipts separately before joining them to month-end counts.
-- A nonzero difference can come from held sales. Investigate before assigning a cause.
WITH sold AS (
  SELECT month_id,station_id,product_id,SUM(litres) AS accepted_litres
  FROM v_sales_accepted GROUP BY month_id,station_id,product_id
), receipts AS (
  SELECT SUBSTR(received_on,1,7) AS month_id,station_id,product_id,SUM(received_litres) AS received_litres
  FROM deliveries GROUP BY SUBSTR(received_on,1,7),station_id,product_id
)
SELECT i.month_id,i.station_id,i.product_id,i.opening_litres,
       COALESCE(r.received_litres,0) AS received_litres,s.accepted_litres,i.closing_litres,
       i.closing_litres-(i.opening_litres+COALESCE(r.received_litres,0)-s.accepted_litres) AS residual_litres
FROM inventory i
LEFT JOIN sold s USING(month_id,station_id,product_id)
LEFT JOIN receipts r USING(month_id,station_id,product_id)
ORDER BY i.month_id,i.station_id,i.product_id;
