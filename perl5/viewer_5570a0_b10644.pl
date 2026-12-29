#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "247328417b840c3f50ecb6b30c5cae89dcdce55d2b89dd0150b32093aacfe321", "source_sha256": "b106449fde0ed210b069d125fd0b17bb17d8c11ecc40e2a91f92e132ccb39c0a", "target_language": "perl5"}
# viewer_5570a0.css — portiert nach perl5
# Quelle: css, Projects@abstractions:css/viewer_5570a0.css
# Erzeugt: 2026-12-29 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use utf8;
use open qw(:std :utf8);
use Getopt::Long qw(GetOptions);
use Pod::Usage qw(pod2usage);

my $output_file = '-';
GetOptions(
    'output|o=s' => \$output_file,
    'help|h'     => sub { pod2usage(-verbose => 1) },
) or pod2usage(2);

my $fh;
if ($output_file eq '-') {
    $fh = *STDOUT;
} else {
    open $fh, '>', $output_file or die "Cannot open $output_file: $!";
}

my $css = build_css();
print $fh $css;
close $fh unless $fh == *STDOUT;

sub build_css {
    my @lines;

    push @lines, '/* abstraction-provenance: {"artifact_sha256": "c7a24390f749e18a210d8054e6335a7e46f588cf67f40621b9a7d87ee306b320", "source_sha256": "5570a085b07264d54b79f629da25edf9cfb15064a4cbbe97186e123bc07bcc14", "target_language": "css"} */';
    push @lines, '/* viewer.html — portiert nach css */';
    push @lines, '/* Quelle: html, Projects@Telegram-Monitor:public/viewer.html */';
    push @lines, '/* Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py */';
    push @lines, '';

    # :root custom properties
    push @lines, ':root{';
    push @lines, '  --bg:#0f1115; --card:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;';
    push @lines, '  --tt:#fe2c55; --ok:#22c55e; --warn:#f59e0b;';
    push @lines, '  color-scheme: dark;';
    push @lines, '}';
    push @lines, '';

    # Light color scheme media query
    push @lines, '@media (prefers-color-scheme: light){';
    push @lines, '  :root{ --bg:#f6f7f9; --card:#fff; --line:#e3e6ea; --text:#16191d; --muted:#6b7280; }';
    push @lines, '}';
    push @lines, '';

    # Universal selector
    push @lines, '*{box-sizing:border-box}';
    push @lines, '';

    # body
    push @lines, 'body{margin:0;background:var(--bg);color:var(--text);';
    push @lines, '     font:15px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif}';
    push @lines, '';

    # .wrap
    push @lines, '.wrap{max-width:1180px;margin:0 auto;padding:16px}';
    push @lines, '';

    # header
    push @lines, 'header{display:flex;gap:12px;align-items:center;flex-wrap:wrap;margin-bottom:12px}';
    push @lines, '';

    # h1
    push @lines, 'h1{font-size:17px;margin:0;font-weight:650}';
    push @lines, '';

    # .badge
    push @lines, '.badge{display:inline-flex;align-items:center;gap:6px;font-size:11.5px;font-weight:700;';
    push @lines, '       padding:3px 10px;border-radius:99px;background:#2a2f3a;color:var(--muted)}';
    push @lines, '';

    # .badge.live
    push @lines, '.badge.live{background:var(--tt);color:#fff}';
    push @lines, '';

    # .badge .dot
    push @lines, '.badge .dot{width:6px;height:6px;border-radius:50%;background:currentColor}';
    push @lines, '';

    # .badge.live .dot
    push @lines, '.badge.live .dot{animation:pulse 1.6s infinite}';
    push @lines, '';

    # @keyframes pulse
    push @lines, '@keyframes pulse{0%,100%{opacity:1}50%{opacity:.25}}';
    push @lines, '';

    # input, select, button
    push @lines, 'input,select,button{font:inherit;border-radius:8px;border:1px solid var(--line);';
    push @lines, '                    background:var(--card);color:var(--text);padding:9px 12px}';
    push @lines, '';

    # input
    push @lines, 'input{min-width:220px}';
    push @lines, '';

    # button
    push @lines, 'button{cursor:pointer;font-weight:600}';
    push @lines, '';

    # button.primary
    push @lines, 'button.primary{background:var(--tt);border-color:var(--tt);color:#fff}';
    push @lines, '';

    # .row
    push @lines, '.row{display:flex;gap:8px;flex-wrap:wrap;align-items:center;margin-bottom:10px}';
    push @lines, '';

    # .grid
    push @lines, '.grid{display:grid;grid-template-columns:minmax(0,2fr) minmax(280px,1fr);gap:14px}';
    push @lines, '';

    # Media query for grid
    push @lines, '@media (max-width:900px){ .grid{grid-template-columns:1fr} }';
    push @lines, '';

    # .card
    push @lines, '.card{background:var(--card);border:1px solid var(--line);border-radius:12px;padding:14px}';
    push @lines, '';

    # .player
    push @lines, '.player{position:relative;width:100%;aspect-ratio:9/16;max-height:80vh;background:#000;';
    push @lines, '        border-radius:12px;overflow:hidden;border:1px solid var(--line)}';
    push @lines, '';

    # .player iframe
    push @lines, '.player iframe{position:absolute;inset:0;width:100%;height:100%;border:0}';
    push @lines, '';

    # .ph
    push @lines, '.ph{position:absolute;inset:0;display:flex;flex-direction:column;gap:10px;';
    push @lines, '    align-items:center;justify-content:center;color:var(--muted);text-align:center;padding:26px}';
    push @lines, '';

    # h2
    push @lines, 'h2{font-size:11.5px;text-transform:uppercase;letter-spacing:.05em;color:var(--muted);';
    push @lines, '   margin:0 0 8px;font-weight:650}';
    push @lines, '';

    # .meta
    push @lines, '.meta{color:var(--muted);font-size:13px}';
    push @lines, '';

    # .strong
    push @lines, '.strong{color:var(--text);font-weight:600}';
    push @lines, '';

    # .stream
    push @lines, '.stream{display:flex;gap:10px;padding:6px 0;border-bottom:1px solid var(--line);font-size:13px}';
    push @lines, '';

    # .stream:last-child
    push @lines, '.stream:last-child{border-bottom:0}';
    push @lines, '';

    # .stream .when
    push @lines, '.stream .when{color:var(--muted);white-space:nowrap;font-variant-numeric:tabular-nums}';
    push @lines, '';

    # .stream .t
    push @lines, '.stream .t{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}';
    push @lines, '';

    # .stream.now
    push @lines, '.stream.now{color:var(--tt);font-weight:650}';
    push @lines, '';

    # .hint
    push @lines, '.hint{font-size:12.5px;color:var(--muted);line-height:1.45;margin-top:10px}';
    push @lines, '';

    # a
    push @lines, 'a{color:var(--tt)} a:hover{text-decoration:underline}';
    push @lines, '';

    # code
    push @lines, 'code{background:rgba(127,127,127,.15);padding:1px 5px;border-radius:4px;font-size:12.5px;';
    push @lines, '     font-family:ui-monospace,SFMono-Regular,Menlo,monospace}';
    push @lines, '';

    return join("\n", @lines) . "\n";
}

__END__

=head1 NAME

generate_viewer_css.pl - Generate viewer_5570a0.css from structured Perl data

=head1 SYNOPSIS

  perl generate_viewer_css.pl [--output FILE]

=head1 OPTIONS

  --output, -o FILE   Write CSS to FILE (default: stdout)
  --help, -h          Show this help

=head1 DESCRIPTION

This program generates the viewer_5570a0.css stylesheet programmatically.
It constructs the CSS rules from Perl data structures rather than embedding
the stylesheet as a literal string, making the structure inspectable and
modifiable.

=cut
