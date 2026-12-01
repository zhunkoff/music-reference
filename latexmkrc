# Copyright (c) 2026 Sergey Zhunkov.
# SPDX-License-Identifier: CC-BY-4.0

# Keep the sources in book order, with an anchor, both bookmark titles, and
# any supported build options other than language (which all sources support).
$fretboard_source = 'guitar/fretboard/6-string-fretboard.tex';
@documents = (
    ['guitar/chords/6-string-standard-tuning.tex', 'guitar-chords',
        'Guitar chords', 'Гитарные аккорды', 'show_finger_numbers'],
    ['theory/pitch/note-frequencies.tex', 'note-frequencies',
        'Note frequencies', 'Частоты нот'],
    [$fretboard_source, 'fretboard',
        'Guitar fretboard map', 'Карта нот на грифе гитары', 'fretboard_labels'],
    ['theory/intervals/intervals.tex', 'intervals',
        'Musical intervals', 'Музыкальные интервалы'],
    ['theory/rhythm/rhythm-and-meter.tex', 'rhythm-and-meter',
        'Rhythm and meter', 'Ритм и музыкальный размер'],
    ['theory/harmony/chord-construction.tex', 'chord-construction',
        'Chord construction', 'Построение аккордов'],
    ['theory/keys/circle-of-fifths.tex', 'circle-of-fifths',
        'Circle of fifths', 'Квинтовый круг'],
    ['theory/harmony/chords-in-keys.tex', 'chords-in-keys',
        'Chords in major and minor keys', 'Аккорды в мажоре и миноре'],
    ['theory/transposition/transposition.tex', 'transposition',
        'Transposition', 'Транспонирование'],
    ['guitar/capo/capo.tex', 'guitar-capo',
        'Guitar capo', 'Каподастр на гитаре'],
    ['theory/scales/scale-construction.tex', 'scale-construction',
        'Scale and pentatonic construction', 'Построение гамм и пентатоник'],
    ['guitar/scales/major-natural-minor.tex', 'guitar-scale-maps',
        'Guitar scale maps', 'Карты гамм на грифе гитары'],
    ['guitar/scales/major-minor-pentatonic.tex', 'guitar-pentatonic-maps',
        'Guitar pentatonic maps', 'Карты пентатоник на грифе гитары'],
    ['guitar/triads/triad-inversions.tex', 'triad-inversions',
        'Guitar triad inversions', 'Обращения трезвучий на гитаре'],
    ['guitar/triads/voice-leading.tex', 'guitar-voice-leading',
        'Guitar voice leading', 'Голосоведение на гитаре'],
    ['guitar/improvisation/scales-and-chord-tones.tex', 'scales-and-chord-tones',
        'Scales and chord tones', 'Гаммы и звуки аккордов'],
    ['practice/worksheets/worksheets.tex', 'practice-worksheets',
        'Appendix: Music practice worksheets', 'Приложение: Листы для занятий музыкой'],
);
@default_files = map { $_->[0] } @documents;

# Compile in each document's directory using LuaLaTeX.
$do_cd = 1;
$pdf_mode = 4;
$lualatex_default_switches = '-interaction=nonstopmode -halt-on-error';

# A failed early startup can leave a recorder file named after the engine PID.
# With $do_cd, the cleanup hook runs in each registered document's directory.
add_hook('cleanup', sub {
    for my $file (glob('lualatex[0-9]*.fls')) {
        next unless $file =~ /\Alualatex[0-9]+\.fls\z/ && -f $file;
        unlink $file or die "Cannot remove temporary recorder '$file': $!\n";
    }
    return 0;
});
