# Build the Excel review

The workbook should let an operations supervisor find a failed record, see why it failed and trace it back to the raw import.

## First pass

1. Load the supplied RawSales query as a connection. Reference it as a new query named Review. Load stations, calendar, sku_map and rates from the matching CSVs. Keep keys as text, including month_id.
2. Group by sale_id to find the minimum source_row, then merge that result back into Review. Keep the larger source_row as the duplicate for this controlled exercise. Preserve the raw data.
3. Left join the station and product lookups. Join sold_on to the calendar text key and the resolved month and product to rates. Use fixed decimal currency and an explicit decimal-point locale. Confirm the row count after every merge.
4. Give each row a reason and disposition using the same rule precedence as the SQL. Check blank cells before converting amounts. Append an action for each exception, such as requesting the missing station ticket or confirming the amount.
5. Reference Review twice. Keep RETAIN and NORMALISE in Accepted. Keep HOLD and EXCLUDE in Exceptions. Load both to separate tables. Add a PivotTable with reasons, counts and percentages of source rows.
6. Add a Controls sheet with expected and observed counts, distinct IDs, litres and GHS. Show differences and the export date. Make sure the summary reconciles after Refresh All. Use the MySQL query output for the independent comparison.
7. Export the four fields source_row, sale_id, reason and disposition in that order from Review and check the file with the included Node command. Change one status on a disposable copy and confirm the checker rejects it.

## Case study evidence

Pick one normalised example, one duplicate pair and one unresolved discrepancy. For each, show the raw value, rule, decision and follow-up. Explain why including the held records in sales would weaken the monthly report. Add a workbook screenshot, a short findings note and your actual test output. Check exported workbooks for private paths and data connections before release.
