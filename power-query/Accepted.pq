// Calculate product cost and gross profit only on reportable rows.
let
    Source = Review,
    #"Filtered Rows" = Table.SelectRows(Source, each
    List.Contains({"RETAIN", "NORMALISE"}, [disposition])),
    #"Removed Other Columns" = Table.SelectColumns(#"Filtered Rows",{"source_row", "sale_id", "sold_on", "litres", "price_paid", "amount_ghs", "station_id", "product_id", "month_id", "unit_cost_ghs", "reason", "disposition"}),
    #"Changed Type with Locale" = Table.TransformColumnTypes(#"Removed Other Columns", {{"sold_on", type date}}, "en-GB"),
    #"Added Custom" = Table.AddColumn(#"Changed Type with Locale", "cost_ghs", each Number.Round(
    [litres] * [unit_cost_ghs],
    2,
    RoundingMode.AwayFromZero
)),
    #"Added Custom1" = Table.AddColumn(#"Added Custom", "gross_profit_ghs", each [amount_ghs] - [cost_ghs]),
    #"Changed Type" = Table.TransformColumnTypes(#"Added Custom1",{{"cost_ghs", Currency.Type}, {"gross_profit_ghs", Currency.Type}})
in
    #"Changed Type"
