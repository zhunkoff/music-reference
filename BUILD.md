English | [Русский](BUILD.ru.md)

# Building PDFs

This guide covers building the documents from their TeX sources with Docker or
with tools installed on Windows, Linux, and macOS. Return to the
[project overview](README.md).

## Building with Docker

Use Docker with Linux containers. The [Dockerfile](Dockerfile) installs the TeX
toolchain, fonts, `just`, and YAML::PP in the image. Build it from the root of
the checkout and rebuild it when the Dockerfile changes.

```sh
docker build -t music-reference-build .
```

On Linux or macOS, run these commands from the root of the checkout. On Linux
with the standard Docker Engine, `--user` gives generated files your UID and
GID. If you use rootless Docker, omit `--user` so Docker maps the container's
default user to your host user.
[Docker UID/GID mapping](https://docs.docker.com/engine/security/rootless/uid-gid-mapping/).

```sh
docker run --rm --user "$(id -u):$(id -g)" --mount "type=bind,source=$PWD,target=/workspace" music-reference-build build-all
docker run --rm --user "$(id -u):$(id -g)" --mount "type=bind,source=$PWD,target=/workspace" music-reference-build build-book en
docker run --rm --user "$(id -u):$(id -g)" --mount "type=bind,source=$PWD,target=/workspace" music-reference-build build-book ru
```

From PowerShell on Windows, use these commands from the same directory.

```powershell
docker run --rm --mount "type=bind,source=$($PWD.Path),target=/workspace" music-reference-build build-all
docker run --rm --mount "type=bind,source=$($PWD.Path),target=/workspace" music-reference-build build-book en
docker run --rm --mount "type=bind,source=$($PWD.Path),target=/workspace" music-reference-build build-book ru
```

The arguments after the image name go directly to `just`. For example, use
`build-fretboard en octaves` to select one fretboard variant or `clean` to remove
auxiliary files. `build-all` generates both languages and both fretboard label
modes. Standalone PDFs are written beside their TeX sources. The books are
written to `build/music-reference.en.pdf` and `build/music-reference.ru.pdf`.
The container reads the optional `build.yaml` from the mounted checkout. See
[Build configuration](#build-configuration) for its options and how recipe
arguments override them.

## Requirements

Project commands are defined in `justfile` and use `latexmk` to run LuaLaTeX as many
times as needed. The guitar chord chart uses TikZ, Babel with English and Russian
language data, and DejaVu Sans Condensed in regular and bold weights.
Use `latexmk` 4.84 or newer for the project's cleanup hook.
[latexmk documentation](https://www.cantab.net/users/johncollins/latexmk/index.html).

| Component | TeX Live package |
| --- | --- |
| Build automation | `latexmk` |
| LuaLaTeX engine and Lua font loading | `luatex`, `luaotfload` |
| Embedded Lua calculations in the note-frequency chart | `luacode` |
| TikZ diagrams | `pgf` |
| Language support | `babel`, `babel-english`, `babel-russian` |
| English and Russian hyphenation | `hyphen-english`, `hyphen-russian` |
| Font selection | `fontspec` |
| DejaVu Sans Condensed fonts | `dejavu` |
| Music notation glyphs | `lilyglyphs` |
| Page layout and document helpers | `geometry`, `etoolbox`, `hyperref` |
| Combined PDF | `pdfpages`, `newpax`, `bookmark`, `xcolor` |

A full TeX Live installation supplies these components and their dependencies
and takes several gigabytes to download and install. The Gentoo instructions
select the required collections through Portage options. An existing installation
can be checked using the commands in
[Checking the installation](#checking-the-installation).

Install `just` separately using the platform instructions below. Official binary
downloads are also available for platforms with older package repositories.
[just installation](https://just.systems/man/en/installation.html).

The optional local `build.yaml` requires YAML::PP 0.027 or newer for the Perl
that runs latexmk. The default build in a fresh checkout and direct LuaLaTeX
compilation work without this module. [YAML::PP documentation](https://metacpan.org/pod/YAML::PP).

## Installing the tools

### Windows

1. Download `install-tl-windows.exe` from the TeX Live network installation page.
2. Run the installer and select the full installation scheme, `scheme-full`.
3. Keep the option to add TeX Live to the executable search path enabled and
   complete installation.
4. Install `just` from PowerShell with Windows Package Manager.

```powershell
winget install --id Casey.Just --exact
```

Open a new PowerShell window after installation and continue with the checks below.
The project uses PowerShell for its Windows recipes.
[just packages](https://just.systems/man/en/packages.html).

The installer and platform instructions are maintained by the TeX Users Group.
[TeX Live network installer](https://tug.org/texlive/acquire-netinstall.html),
[TeX Live on Windows](https://tug.org/texlive/windows.html).

### Linux

The following commands cover Debian/Ubuntu, Fedora, Gentoo, and SUSE/openSUSE.
Run the commands for your distribution in a terminal.

#### Debian 13+ and Ubuntu 24.04+

```sh
sudo apt update
sudo apt install texlive-full just
```

`texlive-full` installs the TeX Live collections available in the distribution.
The release supplied depends on the operating system version.
[Debian package](https://packages.debian.org/trixie/texlive-full),
[Ubuntu package](https://packages.ubuntu.com/noble/texlive-full).

#### Fedora

```sh
sudo dnf install texlive-scheme-full just
```

This package installs Fedora's full TeX Live scheme.
[Fedora package](https://packages.fedoraproject.org/pkgs/texlive/texlive-scheme-full/).

The `just` package is available through `apt` and `dnf` on the distributions listed
above. [just packages](https://just.systems/man/en/packages.html).

#### Gentoo

Add the following entry to your `/etc/portage/package.use` configuration. When
that path is a directory, put the entry in a file such as
`/etc/portage/package.use/texlive`.

```text
app-text/texlive extra graphics luatex music l10n_en l10n_ru
```

These flags select additional fonts and LaTeX packages, graphics packages,
LuaTeX, music typesetting, and English/Russian language collections.
[Gentoo TeX Live package](https://packages.gentoo.org/packages/app-text/texlive).

Run the installation command as root.

```sh
emerge --ask app-text/texlive dev-tex/latexmk dev-build/just
```

Portage installs the selected TeX Live collections and the two build tools.
[Gentoo latexmk package](https://packages.gentoo.org/packages/dev-tex/latexmk),
[Gentoo just package](https://packages.gentoo.org/packages/dev-build/just).

#### SUSE / openSUSE

On SUSE Linux Enterprise, enable the Package Hub extension for your registered
release. List the available extensions and use the activation command shown for
Package Hub, matching your service pack and architecture.
[SUSE Package Hub setup](https://packagehub.suse.com/how-to-use/).

```sh
sudo SUSEConnect --list-extensions
```

On openSUSE, use the repositories configured for your release. On either system,
refresh repository metadata and check that the required packages are available.

```sh
sudo zypper refresh
zypper search -s texlive-scheme-full
zypper search -s texlive-latexmk-bin
zypper search -s just
```

Install the full TeX Live scheme, the `latexmk` executable package, and `just`.

```sh
sudo zypper install texlive-scheme-full texlive-latexmk-bin just
```

Package availability depends on the release and enabled repositories. SUSE's
catalog lists the TeX Live scheme and executable packages, and `just`.
[TeX Live schemes](https://packagehub.suse.com/packages/texlive-filesystem/),
[TeX Live executables](https://packagehub.suse.com/packages/texlive/),
[just package](https://packagehub.suse.com/packages/just/).

If a package is unavailable for your release, use the upstream TeX Live installer
and official `just` binary downloads linked in this guide, then run the
installation checks below.

For other Linux distributions, or to install the current upstream TeX Live
release, follow the TeX Users Group's installer guide. After installation, add the
binary directory printed by the installer to your shell's `PATH`.
[TeX Live installation guide](https://tug.org/texlive/quickinstall.html).

For an upstream TeX Live installation that omits `latexmk`, add it with
`tlmgr install latexmk`, using the permissions of that installation.

### macOS

1. Download `MacTeX.pkg` from the MacTeX download page.
2. Run the package installer and include the full TeX Live component.
3. Install `just` using Homebrew or the official binary download linked above.
4. Open a new Terminal window and continue with the installation checks below.

MacTeX provides the TeX Live distribution and configures its command-line tools.
[MacTeX download](https://tug.org/mactex/mactex-download.html).

If you already use Homebrew, you can install both tools with the following commands.
Open a new Terminal window after installation.
[Homebrew MacTeX package](https://formulae.brew.sh/cask/mactex),
[just packages](https://just.systems/man/en/packages.html).

```sh
brew install --cask mactex
brew install just
```

### YAML::PP

Follow these steps if you plan to use a local `build.yaml`.

On Linux and macOS, install YAML::PP through your package manager or run
`cpan YAML::PP` with the Perl used by latexmk. If CPAN offers a choice of
installation directories, choose `local::lib` for a user installation and
apply the shell setup that it prints. For example, add the following to your
shell startup file if you installed modules under `~/perl5`.

```sh
export PERL5LIB="$HOME/perl5/lib/perl5${PERL5LIB:+:$PERL5LIB}"
```

On Windows, install a full Perl distribution such as Strawberry Perl, put its
`perl.exe` on `PATH`, and run `cpan YAML::PP` from a new PowerShell window.
Set `TEXLIVE_WINDOWS_TRY_EXTERNAL_PERL = 1` in the `texmf.cnf` at the root of
the TeX Live installation so its launcher uses that Perl for latexmk. Use the
check below to confirm that latexmk sees the module. Build execution on Windows
has yet to be verified. [TeX Live guide](https://tug.org/texlive/doc/texlive-en/texlive-en.html).

## Checking the installation

In PowerShell on Windows, check which executable will run.

```powershell
Get-Command just
Get-Command latexmk
Get-Command lualatex
```

In Bash or Zsh on Linux/macOS, use the following command.

```sh
command -v just latexmk lualatex
```

The remaining checks work in PowerShell, Bash, and Zsh. Each `kpsewhich` command
should print the path to the requested file.

```sh
just --version
latexmk -v
lualatex --version
kpsewhich fontspec.sty
kpsewhich luacode.sty
kpsewhich babel.sty
kpsewhich babel-english.tex
kpsewhich babel-russian.tex
kpsewhich tikz.sty
kpsewhich DejaVuSansCondensed.ttf
kpsewhich DejaVuSansCondensed-Bold.ttf
kpsewhich lilyglyphs.sty
kpsewhich emmentaler-16.otf
kpsewhich geometry.sty
kpsewhich etoolbox.sty
kpsewhich hyperref.sty
kpsewhich pdfpages.sty
kpsewhich newpax.sty
kpsewhich bookmark.sty
kpsewhich xcolor.sty
```

If you use a local `build.yaml`, check that latexmk can load YAML::PP.

```sh
latexmk -e 'require YAML::PP; YAML::PP->VERSION(0.027);' -v
```

## Building documents

Download or clone the repository and open PowerShell on Windows, or a terminal
with Bash/Zsh on Linux/macOS, in the repository root. Use the same `just` commands
on each platform.

```sh
just build
just build ru
just build-all
```

| Command | Action |
| --- | --- |
| `just build` | Build every registered document with the configured options |
| `just build en` | Build every registered document in English |
| `just build ru` | Build every registered document in Russian |
| `just build-book` | Build the combined PDF in the configured default language |
| `just build-book en` | Build the English combined PDF |
| `just build-book ru` | Build the Russian combined PDF |
| `just build-all` | Build every registered document in both languages, including all four fretboard PDFs |
| `just build en false` | Build English documents without finger numbers |
| `just build ru false` | Build Russian documents without finger numbers |
| `just build-all false` | Build both languages without finger numbers, including all four fretboard PDFs |
| `just build-fretboard en octaves` | Build only the English fretboard map with octave numbers |
| `just build-intervals en` | Build only the English interval reference |
| `just build-rhythm en` | Build only the English rhythm and meter reference |
| `just build-chord-construction en` | Build only the English chord construction reference |
| `just build-circle-of-fifths en` | Build only the English circle of fifths reference |
| `just build-chords-in-keys en` | Build only the English reference for chords in major and minor keys |
| `just build-transposition en` | Build only the English transposition reference |
| `just build-capo en` | Build only the English guitar capo reference |
| `just build-scale-construction en` | Build only the English scale and pentatonic construction reference |
| `just build-guitar-scales en` | Build only the English guitar scale maps |
| `just build-guitar-pentatonics en` | Build only the English guitar pentatonic maps |
| `just build-guitar-maps en D-flat` | Build all four guitar maps for D♭ major and B♭ minor in English |
| `just build-guitar-scale-atlas en` | Build only the English atlas of guitar scales and pentatonics |
| `just build-guitar-improvisation en` | Build only the English guitar improvisation guide |
| `just build-triads en` | Build only the English guitar triad inversion charts |
| `just build-worksheets en` | Build only the English music practice worksheets |
| `just clean` | Remove auxiliary files for registered documents |
| `just --list` | List available commands |

### Build configuration

To customize the build, copy [build.example.yaml](build.example.yaml) to
`build.yaml` in the repository root and edit the copy. Git ignores the local file.
The example lists every registered source and the options it supports.
`defaults`, `documents`, and `book` are optional mappings. In `documents`, use the
exact paths from the registry in [latexmkrc](latexmkrc), relative to the
repository root and with forward slashes. See [Combined PDF](#combined-pdf)
for the `book` setting.

| Key | Values | Sources |
| --- | --- | --- |
| `language` | `en` or `ru` | All registered documents |
| `accent_color` | Quoted `"#RRGGBB"` with six hexadecimal digits | All registered documents, under `defaults` only |
| `show_finger_numbers` | YAML boolean `true` or `false` | Guitar chord chart |
| `fretboard_labels` | `notes` or `octaves` | Guitar fretboard map |

The built-in defaults match the TeX sources (`en`, `"#195755"`, `true`, and `notes`).
Values in `defaults` override those settings for sources that support them.
An entry in `documents` takes precedence for that source. Explicit positional
arguments take precedence for the current invocation. Omitted arguments use
the configuration. A missing configuration file falls back to the built-in
defaults. The build checks the entire file before starting LaTeX and reports
invalid syntax, duplicate or unknown keys, unknown paths, invalid values, and
options unsupported by the specified source.

```yaml
defaults:
  language: en
  accent_color: "#195755"
  show_finger_numbers: false
  fretboard_labels: notes
documents:
  guitar/chords/6-string-standard-tuning.tex:
    show_finger_numbers: true
  guitar/fretboard/6-string-fretboard.tex:
    language: ru
    fretboard_labels: octaves
```

With these settings, `just build` produces numbered chords in English and
the Russian fretboard map with octave numbers. `just build en false` selects
English for all documents and plain dots for the chord chart. The fretboard
map still uses octave numbers. `just build-fretboard en notes` explicitly
selects English and note names for that map.

`just build-all` always builds both languages and both fretboard label modes.
It uses the configured finger-number setting unless an argument overrides it.

`defaults.accent_color` sets the accent for standalone PDFs and for the contents
page and sections of the combined PDF. It applies to both languages and all chart
variants. Keep the quotes so YAML reads the leading `#` as part of the string.
Rerun the build after changing the color to update the PDFs at the same paths.
Direct LuaLaTeX builds use the TeX default of `#195755`.

### Combined PDF

```sh
just build-book
just build-book en
just build-book ru
```

The book uses its explicit language argument, then `defaults.language`, then
`en`. This language applies to every section, the bookmarks, and the metadata.
Per-document language settings apply to standalone PDFs. The book still uses
the effective finger-number and fretboard options for its sections.
The output is `build/music-reference.en.pdf` or `build/music-reference.ru.pdf`.
Changing a section variant, the accent color, or the contents setting rebuilds
the book at the same path without a clean build.

By default, both languages start with a landscape A4 contents page. It groups
documents by topic, with each indented entry showing and linking to the
document's starting page in the combined PDF.
The `book.table_of_contents` setting accepts the YAML booleans `true` and `false`.
It defaults to `true` when the key or `build.yaml` is absent. To omit the page,
add this to `build.yaml`.

```yaml
book:
  table_of_contents: false
```

With `false`, the first reference section starts on page 1 and the grouped
bookmarks remain available. The setting applies to `just build-book` in both
languages. For a print check, select A4 at 100% / actual size and match each
page's orientation.

The build compiles the selected individual variants and includes each once in
the order defined in [latexmkrc](latexmkrc). The registry supplies the groups,
titles, and order for both the contents page and the bookmarks. Each group
bookmark opens the first document in the group.
LuaLaTeX runs [the book wrapper](book/music-reference.tex).
`pdfpages` inserts the pages at their original sizes, and `newpax` restores
clickable links. Links between book sections open the corresponding pages.
The separate PDFs link to the matching sections of the language's README.
The `build/` directory contains the books and their intermediate files.

### Release PDFs

Build the release PDFs from a fresh checkout of the release commit.

```sh
just build-release
```

The recipe uses the repository defaults and collects ten PDFs in
`build/release/`. Each name below has an `.en.pdf` and a `.ru.pdf` edition.

| Asset name stem | Contents |
| --- | --- |
| `music-reference` | Combined book |
| `guitar-chords` | Standard-tuning guitar chord chart with finger numbers |
| `guitar-fretboard` | Guitar fretboard map with note names |
| `guitar-scale-atlas` | Standalone [guitar scale and pentatonic atlas](#guitar-scale-and-pentatonic-atlas) |
| `practice-worksheets` | All nine [music practice worksheets](#music-practice-worksheets) |

Check the book bookmarks and links and the standalone page sizes. The chord
chart, fretboard map, and atlas use landscape A4. Match the orientation in
the worksheet page table when printing individual templates at 100% / actual size.

All PDF download links in both READMEs use the latest release. Attach all ten
PDFs to the GitHub Release for the tag and mark it as latest. After publishing,
open each download link and verify that it returns the correct document and
language. Keep generated PDFs out of Git tracking.

### Individual PDFs

English is the default language. `latexmk` performs repeat passes automatically
and checks whether a document needs rebuilding. Repeating `just build` after a
successful build reuses up-to-date results.

PDFs are written next to each document's TeX source. For the guitar chord chart,
the resulting files appear in `guitar/chords`.

| File | Contents |
| --- | --- |
| `6-string-standard-tuning.en.pdf` | English chart |
| `6-string-standard-tuning.ru.pdf` | Russian chart |
| `6-string-standard-tuning.en-dots.pdf` | English chart without finger numbers |
| `6-string-standard-tuning.ru-dots.pdf` | Russian chart without finger numbers |

The note-frequency chart is written to `theory/pitch`.

| File | Contents |
| --- | --- |
| `note-frequencies.en.pdf` | English note-frequency chart |
| `note-frequencies.ru.pdf` | Russian note-frequency chart |

Each language version is one landscape A4 page covering C0-B10, with the
conventional 20 Hz-20 kHz hearing interval highlighted. Select A4 landscape and
100% / actual size when checking print legibility and the black-and-white legend.
Check the shared endpoint markers and the legend's instrument configurations,
tunings, and conditional double-bass upper bound as well.

Finger numbers are shown by default. The optional second argument of `just build`
is `true` or `false`; `just build-all` accepts the same argument after its name.
For example:

```sh
just build ru false
just build-all false
```

The `false` variants use the `-dots` suffix and keep the numbered PDFs separate.
Only finger numbers inside dots, including dots on barres, are hidden. Dots,
barres, fret numbers, and open/muted string markings stay in place. The legend
describes plain dots instead of finger numbers.

The note-frequency chart always uses its standard language-specific filename.

For a direct LuaLaTeX build of the guitar chart, define `\ShowFingerNumbers` as
`false` before loading the source. Its default is `true`. Invalid language or
finger-number values stop the build with an error.

Each guitar chord PDF contains two landscape A4 pages and 96 chord diagrams in total.
Open the PDF in a viewer and check the language, symbols, finger numbers, and
page layout.
For a print check, select A4 landscape and 100% / actual size.

### Guitar fretboard map

The four PDFs in `guitar/fretboard` each use one landscape A4 page and share
the same grid.

| File | Contents |
| --- | --- |
| `6-string-fretboard.en.pdf` | English, note names |
| `6-string-fretboard.en-octaves.pdf` | English, note names with sounding octave numbers |
| `6-string-fretboard.ru.pdf` | Russian, note names |
| `6-string-fretboard.ru-octaves.pdf` | Russian, note names with sounding octave numbers |

`just build-all` builds all four PDFs. `just build` and `just build ru` use the
configured labels. To build just the map, pass the language and label mode to
`just build-fretboard` or omit them to use the configuration.

```sh
just build-fretboard en notes
just build-fretboard en octaves
just build-fretboard ru notes
just build-fretboard ru octaves
```

Direct LuaLaTeX builds default to `en` and `notes`. Set `\ChartLanguage` and
`\FretboardLabels` before loading the source. Use `notes` or `octaves` for
the labels. In a print check, use A4 landscape and 100% / actual size in both
color and grayscale. Check all fret labels and accidentals, the nut line
after column 0, and the outline around fret 12.

### Musical intervals

The interval reference in `theory/intervals` uses two landscape A4 pages per
language.

| File | Contents |
| --- | --- |
| `intervals.en.pdf` | English interval reference |
| `intervals.ru.pdf` | Russian interval reference |

`just build-all` builds both PDFs. `just build` and `just build ru` build the
selected language. To build only the reference, use:

```sh
just build-intervals en
just build-intervals ru
```

The default is `en`. For direct LuaLaTeX builds, set `\ChartLanguage` to `en`
or `ru` before loading the source. Each language has one PDF regardless of the
chord chart's finger-number setting.

For print verification, select A4 landscape and 100% / actual size. Check both
pages in color and grayscale for legible accidentals and fret labels, and for
clear starting and target markers.

### Chord construction

The chord construction reference in `theory/harmony` uses one landscape A4 page
per language.

| File | Contents |
| --- | --- |
| `chord-construction.en.pdf` | English chord construction reference |
| `chord-construction.ru.pdf` | Russian chord construction reference |

`just build-all` builds both PDFs. `just build` and `just build ru` build the
selected language. The standalone recipe accepts the same language options.

```sh
just build-chord-construction en
just build-chord-construction ru
```

The default is `en`. For direct LuaLaTeX builds, set `\ChartLanguage` to `en`
or `ru` before loading the shared source. Each language has one PDF regardless
of the guitar chord chart's finger-number setting.

For print verification, select A4 landscape and 100% / actual size. Check each
language in color and grayscale, especially the chord symbols, flats, sharps,
and the double flat in `Cdim7`.

### Circle of fifths

The reference in `theory/keys` uses one landscape A4 page per language.
`just build-all` generates both PDFs. To build just this reference, use

```sh
just build-circle-of-fifths en
just build-circle-of-fifths ru
```

The files are `circle-of-fifths.en.pdf` and `circle-of-fifths.ru.pdf`. For print
verification, select A4 landscape and 100% / actual size. In both color and
grayscale, check the labels and signatures in the three shared sectors and
the accidental lists in the table.

### Chords in major and minor keys

The [shared TeX source](theory/harmony/chords-in-keys.tex) produces two landscape
A4 pages per language, one for major and one for natural minor. `just build-all`
generates both PDFs. To build just this reference, use

```sh
just build-chords-in-keys en
just build-chords-in-keys ru
```

The files are `chords-in-keys.en.pdf` and `chords-in-keys.ru.pdf`. For print
verification, select A4 landscape and 100% / actual size. In color and grayscale,
check the Roman numerals, accidentals in the six- and seven-sign rows, chord
symbols, and the layout of the worked examples in both languages.

### Scale and pentatonic construction

The [shared TeX source](theory/scales/scale-construction.tex) produces one
landscape A4 page per language. `just build-all` builds both PDFs. To build
only this reference, run

```sh
just build-scale-construction en
just build-scale-construction ru
```

The files are `scale-construction.en.pdf` and `scale-construction.ru.pdf`.
For print verification, select landscape A4 at 100% / actual size. In color
and grayscale, check the degree formulas, flats, closing steps, examples,
and links.

### Guitar scale maps

The [shared TeX source](guitar/scales/major-natural-minor.tex) produces three
landscape A4 sheets per language. The overview maps both scales across frets
1–24, followed by one sheet per scale with five closed CAGED windows and a
transposed example. The book places the maps after the scale construction
reference.

```sh
just build-guitar-scales en
just build-guitar-scales ru
```

The files are `major-natural-minor.en.pdf` and `major-natural-minor.ru.pdf`.
`just build-all` builds both. For direct LuaLaTeX builds, set
`\ChartLanguage` to `en` (default) or `ru`. For print verification, use
landscape A4 at 100% / actual size. In color and grayscale, check fret
numbers, degree symbols, square tonic markers, and overlaps in the overview.

### Guitar pentatonic maps

The [shared TeX source](guitar/scales/major-minor-pentatonic.tex) produces three
landscape A4 sheets per language. It uses the same CAGED windows as the
seven-note scale maps and follows them in the book.

```sh
just build-guitar-pentatonics en
just build-guitar-pentatonics ru
```

The files are `major-minor-pentatonic.en.pdf` and `major-minor-pentatonic.ru.pdf`.
`just build-all` builds both. At 100% / actual size, check the degree
symbols, square tonic markers, shared notes, and transposition examples in
color and grayscale, and verify the overview links.

### Guitar maps for a selected key pair

Pass the language followed by the major tonic. The recipe selects the
relative minor and builds all four maps as two three-page PDFs, one for the
seven-note scales and one for the pentatonics.

```sh
just build-guitar-maps en D-flat
just build-guitar-maps ru F-sharp
```

With no arguments, the recipe uses the configured default language (English
on a clean checkout) and the C major / A minor pair. Use one of the following tonic names.

```text
C C-sharp D-flat D E-flat E F F-sharp G-flat G A-flat A B-flat B C-flat
```

The enharmonic pairs C♯ / D♭, F♯ / G♭ and B / C♭ share fret positions and
use the note spelling of the selected key. Each position card shows a full
closed window within frets 1–24. When a transposed window would extend past
fret 24, the whole card moves down an octave. The overview shows the visible
part of each octave copy at the edges.

The D-flat example writes `major-natural-minor.en-D-flat.pdf` and
`major-minor-pentatonic.en-D-flat.pdf` in `guitar/scales/`. The C pair uses
the standard filenames. `just build-all` and both `just build-book` variants
use C major and A minor for these teaching maps.

Run `just check-guitar-maps` to validate all four scale types, tuning,
degrees, spellings, and CAGED positions for all 12 pairs and their supported
enharmonic variants. CI runs this check.

### Guitar scale and pentatonic atlas

The [shared TeX source](guitar/scales/guitar-scale-atlas.tex) uses the same
map data and layouts as the individual sheets.

```sh
just build-guitar-scale-atlas en
just build-guitar-scale-atlas ru
```

The standalone files are `guitar/scales/guitar-scale-atlas.en.pdf` and
`guitar/scales/guitar-scale-atlas.ru.pdf`. `just build-all` builds both
editions, and `just build-release` also collects them in `build/release/`.
The combined books use the C major and A minor teaching maps.

The first page lists 12 relative key pairs in chromatic order from C.
Each pair has six sheets with overviews and five CAGED positions for
the major, natural minor, major pentatonic and minor pentatonic scales.
The charts use the first spelling listed for each pair. The index and PDF
bookmarks open the first sheet for that pair. The footer on each sheet links
back to the index and shows its PDF page number.

Print the range shown in the index on landscape A4 at 100% / actual size.
Check the fret and degree labels, accidental symbols and tonic markers in
both languages, in color and grayscale.

### Guitar triad inversions

Each PDF in `guitar/triads` has two landscape A4 pages, one for C and one for Cm.
The charts use compact closed shapes at the lowest available frets and label
chord degrees beside each dot.

Run `just check-triad-inversions` to verify the chord tones and bass note of all
24 shapes. CI runs the same check before building the release PDFs.

| File | Contents |
| --- | --- |
| `triad-inversions.en.pdf` | English guitar triad inversion charts |
| `triad-inversions.ru.pdf` | Russian guitar triad inversion charts |

`just build-all` builds both PDFs. To build just these charts, run the recipe
with the desired language.

```sh
just build-triads en
just build-triads ru
```

The default is `en`. For direct LuaLaTeX builds, set `\ChartLanguage` to `en`
or `ru` before loading the shared source. Each language has one PDF regardless
of the guitar chord chart's finger-number setting.

For print verification, select A4 landscape and 100% / actual size. Check both
pages in each language in color and grayscale, especially the degree labels,
fret numbers, string numbers, and muted-string marks.

### Scales and chord tones

The [shared TeX source](guitar/improvisation/scales-and-chord-tones.tex) produces
two landscape A4 sheets per language. The book places them after the triad
inversion charts, following the scale and pentatonic maps.

```sh
just build-guitar-improvisation en
just build-guitar-improvisation ru
```

The files are `scales-and-chord-tones.en.pdf` and `scales-and-chord-tones.ru.pdf`.
`just build-all` builds both. For print verification, use landscape A4 at
100% / actual size. Check the chord badges, target and passing labels, staff
and tablature alignment, and links in color and grayscale.

The two examples use four MP3s in [the audio directory](guitar/improvisation/audio).
The PDFs link to these files on the public `main` branch. Keep their paths stable
so links in published PDFs continue to work. All four tracks are by Sergey
Zhunkov under [CC BY 4.0](LICENSE).

After changing the phrases, regenerate the MP3s from the shared note and chord
data with TeX Live's `texlua` and FFmpeg with the `libmp3lame` encoder.

```sh
just build-practice-audio
```

Check that each demo matches the score and that its accompaniment-only version
has the same tempo and chord changes. Open both links on each example page in
the standalone PDFs and in both books. After the files reach `main`, verify
playback of all four downloads.

### Rhythm and meter

The [shared TeX source](theory/rhythm/rhythm-and-meter.tex) produces two
landscape A4 sheets per language. The book places them after the interval
reference, before chord construction.

```sh
just build-rhythm en
just build-rhythm ru
```

The files are `rhythm-and-meter.en.pdf` and `rhythm-and-meter.ru.pdf`.
`just build-all` builds both. Use A4 landscape at 100% / actual size to
check note and rest symbols, beam grouping, count alignment, and the answer
key. Check both languages in grayscale as well as color.

### Transposition

The [shared TeX source](theory/transposition/transposition.tex) produces two
landscape A4 sheets per language. In the book they follow the reference for
chords in major and minor keys.

```sh
just build-transposition en
just build-transposition ru
```

The files are `transposition.en.pdf` and `transposition.ru.pdf`.
`just build-all` builds both. Check table alignment, staff accidentals, beam
grouping, and chord symbols at 100% / actual size on landscape A4 in color and
grayscale. Check the reference links in the sheets and in both books.

### Guitar capo

The [shared TeX source](guitar/capo/capo.tex) produces two landscape A4 sheets
per language. In the book they follow the transposition reference.

```sh
just build-capo en
just build-capo ru
```

The files are `capo.en.pdf` and `capo.ru.pdf`. `just build-all` builds both.
Check the shape columns, capo fret rows, accidentals, and progression labels
at 100% / actual size on landscape A4 in color and grayscale. Check that the
reference links open the related sections in both books.

### Music practice worksheets

The [shared TeX source](practice/worksheets/worksheets.tex) produces
`worksheets.en.pdf` and `worksheets.ru.pdf` beside the source. `just build-all`
builds both. To build only the worksheet collection, use one of these commands.

```sh
just build-worksheets en
just build-worksheets ru
```

For a direct LuaLaTeX build, set `\ChartLanguage` to `en` (default) or `ru`.
Each template occupies one A4 page. Use this page order to print
individual sheets from either standalone PDF.

| Page | Template | Orientation |
| --- | --- | --- |
| 1 | Music staff | Landscape |
| 2 | Music staff | Portrait |
| 3 | Guitar tablature | Landscape |
| 4 | Guitar tablature | Portrait |
| 5 | Staff and tablature | Landscape |
| 6 | Staff and tablature | Portrait |
| 7 | Chord grids | Landscape |
| 8 | Chord grids | Portrait |
| 9 | Fretboard diagrams | Landscape |

On sheets 1–6, use the centered line for the title and the lower-right line
for your page number. On the tablature, string 1 (thinnest) is at the top and
string 6 is at the bottom. On the combined sheet, align each note with its
fret number vertically.

On sheets 7–8, the chord grids run from string 6 on the left to string 1 on the
right. Write the chord name on the line above the grid and its starting fret
on the short line beside the first row. Mark open and muted strings between
the name line and the grid.

On sheet 9, write the tuning next to the string numbers. Use the long line
above each diagram for its name and the short line on the right for its
starting fret. There is room for fret numbers just above the grid.

In the combined PDF, expand the **Appendix: Music practice worksheets**
bookmark, open the desired template, and print the current page. To print a
range, use the book's page numbers shown in the viewer. Select A4 at 100% /
actual size and match the selected page orientation. For a grayscale print
check, use pencil to try writing notation symbols, two-digit fret numbers,
and diagram annotations. Check that the grid lines are visible and the
margins leave room to write.

### Cleaning build files

LaTeX and `latexmk` also create `.aux`, `.log`, `.out`, `.fls`, and `.fdb_latexmk`
files with the same job name. The `.log` file records errors and warnings. These
auxiliary files are covered by `.gitignore` and removed by the cleanup command.
Cleanup also removes temporary recorder files named `lualatex<digits>.fls`
left by failed engine startup, only in registered documents' directories.
PDFs and TeX sources are preserved.

```sh
just clean
```

The guitar chart uses fixed 6.8-point finger numbers with thicker strokes for print
readability. Font size and weight are part of the document's layout and do not
require build parameters.

### Adding a document

Register each document in its group in `@book_groups` in [`latexmkrc`](latexmkrc)
with its repository-relative TeX path, reference anchor, English and Russian
titles, and any supported variant keys. All registered documents support
`language` through `\ChartLanguage` and define `ChartAccent` from the HTML
color macro `\ChartAccentHex`, with a fallback of `195755` for direct builds.
Documents with fingerings can declare `show_finger_numbers` and use
`\ShowFingerNumbers` (`true` or `false`).
The registry also supplies the flat `@documents` list and `@default_files`
for latexmk and cleanup. Add a document’s anchor to `%standalone_only`
when it should be built separately from the combined books.

## Troubleshooting

| Symptom | Action |
| --- | --- |
| `just` or `latexmk` is unavailable | Install the tool using the platform instructions above, open a new shell, and check its executable path. |
| `lualatex` is unavailable | Open a new shell and check the executable path. On Windows, check the TeX Live installer search-path option. On Linux, use the binary directory reported by the upstream installer if you installed TeX Live that way. |
| A `.sty` file or Babel locale is missing | Use `kpsewhich` to check the file. Install its package through TeX Live Manager / MacTeX's TeX Live Utility, or through the Linux distribution's package manager (`apt`, `dnf`, `emerge`, or `zypper`). |
| DejaVu Sans Condensed cannot be found | Check both `.ttf` files with `kpsewhich` and install the `dejavu` TeX Live package. The source loads these font files from the TeX installation. |
| The TeX source file cannot be found | Check the path in `@book_groups` in `latexmkrc`. Run `just` from the repository root or a directory inside it. |
| Compilation stops with a LaTeX error | Read the first error in the matching `.log` file. Check `lualatex --version` and the packages listed above. |

On macOS, MacTeX exposes its active executables through `/Library/TeX/texbin`. If
the command is unavailable in a new Terminal window, check that directory and your
`PATH` configuration. [MacTeX installation details](https://tug.org/mactex/What_Is_Installed.pdf).

Package updates for a Linux distribution installation are managed through that
distribution's package manager. Upstream TeX Live installations use `tlmgr`.
[Debian TeX Live Manager documentation](https://manpages.debian.org/unstable/texlive-base/tlmgr.1.en.html).

## Verified environment

YAML configuration, the English and Russian variants, both combined PDFs,
direct LuaLaTeX compilation, incremental builds, and cleanup were checked on
macOS with LuaHBTeX 1.21.0 from TeX Live 2025, `latexmk` 4.86a, `just` 1.59.0,
and YAML::PP 0.43.0. Windows and Linux installation instructions were checked
against the supplier documentation. Builds with tools installed directly on
those platforms remain to be verified.
