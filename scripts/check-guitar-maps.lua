-- Copyright (c) 2026 Sergey Zhunkov.
-- SPDX-License-Identifier: CC-BY-4.0

local maps = dofile("guitar/scales/caged-map-data.lua")
local open_pitches = {64, 59, 55, 50, 45, 40}
local open_names = {"E4", "B3", "G3", "D3", "A2", "E2"}
local keys = {
  {"C",       0, "C D E F G A B"},
  {"C-sharp", 1, "C♯ D♯ E♯ F♯ G♯ A♯ B♯"},
  {"D-flat",  1, "D♭ E♭ F G♭ A♭ B♭ C"},
  {"D",       2, "D E F♯ G A B C♯"},
  {"E-flat",  3, "E♭ F G A♭ B♭ C D"},
  {"E",       4, "E F♯ G♯ A B C♯ D♯"},
  {"F",       5, "F G A B♭ C D E"},
  {"F-sharp", 6, "F♯ G♯ A♯ B C♯ D♯ E♯"},
  {"G-flat",  6, "G♭ A♭ B♭ C♭ D♭ E♭ F"},
  {"G",       7, "G A B C D E F♯"},
  {"A-flat",  8, "A♭ B♭ C D♭ E♭ F G"},
  {"A",       9, "A B C♯ D E F♯ G♯"},
  {"B-flat", 10, "B♭ C D E♭ F G A"},
  {"B",      11, "B C♯ D♯ E F♯ G♯ A♯"},
  {"C-flat", 11, "C♭ D♭ E♭ F♭ G♭ A♭ B♭"},
}
-- Scale notes as {semitones above tonic, printed degree, note of the major key}.
local formulas = {
  major = {{0,"1",1}, {2,"2",2}, {4,"3",3}, {5,"4",4}, {7,"5",5}, {9,"6",6}, {11,"7",7}},
  minor = {{0,"1",6}, {2,"2",7}, {3,"♭3",1}, {5,"4",2}, {7,"5",3}, {8,"♭6",4}, {10,"♭7",5}},
  major_pentatonic = {{0,"1",1}, {2,"2",2}, {4,"3",3}, {7,"5",5}, {9,"6",6}},
  minor_pentatonic = {{0,"1",6}, {3,"♭3",1}, {5,"4",2}, {7,"5",3}, {10,"♭7",5}},
}
local reference_positions = {A = {2, 5}, G = {5, 8}, E = {7, 10}, D = {9, 13}, C = {12, 15}}

for string_number, pitch in ipairs(open_pitches) do
  local actual = maps.open_strings[string_number]
  assert(actual[1] == pitch and actual[2] == open_names[string_number], "Incorrect tuning or string label")
end
assert(#maps.open_strings == 6 and maps.overview_frets == 24, "Expected six strings and 24 numbered frets")

local function check_grid(scale, expected, tonic, first, last, label)
  for string_number, open_pitch in ipairs(open_pitches) do
    for fret = first, last do
      local pitch = open_pitch + fret
      local expected_note = expected[(pitch - tonic) % 12]
      local actual = maps.note_at(scale, string_number, fret)
      if expected_note or actual then
        assert(expected_note and actual
          and actual.degree == expected_note.degree and actual.name == expected_note.name,
          string.format("%s: wrong note or degree at string %d, fret %d (MIDI %d)",
            label, string_number, fret, pitch))
      end
    end
  end
end

local function check_positions(pair, tonic, key)
  local shapes = {}
  local previous_first = 0
  local e_position
  assert(#pair.positions == 5, key .. ": expected five position cards")
  for _, position in ipairs(pair.positions) do
    local name, first, last = position.name, position.first, position.last
    local reference = assert(reference_positions[name], key .. ": unknown CAGED form")
    assert(not shapes[name], key .. ": repeated CAGED form")
    assert(first > previous_first and last <= 24, key .. ": cards must ascend within frets 1-24")
    assert((first - reference[1] - tonic) % 12 == 0 and last - first == reference[2] - reference[1],
      key .. ": incorrect closed window for form " .. name)
    shapes[name] = true
    previous_first = first
    if name == "E" then
      e_position = position
    end
  end

  local coverage = maps.coverage(pair.positions)
  for fret = 1, 24 do
    local visible, lanes = {}, {}
    for _, band in ipairs(coverage) do
      assert(band.first >= 1 and band.last <= 24 and band.first <= band.last
        and (band.lane == 0 or band.lane == 1), key .. ": invalid overview band")
      if fret >= band.first and fret <= band.last then
        assert(not lanes[band.lane] and not visible[band.name], key .. ": duplicate or overlapping band")
        lanes[band.lane], visible[band.name] = true, true
      end
    end
    assert(next(visible), key .. ": overview has an uncovered fret")
    for name, reference in pairs(reference_positions) do
      local expected = (fret - reference[1] - tonic) % 12 <= reference[2] - reference[1]
      assert((visible[name] == true) == expected, key .. ": incorrect band coverage for form " .. name)
    end
  end
  return e_position
end

for _, row in ipairs(keys) do
  local key, major_tonic, spelling = table.unpack(row)
  local names = {}
  for name in spelling:gmatch("%S+") do
    names[#names + 1] = name
  end

  local pair = maps.pair(key)
  local e_position = check_positions(pair, major_tonic, key)
  assert(e_position.last + 2 <= 24, key .. ": transposed example is outside the overview")
  local example = maps.pair(pair.example_key)

  for quality, formula in pairs(formulas) do
    local label = key .. " " .. quality
    local scale = pair[quality]
    local tonic = quality:match("^minor") and major_tonic - 3 or major_tonic
    local expected = {}
    assert(#scale.notes == #formula, label .. ": incorrect scale size")
    for index, tone in ipairs(formula) do
      local interval, degree, name_index = table.unpack(tone)
      local name = names[name_index]
      local note = scale.notes[index]
      assert(note.name == name and note.degree == degree,
        string.format("%s: expected %s at degree %s, got %s at %s",
          label, name, degree, note.name, note.degree))
      expected[interval] = {name = name, degree = degree}
    end

    check_grid(scale, expected, tonic, 1, 24, label .. " overview")
    for _, position in ipairs(pair.positions) do
      check_grid(scale, expected, tonic, position.first, position.last, label .. " form " .. position.name)
    end
    for string_number = 1, 6 do
      for fret = e_position.first, e_position.last do
        local original = maps.note_at(scale, string_number, fret)
        local transposed = maps.note_at(example[quality], string_number, fret + 2)
        assert((original and original.degree) == (transposed and transposed.degree),
          label .. ": transposed example changes a degree")
      end
    end

    local transitions = maps.transitions(pair.positions, scale)
    assert(#transitions == 5, label .. ": expected five adjacent transitions")
    for index, transition in ipairs(transitions) do
      local position = pair.positions[index]
      local next_position = pair.positions[index % #pair.positions + 1]
      local wraps = index == #pair.positions
      local octave = wraps and 12 or 0
      local fret = transition.fret
      local expected_note = expected[(open_pitches[2] + fret - tonic) % 12]
      assert(transition.from == position.name
        and transition.to == next_position.name .. (wraps and " (+12)" or "")
        and fret >= position.first and fret <= position.last
        and fret >= next_position.first + octave and fret <= next_position.last + octave
        and expected_note and transition.note
        and transition.note.name == expected_note.name and transition.note.degree == expected_note.degree,
        label .. ": invalid shared note from form " .. position.name)
    end
  end
end

print("Validated four scale types and five CAGED positions for 12 relative key pairs (15 spellings).")
