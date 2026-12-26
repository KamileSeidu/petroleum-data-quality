// Count repeated identifiers without removing any sales rows.
let
    Source = Csv.Document(File.Contents(RawFolder & "sales_raw.csv"),[Delimiter=",", Columns=8, Encoding=1252, QuoteStyle=QuoteStyle.None]),
    #"Promoted Headers" = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    #"Grouped Rows" = Table.Group(#"Promoted Headers", {"sale_id"}, {{"RecordCount", each Table.RowCount(_), Int64.Type}}),
    #"Filtered Rows" = Table.SelectRows(#"Grouped Rows", each [RecordCount] > 1)
in
    #"Filtered Rows"
