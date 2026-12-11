(* Tests for the Utils module *)
open Alcotest
open Spectrum_tools.Private.Utils

let test_int_round () =
  (* Standard rounding: .5 rounds up, -.5 rounds down (away from zero) *)
  check int "0.5 -> 1" 1 (int_round 0.5);
  check int "1.5 -> 2" 2 (int_round 1.5);
  check int "2.5 -> 3" 3 (int_round 2.5);
  check int "3.5 -> 4" 4 (int_round 3.5);
  (* Negative rounding (away from zero) *)
  check int "-0.5 -> -1" (-1) (int_round (-0.5));
  check int "-1.5 -> -2" (-2) (int_round (-1.5));
  check int "-2.5 -> -3" (-3) (int_round (-2.5));
  (* Regular rounding *)
  check int "1.4 -> 1" 1 (int_round 1.4);
  check int "1.6 -> 2" 2 (int_round 1.6);
  check int "-1.4 -> -1" (-1) (int_round (-1.4));
  check int "-1.6 -> -2" (-2) (int_round (-1.6))

let test_min3_max3 () =
  check int "min3 5 3 7 = 3" 3 (min3 5 3 7);
  check int "min3 10 10 10 = 10" 10 (min3 10 10 10);
  check int "max3 5 3 7 = 7" 7 (max3 5 3 7);
  check int "max3 10 10 10 = 10" 10 (max3 10 10 10);
  check int "min3 (-5) 0 5 = -5" (-5) (min3 (-5) 0 5);
  check int "max3 (-5) 0 5 = 5" 5 (max3 (-5) 0 5)

let () =
  Test_runner.run "Utils" ~junit_filename:"junit-utils.xml" [
    "Math - Rounding", [
      test_case "int_round (half away from zero)" `Quick test_int_round;
    ];
    "Math - min/max", [
      test_case "min3/max3" `Quick test_min3_max3;
    ];
  ]
