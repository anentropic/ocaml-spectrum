(*
  Tests for RGB to ANSI color conversion algorithms.

  Tests verify that RGB colors are correctly quantized to ANSI-256 or ANSI-16
  using the Perceptual algorithm.
*)

open Alcotest
open Spectrum_tools.Convert

(* Test RGB to ANSI-256 conversion with Perceptual algorithm *)
let test_rgb_to_ansi256 () =
  (* Test pure colors *)
  let red = Color.Rgb.(v 255 0 0 |> to_gg) in
  check int "pure red -> ANSI 196" 196 (Perceptual.rgb_to_ansi256 red);

  let green = Color.Rgb.(v 0 255 0 |> to_gg) in
  check int "pure green -> ANSI 46" 46 (Perceptual.rgb_to_ansi256 green);

  let blue = Color.Rgb.(v 0 0 255 |> to_gg) in
  check int "pure blue -> ANSI 21" 21 (Perceptual.rgb_to_ansi256 blue);

  (* Test greys *)
  let black = Color.Rgb.(v 0 0 0 |> to_gg) in
  check int "black -> ANSI 16" 16 (Perceptual.rgb_to_ansi256 black);

  let mid_gray = Color.Rgb.(v 128 128 128 |> to_gg) in
  check int "mid gray -> ANSI 244" 244 (Perceptual.rgb_to_ansi256 mid_gray);

  let white = Color.Rgb.(v 255 255 255 |> to_gg) in
  check int "white -> ANSI 231" 231 (Perceptual.rgb_to_ansi256 white);

  (* Test a specific color cube entry *)
  let color = Color.Rgb.(v 95 135 215 |> to_gg) in
  check int "cube entry (95,135,215) -> ANSI 68" 68 (Perceptual.rgb_to_ansi256 color)

(* Test RGB to ANSI-16 conversion with Perceptual algorithm *)
let test_rgb_to_ansi16 () =
  (* Test that primary colors map to correct ANSI-16 codes *)
  let red = Color.Rgb.(v 255 0 0 |> to_gg) in
  check int "red -> ANSI 91" 91 (Perceptual.rgb_to_ansi16 red);

  let green = Color.Rgb.(v 0 255 0 |> to_gg) in
  check int "green -> ANSI 92" 92 (Perceptual.rgb_to_ansi16 green);

  let blue = Color.Rgb.(v 0 0 255 |> to_gg) in
  check int "blue -> ANSI 94" 94 (Perceptual.rgb_to_ansi16 blue);

  (* Test black and white *)
  let black = Color.Rgb.(v 0 0 0 |> to_gg) in
  check int "black -> ANSI 30" 30 (Perceptual.rgb_to_ansi16 black);

  let white = Color.Rgb.(v 255 255 255 |> to_gg) in
  check int "white -> ANSI 97" 97 (Perceptual.rgb_to_ansi16 white)

(* Test edge cases: color cube boundaries *)
let test_color_cube_boundaries () =
  (* Test colors at the edges of xterm-256 color cube *)
  let min_color = Color.Rgb.(v 0 0 0 |> to_gg) in
  check int "minimum color -> ANSI 16" 16 (Perceptual.rgb_to_ansi256 min_color);

  let max_color = Color.Rgb.(v 255 255 255 |> to_gg) in
  check int "maximum color -> ANSI 231" 231 (Perceptual.rgb_to_ansi256 max_color);

  (* Test quantization of values between color cube entries *)
  let between = Color.Rgb.(v 100 150 200 |> to_gg) in
  check int "(100,150,200) -> ANSI 67 (95,135,175)" 67 (Perceptual.rgb_to_ansi256 between)

(* Test Color.to_hsva *)
let test_to_hsva () =
  let open Color.Hsva in
  (* Black -> diff=0 path: h=0, s=0, v=0 *)
  let black = Color.of_rgb 0 0 0 in
  let hsva = Color.to_hsva black in
  check bool "black hue = 0" true (Float.abs hsva.h < 0.01);
  check bool "black saturation = 0" true (Float.abs hsva.s < 0.01);
  check bool "black value = 0" true (Float.abs hsva.v < 0.01);

  (* White -> diff=0 path: h=0, s=0, v=100 *)
  let white = Color.of_rgb 255 255 255 in
  let hsva = Color.to_hsva white in
  check bool "white hue = 0" true (Float.abs hsva.h < 0.01);
  check bool "white saturation = 0" true (Float.abs hsva.s < 0.01);
  check bool "white value ≈ 100" true (Float.abs (hsva.v -. 100.) < 1.);

  (* Saturated color: verify s and v are in valid range *)
  let red = Color.of_rgb 255 0 0 in
  let hsva = Color.to_hsva red in
  check bool "red saturation ≈ 100" true (Float.abs (hsva.s -. 100.) < 1.);
  check bool "red value ≈ 100" true (Float.abs (hsva.v -. 100.) < 1.);
  check bool "red hue in range" true (hsva.h >= 0. && hsva.h <= 360.)

(* Known hues (and s, v), computed with Python's colorsys.rgb_to_hsv *)
let test_to_hsva_known_values () =
  let open Color.Hsva in
  let cases = [
    ("red", (255, 0, 0), (0., 100., 100.));
    ("green", (0, 255, 0), (120., 100., 100.));
    ("blue", (0, 0, 255), (240., 100., 100.));
    ("orange", (255, 128, 0), (30.118, 100., 100.));
    ("azure", (0, 128, 255), (209.882, 100., 100.));
    ("rose", (255, 0, 128), (329.882, 100., 100.));
    ("steel blue", (51, 102, 153), (210., 66.667, 60.));
  ] in
  List.iter (fun (name, (r, g, b), (h, s, v)) ->
      let hsva = Color.to_hsva (Color.of_rgb r g b) in
      check (float 0.01) (name ^ " hue") h hsva.h;
      check (float 0.01) (name ^ " saturation") s hsva.s;
      check (float 0.01) (name ^ " value") v hsva.v
    ) cases

let () =
  Test_runner.run "Convert" ~junit_filename:"junit-convert.xml" [
    "RGB to ANSI-256", [
      test_case "rgb_to_ansi256 basic colors" `Quick test_rgb_to_ansi256;
      test_case "color cube boundaries" `Quick test_color_cube_boundaries;
    ];
    "RGB to ANSI-16", [
      test_case "rgb_to_ansi16 basic colors" `Quick test_rgb_to_ansi16;
    ];
    "Color.to_hsva", [
      test_case "basic conversions" `Quick test_to_hsva;
      test_case "known hue, saturation and value" `Quick test_to_hsva_known_values;
    ];
  ]
