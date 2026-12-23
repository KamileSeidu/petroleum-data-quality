# Which fuel sales can the reporting team trust?

Eight fictional Ghanaian stations sent a year's worth of shift totals. The sales team needs one clean record per station, product, day and shift. The controls team needs an explanation for every row it sets aside. The data models a fictional scenario in 2025. It contains no records from any employer.

## Start with the supplied inputs

1. In Excel, create a blank Power Query, name it `RawSales`, paste [the M query](power-query/RawSales.pq) into Advanced Editor and change the sample file path. Its last steps add candidate fields while preserving the original text. The input file is `inputs/raw/sales_raw.csv`. Keep all 23,600 rows, including blanks and repeated sale IDs.
2. In MySQL Workbench, use a new, empty practice schema. Check the server with `SELECT VERSION();`. The supplied views target MySQL 8.0 or newer. If you have permission, run `CREATE DATABASE portfolio_fuel_2025;` once, then run `USE portfolio_fuel_2025;` in each editor tab. If the name already exists, choose an unused name. Confirm the selection with `SELECT DATABASE();`.
3. Open and run [the input script](inputs/mysql/01_inputs.sql) once in that schema. It creates eight tables and inserts the same data as the CSV files. No import wizard, local file permissions or credentials in scripts are needed. On error, stop and inspect the message. Use a fresh schema for a new run.
4. Review [the classification logic](sql/02_review.sql) and run it once. Run [the controls](sql/03_controls.sql) and [the stock query](sql/04_inventory.sql) as often as needed. Export the final result set from the controls as a comma-delimited UTF-8 file with headers in `local/review.csv`. Create the local folder if needed.
5. In this folder, run `node scripts/check-export.mjs local/review.csv`. It compares the four exported fields to the hidden test labels by source row. It also detects repeated and missing rows. A correct result has zero mismatches and zero missing rows. The checker accepts this specific simple CSV format with optional double quotes.
6. Finish the Excel review in [the workbook brief](EXCEL.md). Save a redacted screenshot and an analysis of one exception before publishing.

## Reference controls for the supplied run

| Classification | Rows | Treatment |
| --- | ---: | --- |
| Retain | 22,700 | Keep unchanged |
| Normalise | 320 | Standardise 200 product aliases and 120 unit suffixes |
| Hold | 340 | Request correction from the record owner |
| Exclude | 240 | Exclude the later duplicate copy, retain its audit record |
| **All input rows** | **23,600** | **Every source row has one disposition** |

The 23,020 accepted records total 8,508,839 litres, GHS 119,161,043.85 revenue and GHS 110,883,685.57 modelled product cost. These are test expectations for the seeded dataset. Held records are excluded. The 340 held rows include 80 invalid dates, 60 missing and 60 unknown station codes, 60 amounts that fail multiplication, 40 blank amounts and 40 zero volumes.

## Assumptions and limitations

- One source row can have only one seeded defect. The rule order records one primary reason. Real inputs can have several simultaneous defects.
- All duplicated sale IDs in this exercise repeat an identical original, apart from source row. The earliest source row wins. If any copy conflicts with the original, review the whole group before reusing this rule elsewhere.
- A missing amount stays on hold. A calculated amount can guide a follow-up but cannot replace a reported amount without evidence.
- Physical closing stock includes sales still awaiting validation. The inventory residual combines unresolved sales and any simulated stock adjustments. It does not establish theft, leakage or financial loss.
- Geographic patterns, price changes, cost assumptions and delays were programmed. Any resulting trend describes the simulation only.

## Reproduce and verify

The inputs are already supplied. To create a fresh copy run `node scripts/generate.mjs regenerated` in this folder. The generator uses seed 22122026, only Node's standard library and a new output directory. Existing output directories are protected. The first eight CSVs in `inputs/raw/` are the analytical inputs. The SQL script loads exactly those sources. Keep `inputs/checks/` separate until testing. No check file is an analysis input.

The [data dictionary](DATA_DICTIONARY.md) defines the keys, units and controls. Independent checks verified the classifications in a compatible SQL test engine. Record your own MySQL and desktop Excel results before treating this as completed portfolio work.
