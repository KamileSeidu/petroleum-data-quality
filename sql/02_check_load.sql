USE petroleum_data_quality;

-- Exact row counts expose partial loads and prevent accidental repeat imports.
SELECT 'stations' AS table_name, COUNT(*) AS loaded_rows, 8 AS expected_rows FROM stations
UNION ALL SELECT 'sku_map', COUNT(*), 4 FROM sku_map
UNION ALL SELECT 'calendar', COUNT(*), 365 FROM calendar
UNION ALL SELECT 'rates', COUNT(*), 24 FROM rates
UNION ALL SELECT 'raw_sales', COUNT(*), 23600 FROM raw_sales;