// Preserve held and duplicate rows for reconciliation and follow-up.
let
    Source = Review,
    #"Filtered Rows" = Table.SelectRows(Source, each
    List.Contains({"HOLD", "EXCLUDE"}, [disposition])),
    #"Removed Other Columns" = Table.SelectColumns(#"Filtered Rows",{"source_row", "sale_id", "sold_on", "station_raw", "product_raw", "litres_raw", "price_ghs", "amount_raw", "station_key", "product_key", "litres", "price_paid", "amount_ghs", "expected_amount", "amount_difference", "reason", "disposition", "action"})
in
    #"Removed Other Columns"
