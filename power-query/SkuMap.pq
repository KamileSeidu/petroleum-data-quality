// Map only explicitly approved product aliases.
let
    Source = Csv.Document(File.Contents(RawFolder & "sku_map.csv"),[Delimiter=",", Columns=2, Encoding=1252, QuoteStyle=QuoteStyle.None]),
    #"Promoted Headers" = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    #"Changed Type" = Table.TransformColumnTypes(#"Promoted Headers",{{"input_code", type text}, {"product_id", type text}})
in
    #"Changed Type"
