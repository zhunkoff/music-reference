# Copyright (c) 2026 Sergey Zhunkov.
# SPDX-License-Identifier: CC-BY-4.0

use strict;
use warnings;
use Encode ();
use File::Basename ();
use File::Path ();
use File::Spec ();
use File::Temp ();
use JSON::PP ();

# Loaded after latexmkrc, which owns the document registry and engine settings.
our (@book_groups, @documents, %standalone_only);

# The defaults match those in the standalone TeX sources.
my %build_options = (
    language            => { macro => 'ChartLanguage', values => [qw(en ru)] },
    show_finger_numbers => { macro => 'ShowFingerNumbers', values => [qw(true false)] },
    fretboard_labels    => { macro => 'FretboardLabels', values => [qw(notes octaves)] },
    accent_color        => { default => '195755' },
);

# Standard major-key spellings accepted by guitar/scales/caged-map-data.lua.
my @guitar_map_keys = qw(C C-sharp D-flat D E-flat E F F-sharp G-flat G A-flat A B-flat B C-flat);
my %guitar_map_documents = map { $_ => 1 } qw(guitar-scale-maps guitar-pentatonic-maps);

sub supported_build_options {
    my ($document) = @_;
    return ('language', @{$document}[4 .. $#$document]);
}

sub validate_build_value {
    my ($name, $value, $location) = @_;
    if ($name eq 'accent_color') {
        die "$location: expected a quoted #RRGGBB color (for example \"#195755\")\n"
            unless defined $value && !ref($value) && $value =~ /\A#([0-9A-Fa-f]{6})\z/;
        return uc $1;
    }

    my @allowed = $name eq 'scale_key' ? @guitar_map_keys : @{$build_options{$name}{values}};
    if (!defined($value) || ref($value) || !grep { $value eq $_ } @allowed) {
        die "$location: expected " . join(' or ', @allowed) . "\n";
    }
    return $value;
}

sub read_yaml_boolean {
    my ($value, $location) = @_;
    die "$location: expected a YAML boolean (true or false)\n"
        unless JSON::PP::is_bool($value);
    return $value ? 1 : 0;
}

sub read_yaml_options {
    my ($mapping, $location, @supported) = @_;
    die "$location: expected a mapping\n" unless ref($mapping) eq 'HASH';

    my %values;
    for my $name (sort keys %$mapping) {
        my $field = "$location.$name";
        die "$field: unknown option\n" unless exists $build_options{$name};
        die "$field: option is unsupported for this source\n"
            unless grep { $name eq $_ } @supported;

        my $value = $mapping->{$name};
        if ($name eq 'show_finger_numbers') {
            $value = read_yaml_boolean($value, $field) ? 'true' : 'false';
        }
        $values{$name} = validate_build_value($name, $value, $field);
    }
    return \%values;
}

sub read_build_config {
    my ($file) = @_;
    my $config = { defaults => {}, documents => {}, book => { table_of_contents => 1 } };
    return $config unless defined $file && (-e $file || -l $file);

    eval { require YAML::PP; YAML::PP->VERSION(0.027); 1 }
        or die "$file: install YAML::PP 0.027 or newer for the Perl used by latexmk.\n$@";
    my $parser = YAML::PP->new(
        schema => ['Core'],
        boolean => 'JSON::PP',
        duplicate_keys => 0,
        cyclic_refs => 'fatal',
    );
    my @yaml_documents = eval { $parser->load_file($file) };
    die "$file: $@" if $@;
    die "$file: expected a single YAML mapping with optional defaults, documents, and book keys\n"
        unless @yaml_documents == 1 && ref($yaml_documents[0]) eq 'HASH';
    my $settings = $yaml_documents[0];

    for my $section (sort keys %$settings) {
        die "$file: unknown top-level key '$section'\n" unless exists $config->{$section};
    }
    if (exists $settings->{defaults}) {
        $config->{defaults} =
            read_yaml_options($settings->{defaults}, "$file: defaults", keys %build_options);
    }
    if (exists $settings->{documents}) {
        my $overrides = $settings->{documents};
        die "$file: documents: expected a mapping\n" unless ref($overrides) eq 'HASH';
        my %registered = map { $_->[0] => $_ } @documents;
        for my $source (sort keys %$overrides) {
            my $location = "$file: documents.$source";
            die "$location: unknown TeX source (see the document registry in latexmkrc)\n"
                unless exists $registered{$source};
            $config->{documents}{$source} =
                read_yaml_options($overrides->{$source}, $location,
                    supported_build_options($registered{$source}));
        }
    }
    if (exists $settings->{book}) {
        my $book = $settings->{book};
        die "$file: book: expected a mapping\n" unless ref($book) eq 'HASH';
        for my $name (sort keys %$book) {
            my $field = "$file: book.$name";
            die "$field: unknown option\n" unless $name eq 'table_of_contents';
            $config->{book}{$name} = read_yaml_boolean($book->{$name}, $field);
        }
    }
    return $config;
}

sub resolve_pdf {
    my ($document, $config, $overrides) = @_;
    my ($source) = @$document;
    my @supported = supported_build_options($document);
    my $per_source = $config->{documents}{$source} // {};
    my %values = map {
        $_ => $overrides->{$_} // $per_source->{$_} // $config->{defaults}{$_}
            // $build_options{$_}{values}[0]
    } @supported;

    my $suffix = $values{language};
    $suffix .= '-dots' if ($values{show_finger_numbers} // 'true') eq 'false';
    $suffix .= '-octaves' if ($values{fretboard_labels} // 'notes') eq 'octaves';
    my $pretex = join '', map { sprintf '\def\%s{%s}', $build_options{$_}{macro}, $values{$_} }
        @supported;
    my $scale_key = $overrides->{scale_key} // 'C';
    if ($guitar_map_documents{$document->[1]} && $scale_key ne 'C') {
        $suffix .= "-$scale_key";
        $pretex .= sprintf '\def\ScaleMajorKey{%s}', $scale_key;
    }
    return {
        document => $document,
        stem => $source =~ s/\.tex\z/.$suffix/r,
        suffix => $suffix,
        pretex => $pretex,
    };
}

sub write_build_file {
    my ($path, $contents) = @_;
    if (open my $existing, '<:raw', $path) {
        local $/;
        my $previous = <$existing>;
        return $path if defined $previous && $previous eq $contents;
    }

    my $directory = File::Basename::dirname($path);
    File::Path::make_path($directory);
    my ($output, $temporary) = File::Temp::tempfile(DIR => $directory, UNLINK => 1);
    binmode $output, ':raw' or die "Cannot set binary mode for $temporary: $!\n";
    print {$output} $contents or die "Cannot write $temporary: $!\n";
    close $output or die "Cannot close $temporary: $!\n";
    rename $temporary, $path or die "Cannot publish $path: $!\n";
    return $path;
}

sub write_book_source {
    my ($language, $show_contents, @plan) = @_;
    my $language_index = $language eq 'en' ? 0 : 1;
    my $document_title_index = $language_index + 2;
    my %stems = map { $_->{document}[1] => $_->{stem} } @plan;
    my $sections = '';
    for my $group (@book_groups) {
        my $group_title = $group->[$language_index];
        my @documents = grep { exists $stems{$_->[1]} } @{$group->[2]};
        next unless @documents;
        my $first_anchor = $documents[0][1];
        $sections .= "\\BookGroup{$first_anchor}{$group_title}%\n";
        for my $document (@documents) {
            my $anchor = $document->[1];
            my $title = $document->[$document_title_index];
            $sections .= "\\BookDocument{$stems{$anchor}}{$anchor}{$title}%\n";
        }
    }
    my $contents_flag = $show_contents ? 'true' : 'false';
    my $contents = "\\def\\ChartLanguage{$language}\n"
        . "\\def\\BookShowContents{$contents_flag}\n"
        . "\\input{accent-color.tex}\n"
        . "\\def\\BookDocuments{%\n$sections}\n"
        . "\\input{../book/music-reference.tex}\n";
    return write_build_file("build/music-reference.$language.tex", Encode::encode('UTF-8', $contents));
}

sub run_latexmk {
    my ($source, $stem, @options) = @_;
    print "Building $stem.pdf\n";
    # Reuse the same Perl and latexmk script, including on TeX Live for Windows.
    my $status = system { $^X } $^X, $0, '-silent', @options, $source;
    die "Cannot start latexmk for $source: $!\n" if $status == -1;
    return if $status == 0;

    # Batch mode keeps the TeX diagnostic in the log instead of printing it.
    my $log_path = "$stem.log";
    if (open my $log, '<', $log_path) {
        my @tail;
        while (my $line = <$log>) {
            push @tail, $line;
            shift @tail if @tail > 40;
        }
        close $log;
        print STDERR "Last lines of $log_path:\n", @tail;
    }
    die "latexmk failed for $source\n";
}

sub build_pdfs {
    my ($target, %arguments) = @_;
    my $config = read_build_config('build.yaml');
    my %cli;
    for my $name (sort keys %arguments) {
        my $value = $arguments{$name};
        next unless defined $value && length $value;
        $cli{$name} = validate_build_value($name, $value, "Command-line $name");
    }
    build_pdf_target($target, $config, \%cli);
    exit 0;
}

sub build_pdf_target {
    my ($target, $config, $options) = @_;
    my %cli = %$options;

    my @plan;
    my $book_language;
    if ($target eq 'all') {
        my @fretboards = grep { $_->[1] eq 'fretboard' } @documents;
        for my $language (qw(en ru)) {
            push @plan, map {
                resolve_pdf($_, $config, { %cli, language => $language, fretboard_labels => 'notes' })
            } @documents;
            push @plan, map {
                resolve_pdf($_, $config, { %cli, language => $language, fretboard_labels => 'octaves' })
            } @fretboards;
        }
    } else {
        if ($target eq 'book' || $target eq 'guitar-maps') {
            $cli{language} //= $config->{defaults}{language} // $build_options{language}{values}[0];
        }
        $book_language = $cli{language} if $target eq 'book';
        my @selected = grep {
            $target eq 'documents' || ($target eq 'book' && !$standalone_only{$_->[1]})
                || $_->[1] eq $target
                || ($target eq 'guitar-maps' && $guitar_map_documents{$_->[1]})
        } @documents;
        die "Unknown build target '$target'\n" unless @selected;
        @plan = map { resolve_pdf($_, $config, \%cli) } @selected;
    }

    # latexmk tracks files read by TeX, but changes to -usepretex alone do not trigger a rebuild.
    my $accent_color = $config->{defaults}{accent_color} // $build_options{accent_color}{default};
    my $accent_source = write_build_file('build/accent-color.tex', "\\def\\ChartAccentHex{$accent_color}%\n");
    for my $pdf (@plan) {
        my $source = $pdf->{document}[0];
        my $accent_input = File::Spec->abs2rel($accent_source, File::Basename::dirname($source));
        $accent_input =~ tr{\\}{/};
        run_latexmk($source, $pdf->{stem},
            "-jobname=%A.$pdf->{suffix}", "-usepretex=$pdf->{pretex}\\input{$accent_input}");
    }
    if (defined $book_language) {
        my $source = write_book_source($book_language, $config->{book}{table_of_contents}, @plan);
        my $stem = $source =~ s/\.tex\z//r;
        run_latexmk($source, $stem);
    }
    return @plan;
}

sub build_release_pdfs {
    # Release assets have fixed standalone variants and ignore local overrides.
    my $config = read_build_config();
    my %release_names = (
        'guitar-chords'        => 'guitar-chords',
        'fretboard'            => 'guitar-fretboard',
        'guitar-scale-atlas'   => 'guitar-scale-atlas',
        'practice-worksheets'  => 'practice-worksheets',
    );
    my %assets;
    for my $language (qw(en ru)) {
        my @plan = build_pdf_target('book', $config, {
            language => $language,
            show_finger_numbers => 'true',
            fretboard_labels => 'notes',
        });
        push @plan, build_pdf_target('guitar-scale-atlas', $config, { language => $language });
        my %stems = map { $_->{document}[1] => $_->{stem} } @plan;
        $assets{"music-reference.$language.pdf"} = "build/music-reference.$language.pdf";
        for my $section (sort keys %release_names) {
            my $stem = $stems{$section} // die "Missing release document '$section'\n";
            $assets{"$release_names{$section}.$language.pdf"} = "$stem.pdf";
        }
    }

    for my $name (sort keys %assets) {
        my $source = $assets{$name};
        open my $pdf, '<:raw', $source or die "Cannot open $source: $!\n";
        my $contents = do { local $/; <$pdf> };
        die "$source: empty PDF\n" unless defined $contents && length $contents;
        close $pdf or die "Cannot close $source: $!\n";
        write_build_file("build/release/$name", $contents);
    }
    exit 0;
}

1;
