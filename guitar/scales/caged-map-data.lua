-- Copyright (c) 2026 Sergey Zhunkov.
-- SPDX-License-Identifier: CC-BY-4.0

local maps = {}

-- Sounding MIDI pitches, high to low (strings 1-6).
maps.open_strings = {
  {64, "E4"}, {59, "B3"}, {55, "G3"}, {50, "D3"}, {45, "A2"}, {40, "E2"},
}
maps.overview_frets = 24
maps.example_shift = 2

-- Standard signatures by chromatic pitch class, with the preferred spelling first.
maps.major_keys = {
  [0] = {"C"}, {"D-flat", "C-sharp"}, {"D"}, {"E-flat"}, {"E"}, {"F"},
  {"F-sharp", "G-flat"}, {"G"}, {"A-flat"}, {"A"}, {"B-flat"}, {"B", "C-flat"},
}
local tonics = {}
for pitch, spellings in pairs(maps.major_keys) do
  for _, key in ipairs(spellings) do
    tonics[key] = pitch
  end
end

local letters = {"C", "D", "E", "F", "G", "A", "B"}
local natural_pitches = {0, 2, 4, 5, 7, 9, 11}
local accidentals = {[-1] = "♭", [0] = "", [1] = "♯"}
local major_intervals = {0, 2, 4, 5, 7, 9, 11}
local minor_intervals = {0, 2, 3, 5, 7, 8, 10}
local all_degrees = {1, 2, 3, 4, 5, 6, 7}
local major_pentatonic_degrees = {1, 2, 3, 5, 6}
local minor_pentatonic_degrees = {1, 3, 4, 5, 7}

local function make_scale(tonic, tonic_letter, intervals, degrees)
  local scale = {notes = {}, by_pitch = {}}
  for _, degree in ipairs(degrees) do
    local letter = (tonic_letter + degree - 2) % #letters + 1
    local pitch = (tonic + intervals[degree]) % 12
    local offset = (pitch - natural_pitches[letter] + 6) % 12 - 6
    local alteration = intervals[degree] < major_intervals[degree] and "♭" or ""
    local note = {name = letters[letter] .. accidentals[offset], degree = alteration .. degree}
    scale.notes[#scale.notes + 1] = note
    scale.by_pitch[pitch] = note
  end
  return scale
end

-- Closed windows around the open major chord forms transposed to C. A and E
-- include the fret below the chord form. D also includes the string-2 tonic.
-- C is shown an octave up to keep the full window above the nut.
local c_positions = {
  {"A", 2, 5}, {"G", 5, 8}, {"E", 7, 10}, {"D", 9, 13}, {"C", 12, 15},
}

local function transpose_positions(tonic)
  local positions = {}
  for _, reference in ipairs(c_positions) do
    local name, first, last = table.unpack(reference)
    local shift = tonic
    -- Keep the whole closed window within the overview by moving it an octave.
    if last + shift > maps.overview_frets then
      shift = shift - 12
    end
    positions[#positions + 1] = {name = name, first = first + shift, last = last + shift}
  end
  table.sort(positions, function(a, b) return a.first < b.first end)
  return positions
end

function maps.pair(key)
  local major = assert(tonics[key], "Unsupported guitar map major key '" .. key .. "'")
  local major_letter
  for index, letter in ipairs(letters) do
    if letter == key:sub(1, 1) then
      major_letter = index
      break
    end
  end
  local minor = (major + major_intervals[6]) % 12
  local minor_letter = (major_letter + 4) % #letters + 1
  return {
    major = make_scale(major, major_letter, major_intervals, all_degrees),
    minor = make_scale(minor, minor_letter, minor_intervals, all_degrees),
    major_pentatonic = make_scale(major, major_letter, major_intervals, major_pentatonic_degrees),
    minor_pentatonic = make_scale(minor, minor_letter, minor_intervals, minor_pentatonic_degrees),
    positions = transpose_positions(major),
    example_key = maps.major_keys[(major + maps.example_shift) % 12][1],
  }
end

function maps.by_pitch(tonic, intervals, values)
  local by_pitch = {}
  for index, interval in ipairs(intervals) do
    by_pitch[(tonic + interval) % 12] = values[index]
  end
  return by_pitch
end

function maps.note_at(scale, string_number, fret)
  local pitch = maps.open_strings[string_number][1] + fret
  return scale.by_pitch[pitch % 12]
end

function maps.coverage(positions)
  local bands = {}
  -- Show the visible portion of each octave copy. Alternate lanes through
  -- adjacent bands, including the boundary between two octave cycles.
  for octave = -1, 1 do
    for index, position in ipairs(positions) do
      local first = math.max(1, position.first + 12 * octave)
      local last = math.min(maps.overview_frets, position.last + 12 * octave)
      if first <= last then
        local lane = (octave * #positions + index) % 2
        bands[#bands + 1] = {name = position.name, first = first, last = last, lane = lane}
      end
    end
  end
  return bands
end

function maps.transitions(positions, scale)
  local transitions = {}
  -- On string 2, the last fret of each window is shared with the next
  -- window. The transition at the end of the cycle uses the next octave.
  for index, position in ipairs(positions) do
    local next_position = positions[index + 1]
    local next_name = next_position and next_position.name or positions[1].name .. " (+12)"
    transitions[#transitions + 1] = {
      from = position.name,
      to = next_name,
      fret = position.last,
      note = maps.note_at(scale, 2, position.last),
    }
  end
  return transitions
end

return maps
