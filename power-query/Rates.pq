// Use the approved month and product combination for price and unit cost.
let
    Source = Csv.Document(File.Contents(RawFolder & "rates.csv"),[Delimiter=",", Columns=4, Encoding=1252, QuoteStyle=QuoteStyle.None]),
    #"Promoted Headers" = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    #"Changed Type with Locale" = Table.TransformColumnTypes(#"Promoted Headers", {{"unit_price_ghs", type text}}, "en-GB"),
    #"Changed Type" = Table.TransformColumnTypes(#"Changed Type with Locale",{{"unit_price_ghs", type number}}),
    #"Changed Type with Locale1" = Table.TransformColumnTypes(#"Changed Type", {{"unit_cost_ghs", type text}}, "en-GB"),
    #"Changed Type1" = Table.TransformColumnTypes(#"Changed Type with Locale1",{{"unit_cost_ghs", type number}})
in
    #"Changed Type1"
