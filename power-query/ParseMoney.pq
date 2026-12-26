// Reject incomplete monetary strings. Preserve missing amounts as null.
(value as nullable text, maxDigits as number) as nullable number =>
let
    parts = if value = null then {} else Text.Split(value, "."),
    result =
        if List.Count(parts) <> 2 then null
        else
            let
                whole = parts{0},
                fraction = parts{1},
                valid =
                    Text.Length(whole) >= 1
                    and Text.Length(whole) <= maxDigits
                    and Text.Select(whole, {"0".."9"}) = whole
                    and Text.Length(fraction) = 2
                    and Text.Select(fraction, {"0".."9"}) = fraction
            in
                if valid then Currency.From(value, "en-GB")
                else null
in
    result
