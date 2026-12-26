# Sales controls and stock investigation

[Dashboard](dashboard.webp) · [Excel workflow](../EXCEL.md) · [MySQL workflow](../docs/mysql.md)

The dashboard is a capture from the Excel workbook for the simulated 2025 batch. All 14 dashboard checks relate to sales. The stock tests are a separate review.

## Row-level validation

Excel ReviewAudit and the MySQL audit export each passed the supplied [checker](../scripts/check-export.mjs). It compares source row, sale ID, reason and disposition. The reference labels are used for testing only.

| Export | Tested | Missing | Wrong or repeated |
|---|---:|---:|---:|
| Excel ReviewAudit | 23,600 | 0 | 0 |
| MySQL sales review | 23,600 | 0 | 0 |

The following output came from checking the Excel audit rows.

```text
{
  tested: 23600,
  missing: 0,
  wrongOrRepeated: 0,
  firstTenMismatches: []
}
PASS. All source rows and classifications match the fixed synthetic test data.
```

As a negative test, changing the first decision from RETAIN to HOLD in a disposable export produced one mismatch at source row 1. The checker exited with status 1. The original data stayed intact.

## Sales reconciliation

- 23,600 unique source rows contain 23,360 sale IDs. Exactly 240 IDs occur twice.
- 22,700 original records plus 320 normalised records give 23,020 distinct accepted sales.
- 80 invalid dates, 60 incorrect amounts, 60 missing stations, 60 unknown stations, 40 blank amounts and 40 zero volumes explain all 340 holds.
- 23,020 accepted + 340 held + 240 excluded = 23,600 reviewed. Differences in row count, litres and recorded amounts were zero. No duplicate copies entered accepted sales. Forty missing amounts remain unknown.
- Gross profit equals GHS 119,161,043.85 less GHS 110,883,685.57 in modelled product cost, or GHS 8,277,358.28.

## Inventory reconciliation

Aggregate receipts and accepted sales separately by month, station and product before joining inventory. This keeps multiple receipts from multiplying shift totals. Use the first opening and last closing count for the year.

| Annual calculation | Litres |
|---|---:|
| January opening | 317,590 |
| Actual receipts from 495 deliveries | 8,659,189 |
| Accepted sales | 8,508,839 |
| Expected closing balance | 467,940 |
| December physical count | 337,253 |
| Physical less expected | −130,687 |

All 176 month-to-month comparisons were continuous. Monthly residuals sum to the annual residual, leaving a bridge difference of zero. The 811 L difference between dispatch and receipt is already reflected in actual receipts.

### December diesel at S01

Opening stock of 17,794 L plus 105,500 L received less 92,500 L accepted sales gives 30,794 L expected. The physical count of 25,978 L leaves **−4,816 L**.

| Held source row | Reason | Reported volume |
|---|---|---:|
| 22,375 | Blank amount | 1,408 L |
| 22,472 | Incorrect amount | 521 L |

Confirm both tickets with the station before booking any change. If both volumes prove valid, expected closing stock falls to 28,865 L and the residual becomes −2,887 L. This scenario does not change the recorded results.
