#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "80e84319ff1b4d2745873b263709761bfaa88da5dbc9736d6a5fa9cbe43e246b", "source_sha256": "f17deae3e31b89fd76d250bd20903b36591af417c97b34d987e923632be9ac37", "target_language": "javascript"}
// index.html — portiert nach javascript
// Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/raku/index.html
// auch in: OpenClaw@gateway2:skills/scripting-utils/references/raku/index.html
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

'use strict';

const fs = require('node:fs');

const VOID = new Set(['meta', 'link', 'img', 'input', 'hr', 'br']);

function escapeText(value) {
  return String(value)
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;');
}

function escapeAttribute(value) {
  return escapeText(value).replaceAll('"', '&quot;');
}

function element(tag, attrs = {}, ...children) {
  return { tag, attrs, children: children.flat(Infinity) };
}

function render(node) {
  if (node === null || node === undefined || node === false) return '';
  if (typeof node === 'string' || typeof node === 'number') return escapeText(node);

  const attrs = Object.entries(node.attrs)
    .filter(([, value]) => value !== null && value !== undefined && value !== false)
    .map(([name, value]) => value === true ? ` ${name}` : ` ${name}="${escapeAttribute(value)}"`)
    .join('');

  if (VOID.has(node.tag)) return `<${node.tag}${attrs} />`;
  return `<${node.tag}${attrs}>${node.children.map(render).join('')}</${node.tag}>`;
}

const e = element;
const link = (href, text, attrs = {}) => e('a', { href, ...attrs }, text);

const stylesheets = [
  ['/assets/css/Website.css'],
  ['/assets/css/css/filtered-toc-dark.css', 'dark'],
  ['/assets/css/css/filtered-toc-light.css', 'light'],
  ['/assets/css/css/rainbow-dark.css', 'dark'],
  ['/assets/css/css/rainbow-light.css', 'light'],
  ['/assets/css/tm-styling.css'],
  ['/assets/css/tm-light.css', 'light'],
  ['/assets/css/tm-dark.css', 'dark'],
  ['/assets/css/all.min.css'],
  ['/assets/css/listf-styling-light.css', 'light'],
  ['/assets/css/listf-styling-dark.css', 'dark'],
  ['/assets/css/typegraph-styling.css'],
  ['/assets/css/typegraph-dark.css', 'dark'],
  ['/assets/css/typegraph-light.css', 'light'],
  ['/assets/css/css/page-styling-main.css'],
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
  ['https://cdn.jsdelivr.net/npm/@tarekraafat/autocomplete.js@10.2.7/dist/css/autoComplete.min.css']
];

const scripts = [
  'https://ajax.googleapis.com/ajax/libs/jquery/3.6.0/jquery.min.js',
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
];

const navItems = [
  ['/introduction', 'Getting started, Tutorials, Migration guides', 'Introduction'],
  ['/reference', 'Fundamentals, General reference', 'Reference'],
  ['/miscellaneous', 'Programs, Experimental', 'Miscellaneous'],
  ['/types', 'The core types (classes) available', 'Types'],
  ['/routines', 'Searchable table of routines', 'Routines'],
  ['https://raku.org', 'Home page for community', e('span', {}, 'Raku', e('sup', {}, '®'))],
  ['https://web.libera.chat/#raku', 'IRC live chat', 'Chat']
];

const searchOptions = [
  ['extra', 'Include extra information (Alt-E)', 'Extra info', 'yes', 'no',
    'The search response can be shortened by excluding the extra information line (Alt-E)'],
  ['loose', 'Search engine type Strict/Loose (Alt-L)', 'Search type', 'loose', 'strict',
    ' The search engine can perform a strict search (only the characters in the search box) or a loose search (Alt-L)'],
  ['headings', 'Search in headings (Alt-H)', 'Headings', 'yes', 'no',
    'Search through headings in all web-pages (Alt-H)'],
  ['indexed', 'Search indexed items (Alt-I)', 'Indexed', 'yes', 'no',
    'Search through all indexed items (Alt-I)'],
  ['composite', 'Search composite pages (Alt-C)', 'Composite', 'yes', 'no',
    'Search in the names of composite pages, which combine similar information from the main web pages (Alt-C)'],
  ['primary', 'Search primary sources (Alt-P)', 'Primary', 'yes', 'no',
    'Search through the names of the main web pages (Alt-P)'],
  ['newtab', 'Open in new tab (Alt-Q)', 'New tab', 'yes', 'no',
    'Once a search candidate has been chosen, it can be opened in a new tab or in the current tab (Alt-Q)']
];

const cards = [
  {
    href: '/introduction', icon: 'fa-graduation-cap',
    title: 'Getting started, Migration guides from other languages, & Tutorials',
    description: 'Documents introducing the language for various audiences.',
    size: 'is-one-half'
  },
  {
    href: '/reference', icon: 'fa-book', title: 'Language References',
    description: 'Documents explaining the various conceptual parts of the language.',
    size: 'is-one-half'
  },
  {
    href: '/types', icon: 'fa-layer-group', title: 'Type Reference',
    description: 'Index of built-in classes, roles and enums.',
    size: 'is-one-third'
  },
  {
    href: '/routines', icon: 'fa-paperclip', title: 'Routine Reference',
    description: 'Index of built-in subroutines and methods.',
    size: 'is-one-third'
  },
  {
    href: '/miscellaneous', icon: 'fa-code', title: 'Miscellaneous',
    description: 'Documents explaining experimental topics and Raku programs rather than the language itself.',
    size: 'is-one-third'
  },
  {
    href: '/language/faq', icon: 'faq', title: 'FAQs (Frequently Asked Questions)',
    description: 'A collection of questions that have cropped up often, along with answers.',
    size: 'is-one-half'
  },
  {
    href: '/language/community', icon: 'community', title: 'Community',
    description: 'Information about the Raku development community, email lists, IRC and IRC bots, and blogs.',
    size: 'is-one-half'
  }
];

const svgPaths = {
  faq: 'M504 256c0 136.997-111.043 248-248 248S8 392.997 8 256C8 119.083 119.043 8 256 8s248 111.083 248 248zM262.655 90c-54.497 0-89.255 22.957-116.549 63.758-3.536 5.286-2.353 12.415 2.715 16.258l34.699 26.31c5.205 3.947 12.621 3.008 16.665-2.122 17.864-22.658 30.113-35.797 57.303-35.797 20.429 0 45.698 13.148 45.698 32.958 0 14.976-12.363 22.667-32.534 33.976C247.128 238.528 216 254.941 216 296v4c0 6.627 5.373 12 12 12h56c6.627 0 12-5.373 12-12v-1.333c0-28.462 83.186-29.647 83.186-106.667 0-58.002-60.165-102-116.531-102zM256 338c-25.365 0-46 20.635-46 46 0 25.364 20.635 46 46 46s46-20.636 46-46c0-25.365-20.635-46-46-46z',
  community: 'M192 256c61.9 0 112-50.1 112-112S253.9 32 192 32 80 82.1 80 144s50.1 112 112 112zm76.8 32h-8.3c-20.8 10-43.9 16-68.5 16s-47.6-6-68.5-16h-8.3C51.6 288 0 339.6 0 403.2V432c0 26.5 21.5 48 48 48h288c26.5 0 48-21.5 48-48v-28.8c0-63.6-51.6-115.2-115.2-115.2zM480 256c53 0 96-43 96-96s-43-96-96-96-96 43-96 96 43 96 96 96zm48 32h-3.8c-13.9 4.8-28.6 8-44.2 8s-30.3-3.2-44.2-8H432c-20.4 0-39.2 5.9-55.7 15.4 24.4 26.3 39.7 61.2 39.7 99.8v38.4c0 2.2-.5 4.3-.6 6.4H592c26.5 0 48-21.5 48-48 0-61.9-50.1-112-112-112z',
  hashtag: 'M440.667 182.109l7.143-40c1.313-7.355-4.342-14.109-11.813-14.109h-74.81l14.623-81.891C377.123 38.754 371.468 32 363.997 32h-40.632a12 12 0 0 0-11.813 9.891L296.175 128H197.54l14.623-81.891C213.477 38.754 207.822 32 200.35 32h-40.632a12 12 0 0 0-11.813 9.891L132.528 128H53.432a12 12 0 0 0-11.813 9.891l-7.143 40C33.163 185.246 38.818 192 46.289 192h74.81L98.242 320H19.146a12 12 0 0 0-11.813 9.891l-7.143 40C-1.123 377.246 4.532 384 12.003 384h74.81L72.19 465.891C70.877 473.246 76.532 480 84.003 480h40.632a12 12 0 0 0 11.813-9.891L151.826 384h98.634l-14.623 81.891C234.523 473.246 240.178 480 247.65 480h40.632a12 12 0 0 0 11.813-9.891L315.472 384h79.096a12 12 0 0 0 11.813-9.891l7.143-40c1.313-7.355-4.342-14.109-11.813-14.109h-74.81l22.857-128h79.096a12 12 0 0 0 11.813-9.891zM261.889 320h-98.634l22.857-128h98.634l-22.857 128z'
};

function iconSvg(kind) {
  const definitions = {
    faq: ['fa-question-circle', 'fa-w-16', '512 512', 'question-circle'],
    community: ['fa-user-friends', 'fa-w-20', '640 512', 'user-friends'],
    hashtag: ['fa-hashtag', 'fa-w-14', '448 512', 'hashtag']
  };
  const [faClass, widthClass, viewBox, dataIcon] = definitions[kind];
  return e('svg', {
    class: `svg-inline--fa ${faClass} ${widthClass} icon-large`,
    'aria-hidden': 'true',
    'data-prefix': 'fas',
    'data-icon': dataIcon,
    role: 'img',
    xmlns: 'http://www.w3.org/2000/svg',
    viewBox,
    'data-fa-i2svg': ''
  }, e('path', { fill: 'currentColor', d: svgPaths[kind] }));
}

function cardElement(card) {
  const icon = card.icon.startsWith('fa-')
    ? e('i', { class: `fas ${card.icon} icon-large` })
    : iconSvg(card.icon);

  return e('div', { class: `column ${card.size}` },
    e('div', { class: 'card card-home' },
      e('div', { class: 'card-content' },
        e('div', { class: 'has-text-centered' },
          e('a', { href: card.href },
            e('span', { class: 'icon is-large has-text-primary' }, icon))),
        e('div', { class: 'content has-text-centered' },
          e('p', { class: 'title is-5 has-text-primary' },
            link(card.href, card.title))),
        e('div', { class: 'content has-text-centered' }, card.description),
        e('div', { class: 'has-text-centered' },
          e('a', { class: 'button is-primary', href: card.href },
            e('strong', {}, 'Learn more'))))));
}

const optionControls = searchOptions.flatMap(([id, title, label, on, off, description]) => [
  e('label', { class: 'centreToggle', title, style: '--switch-width: 10.5' },
    e('input', { id: `options-search-${id}`, type: 'checkbox' }),
    e('span', { class: 'text' }, label),
    e('span', { class: 'on' }, on),
    e('span', { class: 'off' }, off)),
  e('p', {}, description)
]);

const optionsModal = e('div', { id: 'options-search-info', class: 'modal' },
  e('div', { class: 'modal-background' }),
  e('div', { class: 'modal-content' },
    e('div', { class: 'box' },
      e('p', {}, 'The last search was: ', e('span', { id: 'selected-candidate', class: 'ss-selected' })),
      e('div', { class: 'control is-grouped is-grouped-centered options-search-controls' },
        ...optionControls,
        e('p', {}, 'If all else fails, an item is added to use the Google search engine on the whole site'),
        e('button', { class: 'button is-warning', id: 'options-search-reset-defaults' },
          'Clear options, reset to defaults'),
        e('p', {}, 'Exit this page by pressing <Escape>, or clicking on X or on the background.')))),
  e('button', { class: 'modal-close is-large', 'aria-label': 'close' }));

const ebookModal = e('div', { id: 'download-ebook', class: 'modal' },
  e('div', { class: 'modal-background' }),
  e('div', { class: 'modal-content' },
    e('div', { class: 'box' },
      e('p', {},
        link('/RakuDocumentation.epub', 'RakuDocumentation.epub', { download: true }),
        ' is a work in progress e-book. It targets the ',
        link('https://www.w3.org/publishing/epub3/', 'EPUB v3 specification'),
        '. It needs testing on a variety of ereaders (some of which may still implicitly expect compliance with EPUB v2). The CSS definitely needs enhancing (especially for code snippets). The Ebook opens in a Calibre reader, which is available on all operating systems.'),
      e('p', {},
        'Suggestions are welcome and should be addressed by opening an issue on the Raku/doc-website repository'),
      e('p', {}, 'Exit this popup by pressing <Escape>, or clicking on X or on the background.'))),
  e('button', { class: 'modal-close is-large', 'aria-label': 'close' }));

const navigation = e('nav', {
  class: 'navbar is-fixed-top is-flex-touch',
  role: 'navigation',
  'aria-label': 'main navigation'
},
  e('div', { class: 'container is-justify-content-space-around' },
    e('div', { class: 'navbar-brand' },
      e('div', { class: 'navbar-logo' },
        e('a', { class: 'navbar-item', href: '/' },
          e('img', { src: '/assets/images/camelia-recoloured.png', alt: 'Raku', width: '52.83', height: '38' })),
        e('span', { class: 'navbar-logo-tm' }, 'tm')),
      e('a', {
        role: 'button',
        class: 'navbar-burger burger',
        'aria-label': 'menu',
        'aria-expanded': 'false',
        'data-target': 'navMenu'
      },
        e('span', { 'aria-hidden': 'true' }),
        e('span', { 'aria-hidden': 'true' }),
        e('span', { 'aria-hidden': 'true' }))),
    e('div', { id: 'navMenu', class: 'navbar-menu' },
      e('div', { class: 'navbar-start' },
        ...navItems.map(([href, title, text]) =>
          e('a', { class: 'navbar-item', href, title }, text)),
        e('div', { class: 'navbar-item has-dropdown is-hoverable' },
          e('a', { class: 'navbar-link' }, 'More'),
          e('div', { class: 'navbar-dropdown is-right is-rounded' },
            e('hr', { class: 'navbar-divider' }),
            e('a', { class: 'navbar-item js-modal-trigger', 'data-target': 'download-ebook' },
              'Download E-Book (epub)'),
            e('hr', { class: 'navbar-divider' }),
            e('a', { class: 'navbar-item', href: '/about' }, 'About'),
            e('hr', { class: 'navbar-divider' }),
            e('a', { class: 'navbar-item has-text-red', href: 'https://github.com/raku/doc-website/issues' },
              'Report an issue with this site'),
            e('hr', { class: 'navbar-divider' }),
            e('a', { class: 'navbar-item', href: 'https://github.com/raku/doc/issues' },
              'Report an issue with the documentation content')))),
      e('div', { class: 'navbar-end navbar-search-wrapper' },
        e('div', { class: 'navbar-item' },
          e('div', { class: 'field has-addons' },
            e('div', { class: 'autoComplete_options' },
              e('input', {
                class: 'control input',
                id: 'autoComplete',
                type: 'search',
                dir: 'ltr',
                spellcheck: 'false',
                autocorrect: 'off',
                autocomplete: 'off',
                autocapitalize: 'off',
                placeholder: '🔍 Type f to search for ...'
              })),
            e('div', { class: 'control', title: 'Search options' },
              e('a', { class: 'button is-primary js-modal-trigger', 'data-target': 'options-search-info' },
                e('span', { class: 'icon' }, e('i', { class: 'fas fa-cogs' }))))))),
      optionsModal),
    ebookModal));

const homepage = e('div', { id: 'wrapper' },
  e('section', { class: 'hero is-medium is-primary' },
    e('div', { class: 'hero-body' },
      e('div', { class: 'container' },
        e('h1', { class: 'title is-1 is-size-2-mobile has-text-centered' }, 'Raku documentation'),
        e('h2', { class: 'subtitle is-4 has-text-centered mt-3' },
          'Welcome to the official documentation of the Raku',
          e('sup', {}, '®'),
          ' programming language!')))),
  e('section', { class: 'section' },
    e('div', { class: 'container px-4' },
      e('div', { class: 'columns is-multiline' }, ...cards.map(cardElement)))),
  e('div', { class: 'raku links-block' },
    e('div', { class: 'container px-4 py-5' },
      e('div', { class: 'columns is-vcentered' },
        e('div', { class: 'column is-one-third has-text-centered' },
          e('div', { class: 'pt-5' },
            e('span', { class: 'icon is-large' }, iconSvg('hashtag')))),
        e('div', { class: 'column is-two-thirds' },
          e('div', { class: 'columns px-4' },
            ...[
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
            ].map(([heading, items]) =>
              e('div', { class: 'column' },
                e('p', { class: 'head' }, heading),
                e('ul', {}, ...items.map(([href, text]) => e('li', {}, link(href, text))))))))))));

const footer = e('footer', { class: 'footer main-footer' },
  e('div', { class: 'container px-4' },
    e('nav', { class: 'level' },
      e('div', { class: 'level-left' },
        e('div', { class: 'level-item' }, link('/about', 'About')),
        e('div', { class: 'level-item' }, e('a', { id: 'toggle-theme' }, 'Toggle theme')),
        e('div', { class: 'level-item', title: '0ead45c 2026-04-04' }, e('a', {}, 'Commit'))),
      e('div', { class: 'level-right' },
        e('div', { class: 'level-item' }, link('/license', 'License'))))));

const documentTree = e('html', {
  lang: 'en',
  class: 'fontawesome-i2svg-active fontawesome-i2svg-complete',
  style: 'scroll-padding-top:60px'
},
  e('head', {},
    e('title', {}, 'Raku Documentation | Raku Documentation'),
    e('meta', { charset: 'UTF-8' }),
    e('link', { href: '/assets/images/Camelia.ico', rel: 'icon', type: 'image/x-icon' }),
    ...stylesheets.map(([href, title]) =>
      e('link', { rel: 'stylesheet', href, ...(title ? { title } : {}) })),
    ...scripts.map(src => e('script', { src })),
  ),
  e('body', { class: 'has-navbar-fixed-top' },
    e('div', { id: 'Raku_Documentation', class: 'top-of-page' }),
    navigation,
    homepage,
    footer));

const outputPath = process.argv[2];
if (!outputPath) {
  throw new Error('Usage: node index.js <output-file>');
}

fs.writeFileSync(outputPath, '<!DOCTYPE html>' + render(documentTree), 'utf8');
