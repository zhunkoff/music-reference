-- Copyright (c) 2026 Sergey Zhunkov.
-- SPDX-License-Identifier: CC-BY-4.0

local triads = dofile("guitar/triads/triad-voicings.lua")
-- For C, the root, third, and fifth are also in ascending pitch-class order.
local chord_tones = {major = {0, 4, 7}, minor = {0, 3, 7}}
local inversions = {"root position", "first inversion", "second inversion"}

for _, quality in ipairs({"major", "minor"}) do
  local groups = triads.voicings[quality]
  local tones = chord_tones[quality]
  local expected_classes = table.concat(tones, ", ")
  assert(type(groups) == "table" and #groups == 4,
    "C " .. quality .. ": expected four string groups")

  for row = 1, 4 do
    local group = groups[row]
    local label = string.format("C %s, strings %d-%d", quality, row, row + 2)
    assert(type(group) == "table" and #group == #inversions,
      label .. ": expected three voicings")

    for column, inversion in ipairs(inversions) do
      local frets = group[column]
      local shape = label .. ", " .. inversion
      assert(type(frets) == "table" and #frets == 3, shape .. ": expected three frets")

      local pitches = {}
      local pitch_classes = {}
      for index = 1, 3 do
        local fret = frets[index]
        assert(math.type(fret) == "integer" and fret >= 0, shape .. ": invalid fret")
        local string_number = triads.string_number(row, index)
        local pitch = triads.sounding_pitch(string_number, fret)
        pitches[index] = pitch
        pitch_classes[index] = pitch % 12
      end

      local bass = math.min(table.unpack(pitches)) % 12
      table.sort(pitch_classes)
      local actual_classes = table.concat(pitch_classes, ", ")
      assert(actual_classes == expected_classes and bass == tones[column], string.format(
        "%s: expected pitch classes [%s] and bass %d, got [%s] and bass %d (C = 0)",
        shape, expected_classes, tones[column], actual_classes, bass))
    end
  end
end

print("Validated all 24 guitar triad voicings.")
