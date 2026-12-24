#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "0ddd121bc6728cef2a43c1b2d780faf87913653c65fce454f69ab662d24f40b6", "source_sha256": "f17deae3e31b89fd76d250bd20903b36591af417c97b34d987e923632be9ac37", "target_language": "perl6"}
# index.html — portiert nach perl6
# Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/raku/index.html
# auch in: OpenClaw@gateway2:skills/scripting-utils/references/raku/index.html
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

class HtmlNode {
    has Str $.tag;
    has %.attrs;
    has @.children;
}

sub el(Str:D $tag, *@args --> HtmlNode) {
    my @children = @args;
    my %attrs;

    if @children && @children[*-1] ~~ Associative {
        %attrs = @children.pop;
    }

    HtmlNode.new(:$tag, :%attrs, :@children)
}

sub escape-html(Str:D $value --> Str) {
    $value.subst('&', '&amp;', :g)
          .subst('<', '&lt;', :g)
          .subst('>', '&gt;', :g)
          .subst('"', '&quot;', :g)
}

my %void-tags = set <area base br col embed hr img input link meta param source track wbr>;

sub render($item --> Str) {
    return escape-html($item) if $item ~~ Str;
    return $item.Str unless $item ~~ HtmlNode;

    my $tag = $item.tag;
    my $attributes = $item.attrs.map({ " {$_.key}=\"{escape-html(.value.Str)}\"" }).join;
    my $start = "<$tag$attributes>";

    return $start if %void-tags{$tag}:exists;

    $start ~ $item.children.map({ render($_) }).join ~ "</$tag>"
}

my @head;
@head.push(el('title', 'Raku Documentation | Raku Documentation'));
@head.push(el('meta', %('charset' => 'UTF-8')));
@head.push(el('link', %('href' => '/assets/images/Camelia.ico', 'rel' => 'icon', 'type' => 'image/x-icon')));

my @styles = (
    ['/assets/css/Website.css', ''],
    ['/assets/css/css/filtered-toc-dark.css', 'dark'],
    ['/assets/css/css/filtered-toc-light.css', 'light'],
    ['/assets/css/css/rainbow-dark.css', 'dark'],
    ['/assets/css/css/rainbow-light.css', 'light'],
    ['/assets/css/tm-styling.css', ''],
    ['/assets/css/tm-light.css', 'light'],
    ['/assets/css/tm-dark.css', 'dark'],
    ['/assets/css/all.min.css', ''],
    ['/assets/css/listf-styling-light.css', 'light'],
    ['/assets/css/listf-styling-dark.css', 'dark'],
    ['/assets/css/typegraph-styling.css', ''],
    ['/assets/css/typegraph-dark.css', 'dark'],
    ['/assets/css/typegraph-light.css', 'light'],
    ['/assets/css/css/page-styling-main.css', ''],
    ['/assets/css/css/page-styling-dark.css', 'dark'],
    ['/assets/css/css/page-styling-light.css', 'light'],
    ['/assets/css/css/chyronToggle-dark.css', 'dark'],
    ['/assets/css/css/chyronToggle-light.css', 'light'],
    ['/assets/css/css/centreToggle-dark.css', 'dark'],
    ['/assets/css/css/centreToggle-light.css', 'light'],
    ['/assets/css/css/options-search-light.css', 'light'],
    ['/assets/css/css/options-search-dark.css', 'dark'],
    ['https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.9.0/styles/atom-one-light.min.css', 'light'],
    ['https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.9.0/styles/atom-one-dark.min.css', 'dark'],
    ['https://cdn.jsdelivr.net/npm/@tarekraafat/autocomplete.js@10.2.7/dist/css/autoComplete.min.css', '']
);

for @styles -> @style {
    my %attrs = 'rel' => 'stylesheet', 'href' => @style[0];
    %attrs<title> = @style[1] if @style[1];
    @head.push(el('link', %attrs));
}

@head.push(el('script', %('src' => 'https://ajax.googleapis.com/ajax/libs/jquery/3.6.0/jquery.min.js')));
for (
    '/assets/scripts/all.min.js',
    '/assets/scripts/tableManager.js',
    '/assets/scripts/filter-script.js',
    'https://cdn.jsdelivr.net/npm/fuzzysort@2.0.4/fuzzysort.min.js',
    'https://cdn.jsdelivr.net/npm/@tarekraafat/autocomplete.js@10.2.7/dist/autoComplete.min.js',
    '/assets/scripts/filtered-toc.js',
    'https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.9.0/highlight.min.js',
    'https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.9.0/languages/haskell.min.js',
    '/assets/scripts/options-search.js',
    '/assets/scripts/page-styling.js',
    '/assets/scripts/rainbow.js'
) -> $src {
    @head.push(el('script', %('src' => $src)));
}

my @nav-links = (
    ['/introduction', 'Getting started, Tutorials, Migration guides', 'Introduction'],
    ['/reference', 'Fundamentals, General reference', 'Reference'],
    ['/miscellaneous', 'Programs, Experimental', 'Miscellaneous'],
    ['/types', 'The core types (classes) available', 'Types'],
    ['/routines', 'Searchable table of routines', 'Routines'],
    ['https://raku.org', 'Home page for community', 'Raku'],
    ['https://web.libera.chat/#raku', 'IRC live chat', 'Chat']
);

my @navbar-items;
for @nav-links -> @link {
    my @contents = @link[2] eq 'Raku'
        ?? ['Raku', el('sup', '®')]
        !! [@link[2]];
    @navbar-items.push(el('a', |@contents, %(
        'class' => 'navbar-item',
        'href' => @link[0],
        'title' => @link[1]
    )));
}

my @toggle-options = (
    ['extra', 'Include extra information (Alt-E)', 'Extra info', 'yes', 'no'],
    ['loose', 'Search engine type Strict/Loose (Alt-L)', 'Search type', 'loose', 'strict'],
    ['headings', 'Search in headings (Alt-H)', 'Headings', 'yes', 'no'],
    ['indexed', 'Search indexed items (Alt-I)', 'Indexed', 'yes', 'no'],
    ['composite', 'Search composite pages (Alt-C)', 'Composite', 'yes', 'no'],
    ['primary', 'Search primary sources (Alt-P)', 'Primary', 'yes', 'no'],
    ['newtab', 'Open in new tab (Alt-Q)', 'New tab', 'yes', 'no']
);

my @option-children = (
    el('p', 'The last search was: ', el('span', %('id' => 'selected-candidate', 'class' => 'ss-selected'))),
    el('div', %('class' => 'control is-grouped is-grouped-centered options-search-controls'))
);

my @controls;
for @toggle-options.kv -> $index, @option {
    @controls.push(
        el('label',
            el('input', %('id' => "options-search-{ @option[0] }", 'type' => 'checkbox')),
            el('span', @option[2], %('class' => 'text')),
            el('span', @option[3], %('class' => 'on')),
            el('span', @option[4], %('class' => 'off')),
            %('class' => 'centreToggle', 'title' => @option[1], 'style' => '--switch-width: 10.5')
        )
    );

    my @descriptions = (
        'The search response can be shortened by excluding the extra information line (Alt-E)',
        'The search engine can perform a strict search (only the characters in the search box) or a loose search (Alt-L)',
        'Search through headings in all web-pages (Alt-H)',
        'Search through all indexed items (Alt-I)',
        'Search in the names of composite pages, which combine similar information from the main web pages (Alt-C)',
        'Search through the names of the main web pages (Alt-P)',
        'Once a search candidate has been chosen, it can be opened in a new tab or in the current tab (Alt-Q)'
    );
    @controls.push(el('p', @descriptions[$index]));
}
@controls.push(
    el('p', 'If all else fails, an item is added to use the Google search engine on the whole site'),
    el('button', 'Clear options, reset to defaults', %('class' => 'button is-warning', 'id' => 'options-search-reset-defaults')),
    el('p', 'Exit this page by pressing <Escape>, or clicking on X or on the background.')
);
@option-children[1] = el('div', |@controls, %('class' => 'control is-grouped is-grouped-centered options-search-controls'));

my $search-modal = el('div',
    el('div', %('class' => 'modal-background')),
    el('div',
        el('div', |@option-children, %('class' => 'box')),
        %('class' => 'modal-content')
    ),
    el('button', %('class' => 'modal-close is-large', 'aria-label' => 'close')),
    %('id' => 'options-search-info', 'class' => 'modal')
);

my $ebook-modal = el('div',
    el('div', %('class' => 'modal-background')),
    el('div',
        el('div',
            el('p',
                el('a', 'RakuDocumentation.epub', %('href' => '/RakuDocumentation.epub', 'download' => '')),
                ' is a work in progress e-book. It targets the ',
                el('a', 'EPUB v3 specification', %('href' => 'https://www.w3.org/publishing/epub3/')),
                '. It needs testing on a variety of ereaders (some of which may still implicitly expect compliance with EPUB v2). The CSS definitely needs enhancing (especially for code snippets). The Ebook opens in a Calibre reader, which is available on all operating systems.'
            ),
            el('p', 'Suggestions are welcome and should be addressed by opening an issue on the Raku/doc-website repository'),
            el('p', 'Exit this popup by pressing <Escape>, or clicking on X or on the background.'),
            %('class' => 'box')
        ),
        %('class' => 'modal-content')
    ),
    el('button', %('class' => 'modal-close is-large', 'aria-label' => 'close')),
    %('id' => 'download-ebook', 'class' => 'modal')
);

my $logo = el('div',
    el('div',
        el('a', el('img', %('src' => '/assets/images/camelia-recoloured.png', 'alt' => 'Raku', 'width' => '52.83', 'height' => '38')),
            %('class' => 'navbar-item', 'href' => '/')),
        el('span', 'tm', %('class' => 'navbar-logo-tm')),
        %('class' => 'navbar-logo')
    ),
    el('a',
        el('span', %('aria-hidden' => 'true')),
        el('span', %('aria-hidden' => 'true')),
        el('span', %('aria-hidden' => 'true')),
        %('role' => 'button', 'class' => 'navbar-burger burger', 'aria-label' => 'menu', 'aria-expanded' => 'false', 'data-target' => 'navMenu')
    ),
    %('class' => 'navbar-brand')
);

my $more-menu = el('div',
    el('a', 'More', %('class' => 'navbar-link')),
    el('div',
        el('hr', %('class' => 'navbar-divider')),
        el('a', 'Download E-Book (epub)', %('class' => 'navbar-item js-modal-trigger', 'data-target' => 'download-ebook')),
        el('hr', %('class' => 'navbar-divider')),
        el('a', 'About', %('class' => 'navbar-item', 'href' => '/about')),
        el('hr', %('class' => 'navbar-divider')),
        el('a', 'Report an issue with this site', %('class' => 'navbar-item has-text-red', 'href' => 'https://github.com/raku/doc-website/issues')),
        el('hr', %('class' => 'navbar-divider')),
        el('a', 'Report an issue with the documentation content', %('class' => 'navbar-item', 'href' => 'https://github.com/raku/doc/issues')),
        %('class' => 'navbar-dropdown is-right is-rounded')
    ),
    %('class' => 'navbar-item has-dropdown is-hoverable')
);

my $search = el('div',
    el('div',
        el('div',
            el('div',
                el('input', %(
                    'class' => 'control input',
                    'id' => 'autoComplete',
                    'type' => 'search',
                    'dir' => 'ltr',
                    'spellcheck' => 'false',
                    'autocorrect' => 'off',
                    'autocomplete' => 'off',
                    'autocapitalize' => 'off',
                    'placeholder' => '🔍 Type f to search for ...'
                )),
                %('class' => 'autoComplete_options')
            ),
            el('div',
                el('a',
                    el('span', el('i', %('class' => 'fas fa-cogs')), %('class' => 'icon')),
                    %('class' => 'button is-primary js-modal-trigger', 'data-target' => 'options-search-info')
                ),
                %('class' => 'control', 'title' => 'Search options')
            ),
            %('class' => 'field has-addons')
        ),
        %('class' => 'navbar-item')
    ),
    %('class' => 'navbar-end navbar-search-wrapper')
);

my $nav = el('nav',
    el('div',
        $logo,
        el('div',
            el('div', |@navbar-items, $more-menu, %('class' => 'navbar-start')),
            %('id' => 'navMenu', 'class' => 'navbar-menu')
        ),
        $search,
        $search-modal,
        $ebook-modal,
        %('class' => 'container is-justify-content-space-around')
    ),
    %('class' => 'navbar is-fixed-top is-flex-touch', 'role' => 'navigation', 'aria-label' => 'main navigation')
);

sub card(Str:D $url, Str:D $icon, Str:D $title, Str:D $description, Str:D $width --> HtmlNode) {
    el('div',
        el('div',
            el('div',
                el('div',
                    el('a',
                        el('span', el('i', %('class' => "fas $icon icon-large")), %('class' => 'icon is-large has-text-primary')),
                        %('href' => $url)
                    ),
                    %('class' => 'has-text-centered')
                ),
                el('div',
                    el('p', el('a', $title, %('href' => $url)), %('class' => 'title is-5 has-text-primary')),
                    %('class' => 'content has-text-centered')
                ),
                el('div', $description, %('class' => 'content has-text-centered')),
                el('div',
                    el('a', el('strong', 'Learn more'), %('class' => 'button is-primary', 'href' => $url)),
                    %('class' => 'has-text-centered')
                ),
                %('class' => 'card-content')
            ),
            %('class' => 'card card-home')
        ),
        %('class' => "column $width")
    )
}

my @cards = (
    ['/introduction', 'fa-graduation-cap', 'Getting started, Migration guides from other languages, & Tutorials', 'Documents introducing the language for various audiences.', 'is-one-half'],
    ['/reference', 'fa-book', 'Language References', 'Documents explaining the various conceptual parts of the language.', 'is-one-half'],
    ['/types', 'fa-layer-group', 'Type Reference', 'Index of built-in classes, roles and enums.', 'is-one-third'],
    ['/routines', 'fa-paperclip', 'Routine Reference', 'Index of built-in subroutines and methods.', 'is-one-third'],
    ['/miscellaneous', 'fa-code', 'Miscellaneous', 'Documents explaining experimental topics and Raku programs rather than the language itself.', 'is-one-third'],
    ['/language/faq', 'fa-question-circle', 'FAQs (Frequently Asked Questions)', 'A collection of questions that have cropped up often, along with answers.', 'is-one-half'],
    ['/language/community', 'fa-user-friends', 'Community', 'Information about the Raku development community, email lists, IRC and IRC bots, and blogs.', 'is-one-half']
);

my @card-nodes = @cards.map({ card(|$_) });

my $hero = el('section',
    el('div',
        el('div',
            el('h1', 'Raku documentation', %('class' => 'title is-1 is-size-2-mobile has-text-centered')),
            el('h2', 'Welcome to the official documentation of the Raku', el('sup', '®'), ' programming language!', %('class' => 'subtitle is-4 has-text-centered mt-3')),
            %('class' => 'container')
        ),
        %('class' => 'hero-body')
    ),
    %('class' => 'hero is-medium is-primary')
);

my $cards-section = el('section',
    el('div',
        el('div', el('div', |@card-nodes, %('class' => 'columns is-multiline')), %('class' => 'container px-4')),
        %('class' => 'section')
    )
);

my @resource-columns = (
    ['Community', [
        ['https://www.reddit.com/r/rakulang/', 'Reddit'],
        ['https://fosstodon.org/@rakulang', 'Mastodon'],
        ['https://www.facebook.com/groups/1595443877388632/', 'Facebook'],
        ['https://stackoverflow.com/questions/tagged/raku', 'Stack Overflow']
    ]],
    ['Resources', [
        ['https://raku.guide/', 'The Raku Guide'],
        ['https://perl6book.com/', 'Books'],
        ['https://www.raku.org/community/rosettacode', 'Rosetta Code']
    ]],
    ['Explore', [
        ['https://planet.raku.org/', 'Raku Blog Aggregator'],
        ['https://rakudoweekly.blog/', 'Rakudo Weekly'],
        ['https://perlweeklychallenge.org/', 'The Weekly Challenge'],
        ['https://raku-advent.blog/', 'Raku Advent Calendar']
    ]]
);

my @resource-nodes;
for @resource-columns -> @column {
    my @items = @column[1].map({
        el('li', el('a', $_[1], %('href' => $_[0])))
    });
    @resource-nodes.push(
        el('div',
            el('p', @column[0], %('class' => 'head')),
            el('ul', |@items),
            %('class' => 'column')
        )
    );
}

my $resources = el('div',
    el('div',
        el('div',
            el('div',
                el('span', el('i', %('class' => 'fas fa-hashtag icon-large')), %('class' => 'icon is-large')),
                %('class' => 'pt-5')
            ),
            %('class' => 'column is-one-third has-text-centered')
        ),
        el('div',
            el('div', |@resource-nodes, %('class' => 'columns px-4')),
            %('class' => 'column is-two-thirds')
        ),
        %('class' => 'columns is-vcentered')
    ),
    %('class' => 'container px-4 py-5')
);

my $footer = el('footer',
    el('div',
        el('nav',
            el('div',
                el('div', el('a', 'About', %('href' => '/about')), %('class' => 'level-item')),
                el('div', el('a', 'Toggle theme', %('id' => 'toggle-theme')), %('class' => 'level-item')),
                el('div', el('a', 'Commit'), %('class' => 'level-item', 'title' => '0ead45c 2026-04-04')),
                %('class' => 'level-left')
            ),
            el('div',
                el('div', el('a', 'License', %('href' => '/license')), %('class' => 'level-item')),
                %('class' => 'level-right')
            ),
            %('class' => 'level')
        ),
        %('class' => 'container px-4')
    ),
    %('class' => 'footer main-footer')
);

my $document = el('html',
    el('head', |@head),
    el('body',
        el('div', %('id' => 'Raku_Documentation', 'class' => 'top-of-page')),
        $nav,
        el('div', $hero, $cards-section,
            el('div', $resources, %('class' => 'raku links-block')),
            %('id' => 'wrapper')
        ),
        $footer,
        %('class' => 'has-navbar-fixed-top')
    ),
    %('lang' => 'en', 'class' => 'fontawesome-i2svg-active fontawesome-i2svg-complete', 'style' => 'scroll-padding-top:60px')
);

die "Usage: {$*PROGRAM-NAME} output.html\n" unless @*ARGS;
my $output = "<!DOCTYPE html>" ~ render($document);
spurt @*ARGS[0], $output, :encoding<UTF-8>;
