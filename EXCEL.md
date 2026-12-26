# Rebuild the Excel sales review

Use desktop Excel with Power Query and the UNIQUE function. Start from the [raw CSV files](inputs/raw/). The [dashboard capture](evidence/dashboard.webp) shows the expected layout. The source workbook contains machine-specific connections and stays private.

## Load the review

1. Create a workbook in the ignored `local/excel/` folder. Open Power Query Editor through Data → Get Data → From Other Sources → Blank Query.
2. Select Home → Manage Parameters → New Parameter. Name it `RawFolder`, choose Text, and set its current value to the full local path of this repository's `inputs\raw\` folder **including the final backslash**. The query expressions append each filename to this value.
3. Create a blank query for each name below. Paste the contents of the matching [Power Query file](power-query/) into Advanced Editor. Rename each query before continuing. These expressions preserve the reviewed workbook logic and replace its six absolute file paths with the parameter.
4. Keep the workstation's decimal separator consistent with the decimal points in the rate file. Check that January PMS loads at 13.50 selling price and 12.55 unit cost.

| Creation order | Queries | Purpose |
|---|---|---|
| 1 | RawSales, Stations, Calendar, SkuMap, Rates | Preserve source text and load lookup keys. |
| 2 | ParseMoney, FirstOccurrences, DuplicateIDs | Validate monetary text, find the earliest copy and list IDs with multiple rows. |
| 3 | Review | Keep unmatched records using left joins. Assign the primary reason, disposition and follow-up. |
| 4 | Accepted, Exceptions, QualitySummary, ReviewAudit | Separate reporting, investigation, summary and test outputs. |

Load RawSales, Review, Accepted and Exceptions as Excel tables. In Table Design, use `tblRawSales`, `tblReview`, `tblAccepted` and `tblExceptions` respectively. Load ReviewAudit for export. The lookup queries can be connection-only. ParseMoney is a function. DuplicateIDs should return 240 IDs with a count of two each.

For the quality PivotTable, use tblReview. Place disposition then reason in Rows. Add source_row twice in Values, both summarised by Count. Show the second as % of Grand Total. Include all dispositions.

## Build the 14 sales checks

Create a Controls sheet. Put the metric, expected result, observed formula, difference and status in columns A through E. Expected figures below apply only to this fixed batch. They provide test targets independently of the observed formulas.

| Row | Metric | Expected | Observed formula in C |
|---:|---|---:|---|
| 2 | Raw rows | 23600 | `=ROWS(tblRawSales[source_row])` |
| 3 | Reviewed rows | 23600 | `=ROWS(tblReview[source_row])` |
| 4 | Distinct source rows | 23600 | `=ROWS(UNIQUE(tblReview[source_row]))` |
| 5 | Accepted | 23020 | `=ROWS(tblAccepted[sale_id])` |
| 6 | Distinct accepted IDs | 23020 | `=ROWS(UNIQUE(tblAccepted[sale_id]))` |
| 7 | Exceptions | 580 | `=ROWS(tblExceptions[source_row])` |
| 8 | Volume in litres | 8508839 | `=SUM(tblAccepted[litres])` |
| 9 | Revenue in GHS | 119161043.85 | `=SUM(tblAccepted[amount_ghs])` |
| 10 | Cost in GHS | 110883685.57 | `=SUM(tblAccepted[cost_ghs])` |
| 11 | Gross profit in GHS | 8277358.28 | `=SUM(tblAccepted[gross_profit_ghs])` |
| 15 | Row gap | 0 | `=ROWS(tblReview[source_row])-ROWS(tblAccepted[source_row])-ROWS(tblExceptions[source_row])` |
| 16 | Volume gap | 0 | `=SUM(tblReview[litres])-SUM(tblAccepted[litres])-SUM(tblExceptions[litres])` |
| 17 | Recorded amount gap | 0 | `=ROUND(SUM(tblReview[amount_ghs])-SUM(tblAccepted[amount_ghs])-SUM(tblExceptions[amount_ghs]),2)` |
| 18 | Duplicate copies accepted | 0 | `=ROWS(tblAccepted[sale_id])-ROWS(UNIQUE(tblAccepted[sale_id]))` |

In D2 enter `=ROUND(C2-B2,2)` and in E2 enter `=IF(D2=0,"PASS","CHECK")`. Copy both formulas into rows 3–11 and 15–18, retaining relative references. Reconcile recorded amounts and count blank amounts separately. A blank stays unknown.

## Build the Dashboard sheet

Place the six measures in B6:G6 in this order.

| Cell | Measure | Formula |
|---|---|---|
| B6 | Reviewed | `=Controls!C3` |
| C6 | Accepted | `=Controls!C5` |
| D6 | Acceptance rate | `=IFERROR(C6/B6,0)` |
| E6 | Held | `=COUNTIF(tblReview[disposition],"HOLD")` |
| F6 | Excluded | `=COUNTIF(tblReview[disposition],"EXCLUDE")` |
| G6 | Checks passed | `=COUNTIF(Controls!E2:E11,"PASS")+COUNTIF(Controls!E15:E18,"PASS")` |

Format D6 as 0.00% and G6 as `0" / 14"`. Link B27, D27 and F27 to Controls C8, C9 and C11 respectively. Display currency to two decimal places.

1. Enter BAD_DATE, BAD_AMOUNT, MISSING_STATION, UNKNOWN_STATION, BLANK_AMOUNT and BAD_VOLUME in K3:K8. Put readable labels in J3:J8. In L3 enter `=COUNTIFS(tblReview[reason],K3,tblReview[disposition],"HOLD")` and fill down to L8. Chart J3:J8 and L3:L8 as horizontal bars. The six bars should add to 340.
2. In J12:J14 enter Normalised, Held and Excluded. In K12 enter `=COUNTIF(tblReview[disposition],"NORMALISE")`. Link K13 to E6 and K14 to F6. In K15 enter `=SUM(K12:K14)`. Chart J12:K14 as a doughnut, show category and count and link the centre text box to K15. The three segments total 900.
3. In B30 enter `=IF(AND(G6=14,B6=C6+E6+F6,SUM(L3:L8)=E6),"All source records accounted for | All 14 validation controls passed","Reconciliation requires investigation")`. Apply green formatting to a pass and a contrasting warning format otherwise. Label the source as simulated Ghanaian station data for 2025.
4. Refresh All and let the queries finish. Refresh the PivotTable, check all 14 statuses and save. For the CSV check, copy ReviewAudit to a separate workbook and save that sheet as UTF-8 comma-delimited `local/review_excel.csv`. Follow the [audit checks](docs/mysql.md#check-the-exports). Keep the original workbook in XLSX format.
