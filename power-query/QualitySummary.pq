// Count each source row under its primary reason and disposition.
let
    Source = Review,
    #"Grouped Rows" = Table.Group(Source, {"disposition", "reason"}, {{"RowCount", each Table.RowCount(_), Int64.Type}})
in
    #"Grouped Rows"
