// Join the unparsed date text to valid calendar days first.
let
    Source = Csv.Document(File.Contents(RawFolder & "calendar.csv"),[Delimiter=",", Columns=2, Encoding=1252, QuoteStyle=QuoteStyle.None]),
    #"Promoted Headers" = Table.PromoteHeaders(Source, [PromoteAllScalars=true])
in
    #"Promoted Headers"
