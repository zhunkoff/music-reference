# Copyright (c) 2026 Sergey Zhunkov.
# SPDX-License-Identifier: CC-BY-4.0

use strict;
use warnings;
use HTML::Parser ();

our @documents;  # Loaded by latexmk from latexmkrc.

sub read_anchor_counts {
    my ($readme) = @_;
    my %counts;
    my $parser = HTML::Parser->new(api_version => 3);
    $parser->handler(start => sub {
        my ($tag, $attributes) = @_;
        my %anchors = map { $_ => 1 } grep { defined $_ && /\Aref-/ }
            ($attributes->{id}, $tag eq 'a' ? $attributes->{name} : undef);
        $counts{$_}++ for keys %anchors;
    }, 'tagname, attr');

    # Preserve raw HTML anchors and let Markdown escape examples in code.
    open my $html, '-|', 'cmark-gfm', '--unsafe', $readme
        or die "$readme: cannot start cmark-gfm: $!\n";
    $parser->parse_file($html)
        or die "$readme: cannot read rendered HTML: $!\n";
    close $html or die "$readme: cmark-gfm failed\n";
    return %counts;
}

sub check_readme_anchors {
    my %expected = map { ('ref-' . $_->[1]) => 1 } @documents;
    my @errors;
    for my $readme (qw(README.md README.ru.md)) {
        my %counts = read_anchor_counts($readme);
        for my $anchor (sort keys %expected) {
            my $count = delete $counts{$anchor} // 0;
            if ($count == 0) {
                push @errors, "$readme: missing anchor '$anchor'";
            } elsif ($count > 1) {
                push @errors, "$readme: duplicate anchor '$anchor' ($count occurrences)";
            }
        }
        for my $anchor (sort keys %counts) {
            push @errors, "$readme: unregistered anchor '$anchor'";
        }
    }

    if (@errors) {
        print STDERR "$_\n" for @errors;
        exit 1;
    }
    print "README anchors match the document registry.\n";
    exit 0;
}

1;
