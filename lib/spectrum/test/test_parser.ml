(* Comprehensive tests for Parser module *)
open Alcotest
open Spectrum.Parser

(* Test helpers *)

let pp_color_def ppf = function
  | NamedBasicColor c -> Format.fprintf ppf "NamedBasicColor(%d)" (Basic.to_code c)
  | Named256Color c -> Format.fprintf ppf "Named256Color(%d)" (Xterm256.to_code c)
  | RgbColor c ->
    let x = rgba_of_color c in
    Format.fprintf ppf "RgbColor(%d,%d,%d)" x.r x.g x.b

let color_def = testable pp_color_def ( = )

let token = testable (fun ppf -> function
    | Foreground c -> Format.fprintf ppf "Foreground %a" pp_color_def c
    | Background c -> Format.fprintf ppf "Background %a" pp_color_def c
    | Control s -> Format.fprintf ppf "Control %d" (Style.to_code s)
  ) ( = )

let compound = testable (fun ppf c ->
    let flags = [
      "bold", c.bold; "dim", c.dim; "italic", c.italic;
      "underline", c.underline; "blink", c.blink; "rapid_blink", c.rapid_blink;
      "inverse", c.inverse; "hidden", c.hidden; "strikethru", c.strikethru;
      "overline", c.overline;
    ] in
    let pp_opt ppf = function
      | None -> Format.pp_print_string ppf "None"
      | Some d -> pp_color_def ppf d
    in
    Format.fprintf ppf "{%s; fg=%a; bg=%a}"
      (String.concat "," (List.filter_map (fun (n, b) -> if b then Some n else None) flags))
      pp_opt c.fg_color pp_opt c.bg_color
  ) ( = )

let no_styles = {
  bold = false; dim = false; italic = false; underline = false; blink = false;
  rapid_blink = false; inverse = false; hidden = false; strikethru = false;
  overline = false; fg_color = None; bg_color = None;
}

(* An RgbColor as its 0-255 components *)
let rgb_of = function
  | RgbColor c -> let x = rgba_of_color c in Some (x.r, x.g, x.b)
  | NamedBasicColor _ | Named256Color _ -> None

let check_rgb msg expected def =
  check (option (triple int int int)) msg (Some expected) (rgb_of def)

(* ===== Style Module Tests ===== *)

let test_style_valid_names () =
  let code name = Style.to_code (Style.of_string name) in
  check int "bold" 1 (code "bold");
  check int "dim" 2 (code "dim");
  check int "italic" 3 (code "italic");
  check int "underline" 4 (code "underline");
  check int "blink" 5 (code "blink");
  check int "rapid-blink" 6 (code "rapid-blink");
  check int "inverse" 7 (code "inverse");
  check int "hidden" 8 (code "hidden");
  check int "strikethru" 9 (code "strikethru");
  check int "overline" 53 (code "overline")

let test_style_invalid_names () =
  check_raises "unknown style"
    (InvalidStyleName "unknown")
    (fun () -> ignore (Style.of_string "unknown"));

  check_raises "empty string"
    (InvalidStyleName "")
    (fun () -> ignore (Style.of_string ""))

let test_style_case_insensitive () =
  (* Style names are case-insensitive *)
  let code name = Style.to_code (Style.of_string name) in
  check int "Bold (title case) -> Bold" 1 (code "Bold");
  check int "BOLD (all caps) -> Bold" 1 (code "BOLD");
  check int "UnDeRlInE (mixed) -> Underline" 4 (code "UnDeRlInE")

let test_style_to_code () =
  check int "Bold -> 1" 1 (Style.to_code Bold);
  check int "Dim -> 2" 2 (Style.to_code Dim);
  check int "Italic -> 3" 3 (Style.to_code Italic);
  check int "Underline -> 4" 4 (Style.to_code Underline);
  check int "Blink -> 5" 5 (Style.to_code Blink);
  check int "RapidBlink -> 6" 6 (Style.to_code RapidBlink);
  check int "Inverse -> 7" 7 (Style.to_code Inverse);
  check int "Hidden -> 8" 8 (Style.to_code Hidden);
  check int "Strikethru -> 9" 9 (Style.to_code Strikethru);
  check int "Overline -> 53" 53 (Style.to_code Overline)

(* ===== Color Parsing Tests ===== *)

let test_from_name_valid () =
  (* Test xterm256 colors *)
  let code256 = function Named256Color c -> Some (Xterm256.to_code c) | _ -> None in
  check (option int) "red is xterm256 code 9" (Some 9) (code256 (from_name "red"));
  check (option int) "dark-olive-green-1a is xterm256 code 191" (Some 191)
    (code256 (from_name "dark-olive-green-1a"));
  (* Basic names fall back to the Basic palette *)
  let code16 = function NamedBasicColor c -> Some (Basic.to_code c) | _ -> None in
  check (option int) "basic-red is basic code 31" (Some 31) (code16 (from_name "basic-red"))

let test_from_name_invalid () =
  check_raises "invalid color name"
    (Spectrum_palettes.Terminal.InvalidColorName "notacolor")
    (fun () -> ignore (from_name "notacolor"))

let test_from_hex_valid () =
  (* Short form #RGB *)
  check_rgb "#fc9" (255, 204, 153) (from_hex "#fc9");
  (* Long form #RRGGBB *)
  check_rgb "#f0c090" (240, 192, 144) (from_hex "#f0c090");
  (* Case insensitive *)
  check_rgb "#FC9 (uppercase)" (255, 204, 153) (from_hex "#FC9");
  check_rgb "#F0C090 (uppercase)" (240, 192, 144) (from_hex "#F0C090")

let test_from_hex_invalid () =
  check_raises "invalid hex: too short"
    (InvalidHexColor "#ab")
    (fun () -> ignore (from_hex "#ab"));

  check_raises "invalid hex: non-hex chars"
    (InvalidHexColor "#xyz")
    (fun () -> ignore (from_hex "#xyz"))

let test_from_rgb_valid () =
  (* Valid boundary values *)
  check_rgb "black (0,0,0)" (0, 0, 0) (from_rgb "0" "0" "0");
  check_rgb "white (255,255,255)" (255, 255, 255) (from_rgb "255" "255" "255");
  check_rgb "red (255,0,0)" (255, 0, 0) (from_rgb "255" "0" "0");
  check_rgb "gray (128,128,128)" (128, 128, 128) (from_rgb "128" "128" "128")

let test_from_rgb_invalid () =
  check_raises "out of range: 256"
    (InvalidRgbColor "256")
    (fun () -> ignore (from_rgb "256" "0" "0"));

  check_raises "out of range: 300"
    (InvalidRgbColor "300")
    (fun () -> ignore (from_rgb "0" "300" "0"));

  check_raises "negative: -1"
    (InvalidRgbColor "-1")
    (fun () -> ignore (from_rgb "-1" "0" "0"));

  check_raises "negative: -50 (green)"
    (InvalidRgbColor "-50")
    (fun () -> ignore (from_rgb "0" "-50" "0"));

  check_raises "negative: -255 (blue)"
    (InvalidRgbColor "-255")
    (fun () -> ignore (from_rgb "0" "0" "-255"))

let test_from_hsl_valid () =
  (* Valid HSL *)
  check_rgb "red HSL (0,100,50)" (255, 0, 0) (from_hsl "0" "100" "50");
  check_rgb "hue 75" (191, 255, 0) (from_hsl "75" "100" "50");
  (* Hue wraparound (> 360) *)
  check_rgb "hue wraparound (435 = 75)" (191, 255, 0) (from_hsl "435" "100" "50");
  (* Negative hue (-285 = 75) *)
  check_rgb "negative hue (-285 = 75)" (191, 255, 0) (from_hsl "-285" "100" "50");
  (* Boundary saturation/lightness *)
  check_rgb "black HSL (0,0,0)" (0, 0, 0) (from_hsl "0" "0" "0");
  check_rgb "white HSL (0,0,100)" (255, 255, 255) (from_hsl "0" "0" "100")

let test_from_hsl_invalid () =
  check_raises "saturation > 100"
    (InvalidPercentage "101")
    (fun () -> ignore (from_hsl "0" "101" "50"));

  check_raises "lightness > 100"
    (InvalidPercentage "150")
    (fun () -> ignore (from_hsl "0" "50" "150"));

  check_raises "negative saturation"
    (InvalidPercentage "-1")
    (fun () -> ignore (from_hsl "0" "-1" "50"));

  check_raises "negative lightness"
    (InvalidPercentage "-10")
    (fun () -> ignore (from_hsl "0" "50" "-10"))

(* ===== Qualified Color Tests ===== *)

let test_qualified_none () =
  let color = from_hex "#fc9" in
  check token "None -> Foreground" (Foreground color) (qualified None color)

let test_qualified_fg () =
  let color = from_hex "#fc9" in
  check token "fg -> Foreground" (Foreground color) (qualified (Some "fg") color)

let test_qualified_bg () =
  let color = from_hex "#fc9" in
  check token "bg -> Background" (Background color) (qualified (Some "bg") color)

let test_qualified_invalid () =
  let color = from_hex "#fc9" in
  check_raises "invalid qualifier"
    (InvalidQualifier "invalid")
    (fun () -> ignore (qualified (Some "invalid") color))

(* ===== Token Aggregation Tests ===== *)

let test_compound_empty () =
  check compound "nothing set" no_styles (compound_of_tokens [])

let test_compound_single_control () =
  check compound "bold set" { no_styles with bold = true }
    (compound_of_tokens [Control Bold])

let test_compound_multiple_controls () =
  check compound "bold, underline and italic set"
    { no_styles with bold = true; underline = true; italic = true }
    (compound_of_tokens [Control Bold; Control Underline; Control Italic])

let test_compound_duplicate_controls () =
  (* Multiple same control - still just sets flag once *)
  check compound "bold set" { no_styles with bold = true }
    (compound_of_tokens [Control Bold; Control Bold; Control Bold])

let test_compound_foreground_color () =
  let color = from_hex "#fc9" in
  check compound "fg color set" { no_styles with fg_color = Some color }
    (compound_of_tokens [Foreground color])

let test_compound_background_color () =
  let color = from_hex "#fc9" in
  check compound "bg color set" { no_styles with bg_color = Some color }
    (compound_of_tokens [Background color])

let test_compound_both_colors () =
  let fg_color = from_hex "#fc9" in
  let bg_color = from_hex "#f0c090" in
  check compound "both colors set"
    { no_styles with fg_color = Some fg_color; bg_color = Some bg_color }
    (compound_of_tokens [Foreground fg_color; Background bg_color])

let test_compound_multiple_fg_colors_last_wins () =
  let color1 = from_hex "#fc9" in
  let color2 = from_hex "#f0c090" in
  let result = compound_of_tokens [Foreground color1; Foreground color2] in
  check (option color_def) "last fg color wins" (Some color2) result.fg_color

let test_compound_mixed_tokens () =
  let fg_color = from_hex "#fc9" in
  let bg_color = from_hex "#f0c090" in
  let result = compound_of_tokens [
      Control Bold;
      Foreground fg_color;
      Control Underline;
      Background bg_color;
      Control Italic;
    ] in
  check compound "styles and colors set"
    { no_styles with
      bold = true; underline = true; italic = true;
      fg_color = Some fg_color; bg_color = Some bg_color }
    result

(* ===== RGBA Conversion Tests ===== *)

let test_rgba_of_color () =
  (* Test with red *)
  let red = Color.Rgb.(v 255 0 0 |> to_gg) in
  let rgba = rgba_of_color red in
  check int "red.r = 255" 255 rgba.r;
  check int "red.g = 0" 0 rgba.g;
  check int "red.b = 0" 0 rgba.b;

  (* Test with green *)
  let green = Color.Rgb.(v 0 255 0 |> to_gg) in
  let rgba = rgba_of_color green in
  check int "green.r = 0" 0 rgba.r;
  check int "green.g = 255" 255 rgba.g;
  check int "green.b = 0" 0 rgba.b;

  (* Test with blue *)
  let blue = Color.Rgb.(v 0 0 255 |> to_gg) in
  let rgba = rgba_of_color blue in
  check int "blue.r = 0" 0 rgba.r;
  check int "blue.g = 0" 0 rgba.g;
  check int "blue.b = 255" 255 rgba.b;

  (* Test with gray *)
  let gray = Color.Rgb.(v 128 128 128 |> to_gg) in
  let rgba = rgba_of_color gray in
  check int "gray.r = 128" 128 rgba.r;
  check int "gray.g = 128" 128 rgba.g;
  check int "gray.b = 128" 128 rgba.b

(* ===== Test Suite ===== *)

let () =
  Test_runner.run "Parser" ~junit_filename:"junit-parser.xml" [
    "Style - Valid names", [
      test_case "all valid style names" `Quick test_style_valid_names;
    ];
    "Style - Invalid names", [
      test_case "unknown and empty names" `Quick test_style_invalid_names;
      test_case "case insensitivity" `Quick test_style_case_insensitive;
    ];
    "Style - Code mapping", [
      test_case "all styles to codes 1-9" `Quick test_style_to_code;
    ];
    "Colors - Named", [
      test_case "valid xterm256 color names" `Quick test_from_name_valid;
      test_case "invalid color name" `Quick test_from_name_invalid;
    ];
    "Colors - Hex", [
      test_case "valid hex formats" `Quick test_from_hex_valid;
      test_case "invalid hex formats" `Quick test_from_hex_invalid;
    ];
    "Colors - RGB", [
      test_case "valid RGB values" `Quick test_from_rgb_valid;
      test_case "out of range RGB values" `Quick test_from_rgb_invalid;
    ];
    "Colors - HSL", [
      test_case "valid HSL values" `Quick test_from_hsl_valid;
      test_case "out of range HSL values" `Quick test_from_hsl_invalid;
    ];
    "Qualified colors", [
      test_case "None qualifier -> Foreground" `Quick test_qualified_none;
      test_case "fg qualifier" `Quick test_qualified_fg;
      test_case "bg qualifier" `Quick test_qualified_bg;
      test_case "invalid qualifier" `Quick test_qualified_invalid;
    ];
    "Token aggregation - Empty/Single", [
      test_case "empty token list" `Quick test_compound_empty;
      test_case "single control" `Quick test_compound_single_control;
    ];
    "Token aggregation - Controls", [
      test_case "multiple different controls" `Quick test_compound_multiple_controls;
      test_case "duplicate controls" `Quick test_compound_duplicate_controls;
    ];
    "Token aggregation - Colors", [
      test_case "foreground color" `Quick test_compound_foreground_color;
      test_case "background color" `Quick test_compound_background_color;
      test_case "both colors" `Quick test_compound_both_colors;
      test_case "multiple fg colors (last wins)" `Quick test_compound_multiple_fg_colors_last_wins;
    ];
    "Token aggregation - Mixed", [
      test_case "mixed controls and colors" `Quick test_compound_mixed_tokens;
    ];
    "RGBA conversion", [
      test_case "color to rgba" `Quick test_rgba_of_color;
    ];
  ]
