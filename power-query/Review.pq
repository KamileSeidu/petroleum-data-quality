// Retain all rows through left joins. Assign one primary reason in precedence order.
let
    Source = RawSales,
    #"Added Custom" = Table.AddColumn(Source, "station_key", each if [station_raw] = null then ""
else Text.Trim([station_raw])),
    #"Added Custom1" = Table.AddColumn(#"Added Custom", "product_key", each if [product_raw] = null then ""
else Text.Upper(Text.Trim([product_raw]))),
    #"Added Custom2" = Table.AddColumn(#"Added Custom1", "litres_token", each let
    token = if [litres_raw] = null then ""
            else Text.Trim([litres_raw])
in
    if Text.EndsWith(token, " L")
    then Text.Start(token, Text.Length(token) - 2)
    else token),
    #"Added Custom3" = Table.AddColumn(#"Added Custom2", "litres", each if Text.Length([litres_token]) > 0
   and Text.Length([litres_token]) <= 7
   and Text.Select([litres_token], {"0".."9"}) = [litres_token]
then Number.FromText([litres_token], "en-GB")
else null),
    #"Changed Type" = Table.TransformColumnTypes(#"Added Custom3",{{"litres", Int64.Type}}),
    #"Added Custom4" = Table.AddColumn(#"Changed Type", "price_paid", each ParseMoney([price_ghs], 7)),
    #"Added Custom5" = Table.AddColumn(#"Added Custom4", "amount_ghs", each ParseMoney([amount_raw], 10)),
    #"Changed Type1" = Table.TransformColumnTypes(#"Added Custom5",{{"price_paid", type number}, {"amount_ghs", type number}}),
    #"Merged Queries" = Table.NestedJoin(#"Changed Type1", {"sale_id"}, FirstOccurrences, {"sale_id"}, "FirstOccurrences", JoinKind.LeftOuter),
    #"Expanded FirstOccurrences" = Table.ExpandTableColumn(#"Merged Queries", "FirstOccurrences", {"first_row"}, {"first_row"}),
    #"Merged Queries1" = Table.NestedJoin(#"Expanded FirstOccurrences", {"station_key"}, Stations, {"station_id"}, "Stations", JoinKind.LeftOuter),
    #"Expanded Stations" = Table.ExpandTableColumn(#"Merged Queries1", "Stations", {"station_id"}, {"station_id"}),
    #"Merged Queries2" = Table.NestedJoin(#"Expanded Stations", {"product_key"}, SkuMap, {"input_code"}, "SkuMap", JoinKind.LeftOuter),
    #"Expanded SkuMap" = Table.ExpandTableColumn(#"Merged Queries2", "SkuMap", {"product_id"}, {"product_id"}),
    #"Merged Queries3" = Table.NestedJoin(#"Expanded SkuMap", {"sold_on"}, Calendar, {"sale_day"}, "Calendar", JoinKind.LeftOuter),
    #"Expanded Calendar" = Table.ExpandTableColumn(#"Merged Queries3", "Calendar", {"month_id"}, {"month_id"}),
    #"Merged Queries4" = Table.NestedJoin(#"Expanded Calendar", {"month_id", "product_id"}, Rates, {"month_id", "product_id"}, "Rates", JoinKind.LeftOuter),
    #"Expanded Rates" = Table.ExpandTableColumn(#"Merged Queries4", "Rates", {"unit_price_ghs", "unit_cost_ghs"}, {"unit_price_ghs", "unit_cost_ghs"}),
    #"Added Custom6" = Table.AddColumn(#"Expanded Rates", "expected_amount", each if [litres] = null or [price_paid] = null then null
else Number.Round(
    [litres] * [price_paid],
    2,
    RoundingMode.AwayFromZero
)),
    #"Changed Type2" = Table.TransformColumnTypes(#"Added Custom6",{{"expected_amount", type number}}),
    #"Added Custom7" = Table.AddColumn(#"Changed Type2", "amount_differenceCustom", each if [amount_ghs] = null or [expected_amount] = null then null
else [amount_ghs] - [expected_amount]),
    #"Added Custom8" = Table.AddColumn(#"Added Custom7", "reason", each if [source_row] > [first_row] then "DUPLICATE"

else if [month_id] = null then "BAD_DATE"

else if [station_key] = "" then "MISSING_STATION"

else if [station_id] = null then "UNKNOWN_STATION"

else if [product_id] = null then "UNKNOWN_PRODUCT"

else if [litres] = null or [litres] <= 0 then "BAD_VOLUME"

else if [amount_raw] = null or Text.Trim([amount_raw]) = ""
then "BLANK_AMOUNT"

else if [price_paid] = null
    or [unit_price_ghs] = null
    or [price_paid] <> [unit_price_ghs]
then "BAD_PRICE"

else if [amount_ghs] = null
    or [amount_ghs] <> [expected_amount]
then "BAD_AMOUNT"

else if [product_key] <> [product_id] then "ALIAS"

else if Text.Trim([litres_raw]) <> [litres_token] then "UNIT"

else "CLEAN"),
    #"Renamed Columns" = Table.RenameColumns(#"Added Custom8",{{"amount_differenceCustom", "amount_difference"}}),
    #"Added Custom9" = Table.AddColumn(#"Renamed Columns", "disposition", each if [reason] = "CLEAN" then "RETAIN"

else if List.Contains({"ALIAS", "UNIT"}, [reason])
then "NORMALISE"

else if [reason] = "DUPLICATE" then "EXCLUDE"

else "HOLD"),
    #"Changed Type3" = Table.TransformColumnTypes(#"Added Custom9",{{"amount_difference", Currency.Type}, {"expected_amount", Currency.Type}, {"amount_ghs", Currency.Type}, {"price_paid", Currency.Type}, {"unit_price_ghs", Currency.Type}, {"unit_cost_ghs", Currency.Type}}),
    #"Added Custom10" = Table.AddColumn(#"Changed Type3", "action", each if [reason] = "CLEAN" then "No action required"

else if [reason] = "ALIAS" then "Apply approved product code"

else if [reason] = "UNIT" then "Standardise volume to litres"

else if [reason] = "DUPLICATE" then "Exclude repeated import"

else if [reason] = "BAD_DATE" then "Confirm original sales date"

else if [reason] = "MISSING_STATION" then "Request station identifier"

else if [reason] = "UNKNOWN_STATION" then "Verify station identifier"

else if [reason] = "UNKNOWN_PRODUCT" then "Confirm product classification"

else if [reason] = "BAD_VOLUME" then "Verify recorded sales volume"

else if [reason] = "BLANK_AMOUNT" then "Request missing sales amount"

else if [reason] = "BAD_PRICE" then "Verify approved selling price"

else if [reason] = "BAD_AMOUNT" then "Reconcile recorded sales amount"

else "Investigate")
in
    #"Added Custom10"
