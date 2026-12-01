-- Copyright (c) 2026 Sergey Zhunkov.
-- SPDX-License-Identifier: CC-BY-4.0

local open_pitches = {64, 59, 55, 50, 45, 40} -- E4–B3–G3–D3–A2–E2, strings 1–6.

return {
  string_number = function(row, index)
    return row + 3 - index
  end,
  sounding_pitch = function(string_number, fret)
    return open_pitches[string_number] + fret
  end,
  -- Rows are string groups 1–3 through 4–6. Columns are root position,
  -- first inversion, and second inversion. Each triple lists frets from the
  -- thickest to the thinnest string.
  -- Each entry uses the lowest compact fretted position for that combination.
  voicings = {
    major = {
      {{5, 5, 3}, {9, 8, 8}, {12, 13, 12}},
      {{10, 9, 8}, {14, 12, 13}, {5, 5, 5}},
      {{15, 14, 12}, {7, 5, 5}, {10, 10, 9}},
      {{8, 7, 5}, {12, 10, 10}, {3, 3, 2}},
    },
    minor = {
      {{5, 4, 3}, {8, 8, 8}, {12, 13, 11}},
      {{10, 8, 8}, {13, 12, 13}, {5, 5, 4}},
      {{15, 13, 12}, {6, 5, 5}, {10, 10, 8}},
      {{8, 6, 5}, {11, 10, 10}, {3, 3, 1}},
    },
  },
}
