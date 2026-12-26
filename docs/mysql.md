# Reproduce the MySQL analysis

The recorded run used MySQL 8.0.46 and MySQL Workbench with the 2025 simulation. Use an isolated practice server with a fresh `petroleum_data_quality` schema. The scripts create objects and replace named views. Inspect any existing schema before continuing. The original `inputs/mysql/01_inputs.sql` and `sql/legacy/` implement an earlier workflow with different table names. Skip them for this run.

## Load and verify

1. Run [00_environment.sql](../sql/00_environment.sql) to check the server version and SQL mode. Run [01_create_schema.sql](../sql/01_create_schema.sql) to create the five sales tables. The binary collation keeps identifier comparisons case-sensitive.
2. Run [02_check_load.sql](../sql/02_check_load.sql) to check for existing rows. From the Table Data Import Wizard import the five [source files](../inputs/raw/) below into the existing tables. Use the first row as headers, comma separation and no truncation. Keep dates, litres and amounts in raw_sales as source text. Map blank amounts to empty or NULL values.
3. Repeat the count check. If a load is partial, investigate the rejected rows before continuing. Run [03_verify_import.sql](../sql/03_verify_import.sql) and confirm 23,600 distinct source positions, 23,360 sale IDs, 240 repeated IDs and no missing IDs. The calendar should cover 365 days and every required month and product pair should have a rate.

| File | Table | Rows |
|---|---|---:|
| stations.csv | stations | 8 |
| sku_map.csv | sku_map | 4 |
| calendar.csv | calendar | 365 |
| rates.csv | rates | 24 |
| sales_raw.csv | raw_sales | 23,600 |

## Review and reconcile

- [04_sales_validation.sql](../sql/04_sales_validation.sql) retains raw text and joins lookup values. The first matching rule supplies the primary reason. For example, a zero volume takes precedence over the resulting amount mismatch.
- [05_sales_controls.sql](../sql/05_sales_controls.sql) returns the input coverage, decisions, accepted financial totals and sales reconciliation. Compare all four grids with the [validation results](../evidence/validation.md).
- [06_sales_audit.sql](../sql/06_sales_audit.sql) first shows worked examples. Export its **second** result grid to `local/review_sql.csv`, using UTF-8, commas and headers. Keep all 23,600 rows and check the client row limit. Retain the order source_row, sale_id, reason, disposition.
- [07_stock_reconciliation.sql](../sql/07_stock_reconciliation.sql) supplies deliveries and inventory for the fixed batch. It populates empty tables only. Do not import these two CSVs again. Confirm 495 deliveries, 192 inventory groups, no missing matches and a zero annual bridge gap. Check the largest absolute residuals in the last result grid.

## Check the exports

From the project root, use Node.js to compare each completed export with the fixed simulation labels. The second command uses the export from the [Excel workflow](../EXCEL.md).

```sh
node scripts/check-export.mjs local/review_sql.csv
node scripts/check-export.mjs local/review_excel.csv
```

Each run should report 23,600 tested, zero missing and zero wrong or repeated. The checker covers identifiers and classifications only. Compare amounts, volume, product cost and profit separately against the sales controls.

## Investigate the largest stock gap

This optional read-only query isolates the two amount-related holds for December diesel at S01. The window sum preserves the individual tickets. Read the combined litres once.

```sql
USE petroleum_data_quality;

-- A valid volume on a held shift still requires source confirmation.
WITH leads AS (
    SELECT source_row, sale_id, month_id, station_id, product_id, litres, reason
    FROM v_sales_review
    WHERE disposition = 'HOLD'
      AND reason IN ('BLANK_AMOUNT', 'BAD_AMOUNT')
      AND month_id = '2025-12' AND station_id = 'S01'
      AND product_id = 'AGO' AND litres > 0
)
SELECT l.source_row, l.sale_id, l.reason, l.litres,
       s.residual_l AS recorded_residual_l,
       SUM(l.litres) OVER () AS candidate_l,
       s.residual_l + SUM(l.litres) OVER () AS scenario_residual_l
FROM leads AS l
JOIN v_stock_reconciliation AS s USING (month_id, station_id, product_id)
ORDER BY l.source_row;
```

The sign convention is physical less expected. Accepting confirmed sales would reduce expected stock, so the candidate litres are added to the signed residual in this scenario only.
