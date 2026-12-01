-- Copyright (c) 2026 Sergey Zhunkov.
-- SPDX-License-Identifier: CC-BY-4.0

local open_pitches = {64, 59, 55, 50, 45, 40} -- E4–B3–G3–D3–A2–E2

return {
  bpm = 80, -- Quarter-note beats in 4/4.
  sounding_pitch = function(string_number, fret)
    return open_pitches[string_number] + fret
  end,
  C = {
    audio_slug = "c-major",
    chords = {{"C", "I", 1}, {"F", "IV", 4}, {"G", "V", 5}},
    bars = {
      -- Chord index, followed by {string, fret, duration in eighths, optional T/P}.
      {1, {{2,5,2,"T"}, {2,3,1,"P"}, {3,5,1}, {4,5,4,"T"}}},
      {2, {{3,2,2,"T"}, {4,5,1,"P"}, {4,3,1}, {3,5,4,"T"}}},
      {3, {{3,4,2,"T"}, {2,3,2}, {4,5,4,"T"}}},
      {1, {{4,5,2,"T"}, {4,2,2}, {5,3,4,"T"}}},
    },
  },
  A = {
    audio_slug = "a-minor",
    chords = {{"Am", "i", 1}, {"Dm", "iv", 4}, {"Em", "v", 5}},
    bars = {
      {1, {{3,5,2,"T"}, {3,7,1,"P"}, {2,5,1}, {4,7,4,"T"}}},
      {2, {{4,7,4,"T"}, {3,7,2}, {2,6,2,"T"}}},
      {3, {{2,5,2,"T"}, {2,8,2}, {1,7,4,"T"}}},
      {1, {{1,5,2,"T"}, {2,5,2}, {4,7,4,"T"}}},
    },
  },
}
