#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "90bd732301cd737b75075d1dc6819bc5dde50e9c3ab81361c01043c3077b1c2b", "source_sha256": "284ec2c382680f4605fc6954ec4962a60c68e2698a3daa2fc72ac627fbe3a14b", "target_language": "perl5"}
# language.css — portiert nach perl5
# Quelle: css, Projects@abstractions:css/language.css
# Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use Getopt::Long;
use File::Basename;

# Parse command line arguments
my $output_file;
GetOptions('output|o=s' => \$output_file) or die "Usage: $0 [--output FILE]\n";

# Default output file
$output_file //= 'language.css';

# Generate CSS content
my $css = generate_css();

# Write to file
open my $fh, '>', $output_file or die "Cannot open '$output_file': $!";
print $fh $css;
close $fh;

sub generate_css {
    my @rules;

    # Base styles
    push @rules, html_rule();
    push @rules, body_rule();

    # Navigation styles
    push @rules, navbar_rule();
    push @rules, navbar_item_rule();
    push @rules, navbar_logo_rule();
    push @rules, navbar_logo_tm_rule();
    push @rules, navbar_menu_rule();
    push @rules, navbar_start_end_rule();
    push @rules, navbar_dropdown_rule();
    push @rules, navbar_divider_rule();
    push @rules, navbar_has_dropdown_rule();

    # Form elements
    push @rules, field_has_addons_rule();
    push @rules, control_rule();
    push @rules, input_rule();
    push @rules, button_rule();

    # Modal styles
    push @rules, modal_rule();
    push @rules, modal_background_rule();
    push @rules, modal_content_rule();
    push @rules, modal_close_rule();

    # Layout styles
    push @rules, tile_rule();
    push @rules, tile_ancestor_rule();
    push @rules, tile_parent_rule();
    push @rules, tile_is_2_rule();
    push @rules, tile_is_hidden_rule();
    push @rules, section_rule();
    push @rules, container_rule();
    push @rules, columns_rule();
    push @rules, one_col_rule();

    # Content styles
    push @rules, page_header_rule();
    push @rules, page_title_rule();
    push @rules, page_subtitle_rule();
    push @rules, camelia_rule();
    push @rules, raku_h2_rule();
    push @rules, raku_anchor_rule();

    # Footer styles
    push @rules, footer_rule();
    push @rules, level_rule();
    push @rules, level_left_right_rule();
    push @rules, level_item_rule();

    # Toggle switches
    push @rules, chyron_toggle_rule();
    push @rules, chyron_toggle_input_rule();
    push @rules, chyron_toggle_text_rule();
    push @rules, chyron_toggle_on_off_rule();
    push @rules, chyron_toggle_on_rule();
    push @rules, chyron_toggle_off_rule();
    push @rules, centre_toggle_rule();
    push @rules, centre_toggle_input_rule();
    push @rules, centre_toggle_text_rule();
    push @rules, centre_toggle_on_off_rule();
    push @rules, centre_toggle_on_rule();
    push @rules, centre_toggle_off_rule();

    # Search styles
    push @rules, autocomplete_options_rule();
    push @rules, ss_selected_rule();
    push @rules, options_search_controls_rule();

    # Edit button
    push @rules, page_edit_rule();
    push @rules, page_edit_button_rule();

    # Responsive adjustments
    push @rules, responsive_rule();

    return join("\n", @rules) . "\n";
}

sub html_rule {
    return <<'CSS';
/* abstraction-provenance: {"artifact_sha256": "b0a58ce2ef77f0cb611635f6e0b3487157c5206699dab86314850b15197ec634", "source_sha256": "0f3530ed5a95fa71241e65119ede0362d09d6dbde8fbabfc84d844298613edb6", "target_language": "css"} */
/* language.html — portiert nach css */
/* Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/raku/language.html */
/* auch in: OpenClaw@gateway2:skills/scripting-utils/references/raku/language.html */
/* Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py */

/* Base styles from HTML document */
html {
    scroll-padding-top: 60px;
}
CSS
}

sub body_rule {
    return <<'CSS';
body {
    font-family: Arial, sans-serif;
    margin: 0;
    padding: 0;
    background-color: #fff;
    color: #333;
}
CSS
}

sub navbar_rule {
    return <<'CSS';
.navbar {
    position: fixed;
    top: 0;
    width: 100%;
    background-color: #333;
    z-index: 1000;
    display: flex;
    flex-wrap: wrap;
    align-items: center;
    justify-content: space-between;
}
CSS
}

sub navbar_item_rule {
    return <<'CSS';
.navbar-item {
    padding: 0.5rem 1rem;
}
CSS
}

sub navbar_logo_rule {
    return <<'CSS';
.navbar-logo {
    display: flex;
    align-items: center;
}
CSS
}

sub navbar_logo_tm_rule {
    return <<'CSS';
.navbar-logo-tm {
    font-size: 0.8rem;
    margin-left: 0.5rem;
    color: #fff;
}
CSS
}

sub navbar_menu_rule {
    return <<'CSS';
.navbar-menu {
    display: flex;
    flex-grow: 1;
    justify-content: space-between;
}
CSS
}

sub navbar_start_end_rule {
    return <<'CSS';
.navbar-start, .navbar-end {
    display: flex;
    align-items: center;
}
CSS
}

sub navbar_dropdown_rule {
    return <<'CSS';
.navbar-dropdown {
    background-color: #333;
    border-radius: 4px;
    display: none;
    min-width: 160px;
    position: absolute;
    z-index: 1;
}

.navbar-dropdown.is-right {
    right: 0;
}

.navbar-dropdown.is-rounded {
    border-radius: 4px;
}

.navbar-link:hover + .navbar-dropdown,
.navbar-dropdown:hover {
    display: block;
}
CSS
}

sub navbar_divider_rule {
    return <<'CSS';
.navbar-divider {
    background-color: #666;
    border: none;
    height: 1px;
    margin: 0.5rem 0;
}
CSS
}

sub navbar_has_dropdown_rule {
    return <<'CSS';
.navbar-item.has-dropdown {
    position: relative;
}

.navbar-item.has-dropdown:hover .navbar-dropdown {
    display: block;
}
CSS
}

sub field_has_addons_rule {
    return <<'CSS';
.field.has-addons {
    display: flex;
}
CSS
}

sub control_rule {
    return <<'CSS';
.control {
    position: relative;
}
CSS
}

sub input_rule {
    return <<'CSS';
.input {
    padding: 0.5rem;
    border: 1px solid #ccc;
    border-radius: 4px;
}
CSS
}

sub button_rule {
    return <<'CSS';
.button {
    padding: 0.5rem 1rem;
    background-color: #007bff;
    color: white;
    border: none;
    border-radius: 4px;
    cursor: pointer;
}

.button:hover {
    background-color: #0056b3;
}
CSS
}

sub modal_rule {
    return <<'CSS';
.modal {
    display: none;
    position: fixed;
    z-index: 1001;
    left: 0;
    top: 0;
    width: 100%;
    height: 100%;
    overflow: auto;
    background-color: rgba(0,0,0,0.4);
}
CSS
}

sub modal_background_rule {
    return <<'CSS';
.modal-background {
    position: fixed;
    top: 0;
    left: 0;
    width: 100%;
    height: 100%;
    background-color: rgba(0,0,0,0.4);
}
CSS
}

sub modal_content_rule {
    return <<'CSS';
.modal-content {
    background-color: #fefefe;
    margin: 15% auto;
    padding: 20px;
    border: 1px solid #888;
    width: 80%;
    max-width: 600px;
    border-radius: 4px;
}
CSS
}

sub modal_close_rule {
    return <<'CSS';
.modal-close {
    color: #aaa;
    float: right;
    font-size: 28px;
    font-weight: bold;
    cursor: pointer;
}

.modal-close:hover,
.modal-close:focus {
    color: black;
}
CSS
}

sub tile_rule {
    return <<'CSS';
.tile {
    display: flex;
    flex-wrap: wrap;
}
CSS
}

sub tile_ancestor_rule {
    return <<'CSS';
.tile.is-ancestor {
    margin: 0 -0.75rem;
}
CSS
}

sub tile_parent_rule {
    return <<'CSS';
.tile.is-parent {
    padding: 0.75rem;
}
CSS
}

sub tile_is_2_rule {
    return <<'CSS';
.tile.is-2 {
    flex: none;
    width: 16.66667%;
}
CSS
}

sub tile_is_hidden_rule {
    return <<'CSS';
.tile.is-hidden {
    display: none;
}
CSS
}

sub section_rule {
    return <<'CSS';
.section {
    padding: 3rem 0;
}
CSS
}

sub container_rule {
    return <<'CSS';
.container {
    max-width: 1200px;
    margin: 0 auto;
    padding: 0 1rem;
}
CSS
}

sub columns_rule {
    return <<'CSS';
.columns {
    display: flex;
    flex-wrap: wrap;
}
CSS
}

sub one_col_rule {
    return <<'CSS';
.one-col {
    width: 100%;
}
CSS
}

sub page_header_rule {
    return <<'CSS';
.page-header {
    text-align: center;
    padding: 2rem 0;
}
CSS
}

sub page_title_rule {
    return <<'CSS';
.page-title {
    font-size: 2.5rem;
    font-weight: bold;
    margin-bottom: 1rem;
}
CSS
}

sub page_subtitle_rule {
    return <<'CSS';
.page-subtitle {
    font-size: 1.2rem;
    color: #666;
}
CSS
}

sub camelia_rule {
    return <<'CSS';
.camelia {
    display: block;
    margin: 2rem auto;
    max-width: 300px;
    height: auto;
}
CSS
}

sub raku_h2_rule {
    return <<'CSS';
.raku-h2 {
    font-size: 2rem;
    margin: 2rem 0 1rem 0;
    color: #333;
}
CSS
}

sub raku_anchor_rule {
    return <<'CSS';
.raku-anchor {
    text-decoration: none;
    color: #007bff;
    margin-left: 0.5rem;
}

.raku-anchor:hover {
    text-decoration: underline;
}
CSS
}

sub footer_rule {
    return <<'CSS';
.footer {
    background-color: #f8f9fa;
    padding: 2rem 0;
    border-top: 1px solid #dee2e6;
}
CSS
}

sub level_rule {
    return <<'CSS';
.level {
    display: flex;
    justify-content: space-between;
    align-items: center;
}
CSS
}

sub level_left_right_rule {
    return <<'CSS';
.level-left, .level-right {
    display: flex;
    align-items: center;
}
CSS
}

sub level_item_rule {
    return <<'CSS';
.level-item {
    margin: 0 1rem;
}
CSS
}

sub chyron_toggle_rule {
    return <<'CSS';
.chyronToggle, .centreToggle {
    display: inline-block;
    position: relative;
    width: var(--switch-width, 8em);
    height: 2em;
    background-color: #ddd;
    border-radius: 1em;
    cursor: pointer;
}
CSS
}

sub chyron_toggle_input_rule {
    return <<'CSS';
.chyronToggle input, .centreToggle input {
    opacity: 0;
    width: 0;
    height: 0;
}
CSS
}

sub chyron_toggle_text_rule {
    return <<'CSS';
.chyronToggle .text, .centreToggle .text {
    position: absolute;
    top: 50%;
    left: 50%;
    transform: translate(-50%, -50%);
    font-size: 0.8rem;
    font-weight: bold;
    color: #333;
}
CSS
}

sub chyron_toggle_on_off_rule {
    return <<'CSS';
.chyronToggle .on, .chyronToggle .off,
.centreToggle .on, .centreToggle .off {
    position: absolute;
    top: 50%;
    transform: translateY(-50%);
    font-size: 0.7rem;
    color: #666;
}
CSS
}

sub chyron_toggle_on_rule {
    return <<'CSS';
.chyronToggle .on, .centreToggle .on {
    left: 0.5em;
}
CSS
}

sub chyron_toggle_off_rule {
    return <<'CSS';
.chyronToggle .off, .centreToggle .off {
    right: 0.5em;
}
CSS
}

sub autocomplete_options_rule {
    return <<'CSS';
.autoComplete_options {
    position: relative;
}
CSS
}

sub ss_selected_rule {
    return <<'CSS';
.ss-selected {
    font-weight: bold;
    color: #007bff;
}
CSS
}

sub options_search_controls_rule {
    return <<'CSS';
.options-search-controls {
    display: flex;
    flex-direction: column;
    gap: 1rem;
}
CSS
}

sub page_edit_rule {
    return <<'CSS';
.page-edit {
    position: absolute;
    top: 1rem;
    right: 1rem;
    z-index: 100;
}
CSS
}

sub page_edit_button_rule {
    return <<'CSS';
.page-edit-button {
    background-color: #007bff;
    color: white;
    border: none;
    border-radius: 4px;
    padding: 0.5rem;
    cursor: pointer;
    text-decoration: none;
    display: inline-block;
}

.page-edit-button:hover {
    background-color: #0056b3;
}
CSS
}

sub icon_rule {
    return <<'CSS';
.icon {
    display: inline-block;
}
CSS
}

sub responsive_rule {
    return <<'CSS';
/* Responsive adjustments */
@media screen and (max-width: 768px) {
    .navbar-menu {
        flex-direction: column;
    }
    
    .navbar-start, .navbar-end {
        flex-direction: column;
        align-items: flex-start;
    }
    
    .tile.is-2 {
        width: 100%;
    }
}
CSS
}
