# Which fuel sales can we trust?

**Kamile Seidu · Excel, Power Query and MySQL · Ghana, 2025 · Synthetic data**

I reviewed 23,600 shift records from eight simulated fuel stations. I would include **23,020 records (97.54%)** in the annual sales report, return **340** to the stations for verification and exclude **240** duplicate copies. The biggest source of uncertainty was invalid dates, which affected 80 shifts.

[![Excel dashboard showing 23,020 accepted records, 340 held for investigation, 240 duplicate copies and 14 passing sales checks](evidence/dashboard.webp)](evidence/dashboard.webp)

[Open the full Excel dashboard](evidence/dashboard.webp) · [Check the evidence](evidence/validation.md) · [Rebuild in Excel](EXCEL.md) · [Reproduce in MySQL](docs/mysql.md)

## What enters the report?

| Decision | Records | Treatment |
|---|---:|---|
| Retain | 22,700 | Include the original values. |
| Normalise | 320 | Resolve 200 approved product aliases and 120 volume suffixes, then include the records. |
| Hold | 340 | Request source evidence before recognising the sale. |
| Exclude | 240 | Keep the later copies in the audit trail so every input line is accounted for. |

Of the 900 flagged records, 320 could be corrected using known rules. That leaves 580 exceptions outside reported revenue.

| Accepted sales | 2025 result |
|---|---:|
| Volume | 8,508,839 L |
| Revenue | GHS 119,161,043.85 |
| Modelled product cost | GHS 110,883,685.57 |
| Gross profit | GHS 8,277,358.28 |

## Three decisions from the audit

| Source row | What I found | Reporting decision |
|---|---|---|
| 277 | The label ` petrol ` maps to PMS after trimming and capitalisation. | Keep 307 L and GHS 4,144.50. |
| 9,069 and 23,361 | Both copies of TX009069 report 121 L and GHS 1,651.65. | Count the first once and exclude the repeated import. |
| 197 | 216 L at GHS 13.50 gives GHS 2,916.00. The ticket reports GHS 2,928.50. | Hold the sale and verify the GHS 12.50 difference against the original ticket. |

The duplicate rule applies to this single batch of identical reimports. Conflicting copies would require a separate investigation.

## Where I would investigate first

All 14 sales controls passed. Physical inventory still ended **130,687 L below the balance implied by accepted sales**. Of 192 station, product and month combinations, 166 were below expectation and 26 balanced.

December diesel at S01 in Tema had the largest difference. Staff counted 25,978 L against 30,794 L expected. I would check two held shift tickets and the pump readings first. If both volumes were confirmed, they would explain 1,929 L of the 4,816 L difference. The remaining 2,887 L would still require investigation.

This is a simulated case. Held transactions and stock adjustments can affect the residual. The result cannot establish theft, leakage or a financial loss.

## How to inspect the work

- [Data dictionary](DATA_DICTIONARY.md) covers the fields, keys and assumptions. Each sale is a shift summary.
- [Power Query](power-query/) contains the 13 workbook queries and functions, adapted to use one local folder parameter. The connected workbook stays private.
- [MySQL sales rules](sql/04_sales_validation.sql) and [inventory reconciliation](sql/07_stock_reconciliation.sql) implement the checks against the source data.
- [Row checker](scripts/check-export.mjs) compares the four audit fields with the fixed simulation labels. Financial amounts are verified separately.
