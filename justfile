# Copyright (c) 2026 Sergey Zhunkov.
# SPDX-License-Identifier: CC-BY-4.0

# This form also supports older just releases packaged by Linux distributions.
set windows-shell := ["powershell.exe", "-NoLogo", "-NoProfile", "-Command"]

# Build all documents with the configured options or positional overrides.
build $language="" $fingers="":
    latexmk -r scripts/pdf-build.pl -e 'build_pdfs(q(documents), language => $ENV{language}, show_finger_numbers => $ENV{fingers});'

# Build the fretboard with note names or with octave numbers.
build-fretboard $language="" $labels="":
    latexmk -r scripts/pdf-build.pl -e 'build_pdfs(q(fretboard), language => $ENV{language}, fretboard_labels => $ENV{labels});'

# Build the interval reference.
build-intervals $language="":
    latexmk -r scripts/pdf-build.pl -e 'build_pdfs(q(intervals), language => $ENV{language});'

# Build the rhythm and meter reference.
build-rhythm $language="":
    latexmk -r scripts/pdf-build.pl -e 'build_pdfs(q(rhythm-and-meter), language => $ENV{language});'

# Build the chord construction reference.
build-chord-construction $language="":
    latexmk -r scripts/pdf-build.pl -e 'build_pdfs(q(chord-construction), language => $ENV{language});'

# Build the circle of fifths reference.
build-circle-of-fifths $language="":
    latexmk -r scripts/pdf-build.pl -e 'build_pdfs(q(circle-of-fifths), language => $ENV{language});'

# Build the reference for chords in major and minor keys.
build-chords-in-keys $language="":
    latexmk -r scripts/pdf-build.pl -e 'build_pdfs(q(chords-in-keys), language => $ENV{language});'

# Build the transposition reference.
build-transposition $language="":
    latexmk -r scripts/pdf-build.pl -e 'build_pdfs(q(transposition), language => $ENV{language});'

# Build the guitar capo reference.
build-capo $language="":
    latexmk -r scripts/pdf-build.pl -e 'build_pdfs(q(guitar-capo), language => $ENV{language});'

# Build the scale and pentatonic construction reference.
build-scale-construction $language="":
    latexmk -r scripts/pdf-build.pl -e 'build_pdfs(q(scale-construction), language => $ENV{language});'

# Build the major and natural-minor guitar scale maps.
build-guitar-scales $language="":
    latexmk -r scripts/pdf-build.pl -e 'build_pdfs(q(guitar-scale-maps), language => $ENV{language});'

# Build the major and minor pentatonic guitar maps.
build-guitar-pentatonics $language="":
    latexmk -r scripts/pdf-build.pl -e 'build_pdfs(q(guitar-pentatonic-maps), language => $ENV{language});'

# Build all four guitar scale types for the selected relative key pair.
build-guitar-maps $language="" $key="C":
    latexmk -r scripts/pdf-build.pl -e 'build_pdfs(q(guitar-maps), language => $ENV{language}, scale_key => $ENV{key});'

# Build the standalone atlas of all 12 relative key pairs.
build-guitar-scale-atlas $language="":
    latexmk -r scripts/pdf-build.pl -e 'build_pdfs(q(guitar-scale-atlas), language => $ENV{language});'

# Build the guitar triad inversion charts.
build-triads $language="":
    latexmk -r scripts/pdf-build.pl -e 'build_pdfs(q(triad-inversions), language => $ENV{language});'

# Build the guitar improvisation guide.
build-guitar-improvisation $language="":
    latexmk -r scripts/pdf-build.pl -e 'build_pdfs(q(scales-and-chord-tones), language => $ENV{language});'

# Render the four MP3s for the guitar improvisation guide.
build-practice-audio:
    texlua guitar/improvisation/render-practice-audio.lua

# Build the printable music practice worksheets.
build-worksheets $language="":
    latexmk -r scripts/pdf-build.pl -e 'build_pdfs(q(practice-worksheets), language => $ENV{language});'

# Build every registered document in both languages and all four fretboard PDFs.
build-all $fingers="":
    latexmk -r scripts/pdf-build.pl -e 'build_pdfs(q(all), show_finger_numbers => $ENV{fingers});'

# Build a single PDF with all documents in one language.
build-book $language="":
    latexmk -r scripts/pdf-build.pl -e 'build_pdfs(q(book), language => $ENV{language});'

# Build both books and the selected individual PDFs into build/release.
build-release:
    latexmk -r scripts/pdf-build.pl -e 'build_release_pdfs();'

# Check both README files against the book's document registry.
check-readme-anchors:
    latexmk -norc -r latexmkrc -r scripts/check-readme-anchors.pl -e 'check_readme_anchors();'

# Check the chord tones and inversions in the guitar triad charts.
check-triad-inversions:
    texlua scripts/check-triad-inversions.lua

# Check pitch, degree, spelling, and CAGED coverage for every guitar scale map.
check-guitar-maps:
    texlua scripts/check-guitar-maps.lua

# Remove auxiliary files for registered documents.
clean:
    latexmk -c
    latexmk -c '-jobname=%A.en'
    latexmk -c '-jobname=%A.ru'
    latexmk -c '-jobname=%A.en-dots'
    latexmk -c '-jobname=%A.ru-dots'
    latexmk -c -e '@default_files = ($fretboard_source);' '-jobname=%A.en-octaves'
    latexmk -c -e '@default_files = ($fretboard_source);' '-jobname=%A.ru-octaves'
