// Keep raw text unchanged. The source row is a stable audit key.
let
    Source = Csv.Document(File.Contents(RawFolder & "sales_raw.csv"),[Delimiter=",", Columns=8, Encoding=1252, QuoteStyle=QuoteStyle.None]),
    #"Promoted Headers" = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    #"Changed Type" = Table.TransformColumnTypes(#"Promoted Headers",{{"source_row", Int64.Type}})
in
    #"Changed Type"
