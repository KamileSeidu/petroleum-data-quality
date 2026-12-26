// Keep station codes as text so leading zeroes survive.
let
    Source = Csv.Document(File.Contents(RawFolder & "stations.csv"),[Delimiter=",", Columns=3, Encoding=1252, QuoteStyle=QuoteStyle.None]),
    #"Promoted Headers" = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    #"Changed Type" = Table.TransformColumnTypes(#"Promoted Headers",{{"station_id", type text}, {"town", type text}, {"area_name", type text}})
in
    #"Changed Type"
