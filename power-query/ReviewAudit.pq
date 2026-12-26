// Keep the column order used by the independent row checker.
let
    Source = Review,
    #"Removed Other Columns" = Table.SelectColumns(Source,{"source_row", "sale_id", "reason", "disposition"})
in
    #"Removed Other Columns"
