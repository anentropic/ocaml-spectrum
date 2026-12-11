(* rounds to nearest, .5 rounds up, -.5 rounds down *)
let int_round n = Float.round n |> int_of_float

let min3 a b c = min a (min b c)
let max3 a b c = max a (max b c)
