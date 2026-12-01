-- Copyright (c) 2026 Sergey Zhunkov.
-- SPDX-License-Identifier: CC-BY-4.0

local source_dir = "guitar/improvisation"
local audio_dir = source_dir .. "/audio"
local phrases = dofile(source_dir .. "/phrase-data.lua")
local sample_rate = 44100
local beats_per_bar = 4
local eighths_per_bar = 2 * beats_per_bar
local quarter = 60 / phrases.bpm
local eighth = quarter / 2
local voicings = {
  C = {48, 55, 60, 64},
  F = {41, 48, 53, 57},
  G = {43, 50, 55, 59},
  Am = {45, 52, 57, 60},
  Dm = {50, 53, 57, 62},
  Em = {40, 47, 52, 55},
}

local function add_pluck(samples, pitch, start, duration, level)
  local first = math.floor(start * sample_rate)
  local last = math.floor((start + duration) * sample_rate)
  local frequency = 440 * 2 ^ ((pitch - 69) / 12)
  local angular_frequency = 2 * math.pi * frequency
  for index = first + 1, last do
    local elapsed = (index - first - 1) / sample_rate
    local phase = angular_frequency * elapsed
    local attack = math.min(1, elapsed / 0.006)
    local release = math.min(1, (duration - elapsed) / 0.035)
    local fundamental = math.sin(phase)
    local harmonics = 0.36 * math.sin(2 * phase) + 0.18 * math.sin(3 * phase)
      + 0.09 * math.sin(4 * phase)
    local tone = fundamental + harmonics * math.exp(-4.5 * elapsed)
    local amplitude = level * attack * release * math.exp(-2.2 * elapsed)
    samples[index] = (samples[index] or 0) + tone * amplitude
  end
end

local function write_mp3(samples, frames, filename, title)
  local pcm_path = os.tmpname()
  local pcm = assert(io.open(pcm_path, "wb"))
  assert(pcm:write("RIFF", string.pack("<I4", 36 + frames * 2), "WAVEfmt ",
    string.pack("<I4I2I2I4I4I2I2", 16, 1, 1, sample_rate, sample_rate * 2, 2, 16),
    "data", string.pack("<I4", frames * 2)))
  for first = 1, frames, 4096 do
    local chunk = {}
    for index = first, math.min(first + 4095, frames) do
      local sample = math.floor((samples[index] or 0) * 32767)
      assert(sample >= -32768 and sample <= 32767, "Audio mix clips")
      chunk[#chunk + 1] = string.pack("<i2", sample)
    end
    assert(pcm:write(table.concat(chunk)))
  end
  assert(pcm:close())

  local output = audio_dir .. "/" .. filename .. ".mp3"
  local status = os.spawn({
    "ffmpeg", "-hide_banner", "-loglevel", "error", "-nostdin", "-y",
    "-i", pcm_path, "-c:a", "libmp3lame", "-q:a", "3",
    "-metadata", "title=" .. title,
    "-metadata", "artist=Sergey Zhunkov",
    "-metadata", "copyright=2026 Sergey Zhunkov · CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/)",
    output,
  })
  os.remove(pcm_path)
  assert(status == 0, "FFmpeg failed to encode " .. output)
end

-- Each bar starts on the same downbeat in both mixes. Build the backing once,
-- then add the printed phrase at sounding pitch on top of that exact backing.
local function render(phrase, title)
  local samples = {}
  for bar_index, bar in ipairs(phrase.bars) do
    local chord = phrase.chords[bar[1]][1]
    for beat = 0, beats_per_bar - 1 do
      local start = ((bar_index - 1) * beats_per_bar + beat) * quarter
      for string_index, pitch in ipairs(voicings[chord]) do
        local strum_delay = (string_index - 1) * 0.011
        local level = string_index == 1 and 0.15 or 0.06
        add_pluck(samples, pitch, start + strum_delay, quarter - strum_delay, level)
      end
    end
  end
  local frames = math.floor(#phrase.bars * beats_per_bar * quarter * sample_rate)
  write_mp3(samples, frames, phrase.audio_slug .. "-backing", title .. " — accompaniment only")

  for bar_index, bar in ipairs(phrase.bars) do
    local onset = (bar_index - 1) * eighths_per_bar
    for _, note in ipairs(bar[2]) do
      local string_number, fret, duration = table.unpack(note)
      add_pluck(samples, phrases.sounding_pitch(string_number, fret),
        onset * eighth, duration * eighth, 0.43)
      onset = onset + duration
    end
    assert(onset == bar_index * eighths_per_bar, "Printed phrase does not fill the bar")
  end
  write_mp3(samples, frames, phrase.audio_slug .. "-demo", title .. " — phrase with accompaniment")
end

if lfs.attributes(audio_dir, "mode") ~= "directory" then
  assert(lfs.mkdir(audio_dir))
end
render(phrases.C, "C major")
render(phrases.A, "A natural minor")
