# Petroleum data dictionary

The model represents a synthetic calendar year ending 31 December 2025. All prices in Ghana cedis are fictitious. Quantities are whole litres. A sale is a shift summary, so record counts cannot measure the number of motorists.

| Source | Grain and key | Meaning and use |
| --- | --- | --- |
| sales_raw | One input line per source_row | sale_id identifies the shift total and can repeat on import. sold_on is the date text. station_raw and product_raw contain the submitted codes. litres_raw, price_ghs and amount_raw retain the reported volume, selling price per litre and shift revenue as text. |
| calendar | sale_day | Valid ISO dates and month_id in YYYY-MM. Validate against this table before parsing a date. |
| stations | station_id | Station code, town and area_name for the eight simulated locations. |
| sku_map | input_code | Map a trimmed, uppercase input to PMS for petrol and AGO for diesel. |
| rates | month_id and product_id | Monthly unit_price_ghs and unit_cost_ghs per litre. Both prices are fixed within a product month. |
| inventory | month_id, station_id and product_id | opening_litres and closing_litres are physical counts. Opening equals the previous closing count for each station and product. |
| deliveries | delivery_id | Compare promised_on with received_on. Count receipts by received_on. sent_litres and received_litres represent dispatch and actual receipt. |
| targets | month_id, station_id and product_id | target_litres is a simulated monthly volume goal. Join only after summarising sales to that same level. |

## Derived views

- `v_sale_tokens` assigns copy order and removes an exact space-plus-L suffix from numeric volume strings.
- `v_sale_fields` resolves approved values using the calendar and lookup tables. Blank and malformed numeric fields remain unavailable.
- `v_sale_reasons` selects a primary reason. An invalid date cannot silently become a valid date in a different month.
- `v_sales_review` retains every source row alongside its reason and disposition. Export its four audit fields for checking.
- `v_sales_accepted` contains one row per eligible sale, including standardised fields, amount and cost.
- `v_sales_exceptions` preserves every held and excluded input for review.

## Controls

Use a two-decimal GHS comparison of recorded amount and litres multiplied by price. For each stock group, compute closing count less opening count less receipts plus accepted litres. Count how many groups remain unresolved before attributing differences. Never combine stock counts over time by summing monthly snapshots.

The check files record the seeded exceptions and the adjustment added to each month's physical stock in the generator. The adjustment alone cannot explain the residual after held records are removed.
