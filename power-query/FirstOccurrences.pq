// Choose the earliest input row in this single batch of identical reimports.
let
    Source = RawSales,
    #"Grouped Rows" = Table.Group(Source, {"sale_id"}, {{"first_row", each List.Min([source_row]), type nullable number}})
in
    #"Grouped Rows"
