#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "aa4cf42d6638fb70ca9bef6ac03e478508b3e8a06316a75dfdffb008a9b9dcfd", "source_sha256": "bdaea3cd05017579d05e8b52ede1035ca4c79a0f4611b00db39ddc11d8950ab4", "target_language": "perl5"}
# telegram-monitor-uebersicht.html — portiert nach perl5
# Quelle: html, Projects@Telegram-Monitor:telegram-monitor-uebersicht.html
# Erzeugt: 2027-01-02 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use utf8;
use Encode qw(encode);
use JSON::PP qw(encode_json);
use open qw(:std :encoding(UTF-8));

binmode STDOUT, ':raw';

my $output = shift @ARGV
    or die "Verwendung: $0 AUSGABEDATEI\n";

my $baked = {
    generated_at => '2026-07-25T14:59:25+00:00',
    search => {
        query => 'creator',
        methods_used => [qw(web discord)],
        count => 2,
        results => [
            {
                platform => 'telegram',
                kind => 'channel',
                username => 'creator',
                title => '✨creator Lounge ✨',
                description => '• Aktuelle Livestream-Updates & Ankündigungen 📣 • Immer up to date: News & Highlights ✨ • Authentische Einblicke: Behind-the-Scenes nur für meine Community 🎭 https://linktr.ee/creator Willkommen im inner Circle von Luisa Amour 👑',
                url => 'https://t.me/creator',
                members => 747,
                avatar_url => 'https://cdn4.telesco.pe/file/h3VNXVClJ7Cj62wfayaWRyeOFgDu-yrttFww8TBdvFCAp-YEm8P88zgFaz16qOBH5GiQc6pIfIMWcPHpsEfwbws1wtURRXdFxGVVIC2up0VKPiOAzRkhsRfN-On9QPzcSVWbiZWFhE2gknW_nSeGD6Prrfch97qNp9Rd27Zj7smgx7xX6kttCNBWps8pDiZGgWefmKi7LQPJNCO52oKNukG6iwOxKVy2fio7KSNTGNR4RGrLRbRiPSeCL0Ey2f51QJ6IiCMeHHoH-K5QS-tv2z0xShRcPkFWHCykIvWTcxWdoiq-sRFdHkelJeTtSkvpYXbMy7JEkULkydl7FJaW7w.jpg',
                readable => JSON::PP::true,
                confidence => 0.8,
            },
            {
                platform => 'telegram',
                kind => 'user',
                username => 'creator',
                title => 'Luisa',
                description => 'Wir alle wollen nur etwas, das bleibt, das länger da ist, als heute 💕',
                url => 'https://t.me/creator',
                readable => JSON::PP::false,
                confidence => 0.6,
            },
        ],
    },
    overview => {
        entries => [
            {
                platform => 'telegram',
                target => 'creator',
                note => 'Testkanal',
                channel => {
                    kind => 'channel',
                    title => '✨creator Lounge ✨',
                    description => '• Aktuelle Livestream-Updates & Ankündigungen 📣 • Immer up to date: News & Highlights ✨ • Authentische Einblicke: Behind-the-Scenes nur für meine Community 🎭 https://linktr.ee/creator Willkommen im inner Circle von Luisa Amour 👑',
                    url => 'https://t.me/creator',
                    members => 747,
                    avatar_url => 'https://cdn4.telesco.pe/file/h3VNXVClJ7Cj62wfayaWRyeOFgDu-yrttFww8TBdvFCAp-YEm8P88zgFaz16qOBH5GiQc6pIfIMWcPHpsEfwbws1wtURRXdFxGVVIC2up0VKPiOAzRkhsRfN-On9QPzcSVWbiZWFhE2gknW_nSeGD6Prrfch97qNp9Rd27Zj7smgx7xX6kttCNBWps8pDiZGgWefmKi7LQPJNCO52oKNukG6iwOxKVy2fio7KSNTGNR4RGrLRbRiPSeCL0Ey2f51QJ6IiCMeHHoH-K5QS-tv2z0xShRcPkFWHCykIvWTcxWdoiq-sRFdHkelJeTtSkvpYXbMy7JEkULkydl7FJaW7w.jpg',
                    readable => JSON::PP::true,
                },
                posts => [
                    {
                        id => 'creator/280',
                        url => 'https://t.me/creator/280',
                        date => '2025-09-26T16:12:52+00:00',
                        text => 'https://vm.tiktok.com/ZNHWA5cEHWgjN-TVDmY',
                        views => 1670,
                    },
                    {
                        id => 'creator/279',
                        url => 'https://t.me/creator/279',
                        date => '2025-09-26T07:31:05+00:00',
                        text => "Guten Morgen. ☀️ Wir sind auf WhatsApp bereits über 1k Follower. Daher machen wir diesen Channel am Sonntag zu. Alle nochmal rüber wechseln zu WhatsApp. Der Channel ist ebenfalls anonym.. keine Nummern, keine Namen, 100% kostenlos.\n\nRein da: 👉🏼\n\nhttps://whatsapp.com/channel/0029VbB68PU8KMqeo5pYLB0H",
                        views => 1720,
                    },
                    {
                        id => 'creator/278',
                        url => 'https://t.me/creator/278',
                        date => '2025-09-25T07:42:50+00:00',
                        text => 'https://vm.tiktok.com/ZNHWM5ng8X1ss-QC6hZ',
                        views => 1390,
                    },
                    {
                        id => 'creator/277',
                        url => 'https://t.me/creator/277',
                        date => '2025-09-24T18:08:00+00:00',
                        text => 'ALLE REIN IN DEN WHATSAPP CHANNEL ODER ICH BLOCKE EUCH AUF TIKOTK 🤣 https://whatsapp.com/channel/0029VbB68PU8KMqeo5pYLB0H',
                        views => 1270,
                    },
                    {
                        id => 'creator/275',
                        url => 'https://t.me/creator/275',
                        date => '2025-09-24T12:45:48+00:00',
                        text => "Geht alle in den WhatsApp Kanal! Der ist genau so anonym wie telegram. 🥰\n\nNach nem verpackten Ranglisten Start heute Nacht hatten wir echt einen mega Stream heute Mittag ihr lieben. Chillen einfach wieder in der top 20. 😎\n\nWir sehen uns ca. 16:30 Uhr wieder.",
                        views => 868,
                    },
                ],
            },
            {
                platform => 'telegram',
                target => 'creator',
                note => 'Privates Profil',
                channel => {
                    kind => 'user',
                    title => 'Luisa',
                    description => 'Wir alle wollen nur etwas, das bleibt, das länger da ist, als heute 💕',
                    url => 'https://t.me/creator',
                    readable => JSON::PP::false,
                },
                posts => [],
            },
        ],
    },
    methods => [
        {
            name => 'telegram-web',
            available => JSON::PP::true,
            reason => 'Immer verfügbar - benötigt keinerlei Zugangsdaten.',
        },
        {
            name => 'telegram-bot',
            available => JSON::PP::false,
            reason => 'Kein Bot-Token. Setze TELEGRAM_BOT_TOKEN oder telegram.bot_token in config.json.',
        },
        {
            name => 'telegram-mtproto',
            available => JSON::PP::false,
            reason => "Telethon fehlt - 'pip install telethon'.",
        },
        {
            name => 'discord-bot',
            available => JSON::PP::false,
            reason => 'Kein Bot-Token - Invite-Lookup funktioniert trotzdem.',
        },
    ],
};

sub esc {
    my ($value) = @_;
    $value = '' unless defined $value;
    $value =~ s/&/&amp;/g;
    $value =~ s/</&lt;/g;
    $value =~ s/>/&gt;/g;
    $value =~ s/"/&quot;/g;
    return $value;
}

sub element {
    my ($name, $attributes, $content) = @_;
    my $attrs = '';
    for my $key (sort keys %{$attributes || {}}) {
        next unless defined $attributes->{$key};
        $attrs .= ' ' . $key . '="' . esc($attributes->{$key}) . '"';
    }
    return "<$name$attrs>$content</$name>";
}

sub text_element {
    my ($name, $content, $attributes) = @_;
    return element($name, $attributes, esc($content));
}

sub post_markup {
    my ($post) = @_;
    my $stamp = $post->{date} // '';
    $stamp =~ s/T/ /;
    $stamp =~ s/:\d{2}\+00:00$//;
    my $views = defined $post->{views}
        ? ' · ' . sprintf('%s', $post->{views}) . ' Aufrufe'
        : '';
    my $url = $post->{url}
        ? ' · ' . element('a', { href => $post->{url}, target => '_blank', rel => 'noopener' }, 'Beitrag')
        : '';
    my $head = text_element('div', $stamp . $views, { class => 'when' }) . $url;
    my $body = text_element('div', $post->{text} || '(kein Text)', { class => 'txt' });
    return element('div', { class => 'post' }, element('div', {}, $head) . $body);
}

sub channel_markup {
    my ($entry) = @_;
    my $channel = $entry->{channel} || {};
    my $avatar = $channel->{avatar_url}
        ? element('img', { class => 'avatar', src => $channel->{avatar_url}, alt => '' }, '')
        : element('div', { class => 'avatar' }, '');

    my $readable = $channel->{readable}
        ? element('span', { class => 'tag ok' }, 'lesbar')
        : element('span', { class => 'tag no' }, 'nicht lesbar');

    my $tags = element('span', { class => 'tag tg' }, $entry->{platform})
        . element('span', { class => 'tag' }, $channel->{kind} || '')
        . $readable;

    my $title = text_element('span', $channel->{title} || $entry->{target})
        . $tags
        . element('button', {
            type => 'button',
            'data-drop' => $entry->{target},
            style => 'margin-left:auto;padding:3px 9px;font-size:12px',
        }, 'entfernen');

    my $meta = '@' . esc($entry->{target});
    $meta .= ' · ' . $channel->{members} . ' Abonnenten' if $channel->{members};
    $meta .= ' · ' . scalar(@{$entry->{posts} || []}) . ' Beiträge gesammelt · 0 Abrufe';

    my $content = element('div', { class => 'title' }, $title)
        . text_element('div', $meta, { class => 'meta' });

    if ($channel->{description}) {
        my $description = $channel->{description};
        $description = substr($description, 0, 260);
        $content .= text_element('div', $description, { class => 'desc' });
    }

    if (@{$entry->{posts} || []}) {
        my $posts = join '', map { post_markup($_) } @{$entry->{posts}};
        $content .= element('div', { class => 'stream' }, $posts);
    } else {
        $content .= text_element(
            'div',
            'Privates Konto ohne öffentlichen Verlauf — nichts abzurufen.',
            { class => 'empty', style => 'margin-top:10px' },
        );
    }

    return element(
        'div',
        { class => 'card' },
        element('div', { class => 'head' },
            $avatar . element('div', { style => 'flex:1;min-width:0' }, $content)
        ),
    );
}

sub search_markup {
    my ($result) = @_;
    my $avatar = $result->{avatar_url}
        ? element('img', { class => 'avatar', src => $result->{avatar_url}, alt => '' }, '')
        : element('div', { class => 'avatar' }, '');

    my $readable = $result->{readable}
        ? element('span', { class => 'tag ok' }, 'lesbar')
        : element('span', { class => 'tag no' }, 'nicht lesbar');

    my $actions = $result->{readable}
        ? element('button', {
            type => 'button',
            'data-watch' => $result->{username},
            style => 'margin-left:auto;padding:3px 9px;font-size:12px',
        }, 'beobachten')
        : '';

    my $title = text_element('span', $result->{title} || $result->{username})
        . element('span', { class => 'tag tg' }, $result->{platform})
        . element('span', { class => 'tag' }, $result->{kind})
        . $readable
        . element('span', { class => 'score' }, sprintf('%.2f', $result->{confidence}))
        . $actions;

    my $url = element('a', {
        href => $result->{url},
        target => '_blank',
        rel => 'noopener',
    }, 'öffnen');

    my $meta = '@' . esc($result->{username} || '')
        . ' · ' . ($result->{members} // '?')
        . ' Abonnenten · ' . $url;

    my $body = element('div', { class => 'title' }, $title)
        . element('div', { class => 'meta' }, $meta);

    if ($result->{description}) {
        my $description = substr($result->{description}, 0, 240);
        $body .= text_element('div', $description, { class => 'desc' });
    }

    return element('div', { class => 'card' },
        element('div', { class => 'head' },
            $avatar . element('div', { style => 'flex:1;min-width:0' }, $body)
        )
    );
}

my $css = <<'CSS';
:root {
  --bg:#ffffff; --soft:#f6f7f9; --line:#e3e6ea; --text:#16191d; --muted:#6b7280;
  --accent:#2481cc; --accent-soft:#e8f2fb; --discord:#5865f2; --discord-soft:#eceefe;
  --ok:#15803d; --ok-soft:#e7f6ec; --err:#b91c1c; --err-soft:#fdeceb;
  --warn:#b45309; --warn-soft:#fdf3e3; color-scheme:light;
}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--text);font:15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif}
.wrap{max-width:940px;margin:0 auto;padding:4px 2px 40px}
h1{font-size:20px;margin:0 0 4px}
h2{font-size:14px;margin:26px 0 10px;text-transform:uppercase;letter-spacing:.05em;color:var(--muted);font-weight:650}
.sub{color:var(--muted);font-size:13px;margin:0 0 12px}
.bar{display:flex;gap:8px;flex-wrap:wrap;align-items:center;margin:12px 0 6px}
select,input{font:inherit;border:1px solid var(--line);border-radius:8px;padding:7px 10px;background:var(--bg);color:var(--text)}
button{font:inherit;font-weight:600;border:1px solid var(--line);background:var(--bg);color:var(--text);border-radius:8px;padding:7px 13px;cursor:pointer}
button.primary{background:var(--accent);border-color:var(--accent);color:#fff}
.live{display:inline-flex;align-items:center;gap:7px;font-size:12.5px;color:var(--muted);font-weight:600}
.dot{width:9px;height:9px;border-radius:50%;background:var(--ok);animation:pulse 1.8s infinite}
.dot.paused{background:var(--muted);animation:none}
@keyframes pulse{0%,100%{opacity:1}50%{opacity:.3}}
.chips{display:flex;gap:6px;flex-wrap:wrap;margin:8px 0 4px}
.chip{font-size:11.5px;padding:3px 9px;border-radius:99px;background:var(--ok-soft);color:var(--ok);font-weight:650}
.chip.off{background:var(--soft);color:var(--muted)}
.chip.mode{background:var(--accent-soft);color:var(--accent)}
.card{border:1px solid var(--line);border-radius:12px;padding:14px 16px;margin-bottom:10px}
.head{display:flex;gap:11px;align-items:flex-start}
.avatar{width:38px;height:38px;border-radius:50%;object-fit:cover;background:var(--soft);flex:none}
.title{font-weight:650;font-size:15px;display:flex;gap:7px;align-items:center;flex-wrap:wrap}
.meta{color:var(--muted);font-size:12.5px;margin-top:2px}
.desc{font-size:13.5px;margin-top:7px;white-space:pre-wrap}
.tag{font-size:11px;padding:2px 7px;border-radius:5px;background:var(--soft);color:var(--muted);font-weight:650}
.tag.tg{background:var(--accent-soft);color:var(--accent)}
.tag.ok{background:var(--ok-soft);color:var(--ok)}
.tag.no{background:var(--err-soft);color:var(--err)}
.score{font-variant-numeric:tabular-nums;font-size:11.5px;color:var(--muted);border:1px solid var(--line);border-radius:5px;padding:1px 6px}
.stream{max-height:430px;overflow:auto;border:1px solid var(--line);border-radius:10px;padding:4px 12px;margin-top:11px;background:var(--soft)}
.post{border-left:3px solid var(--accent-soft);padding:6px 8px 6px 11px;margin:9px 0;background:var(--bg);border-radius:0 6px 6px 0}
.when{color:var(--muted);font-size:12px}
.txt{font-size:13.5px;white-space:pre-wrap;margin-top:3px;word-break:break-word}
.empty{color:var(--muted);border:1px dashed var(--line);border-radius:10px;padding:16px;text-align:center;font-size:13.5px}
.note{background:var(--soft);border:1px solid var(--line);border-radius:10px;padding:12px 14px;font-size:13.5px;color:var(--muted);margin-top:18px}
.note b{color:var(--text)}
code{background:var(--soft);padding:1px 5px;border-radius:4px;font-size:12.5px;font-family:ui-monospace,SFMono-Regular,Menlo,monospace}
a{color:var(--accent);text-decoration:none}
a:hover{text-decoration:underline}
details{margin-top:20px;border:1px solid var(--line);border-radius:12px;padding:12px 14px}
summary{cursor:pointer;font-weight:650;font-size:14px}
CSS

my $javascript = <<'JS';
(function () {
  "use strict";
  const storageKey = "tgmon.live.v1";
  const state = { channels: [], paused: false, polls: 0 };

  function save() {
    try { localStorage.setItem(storageKey, JSON.stringify(state.channels)); }
    catch (_) {}
  }

  function setStatus(label, paused) {
    document.getElementById("liveLabel").textContent = label;
    document.getElementById("dot").className = paused ? "dot paused" : "dot";
  }

  function renderChannels() {
    const host = document.getElementById("live");
    host.querySelectorAll("[data-dynamic-channel]").forEach(node => node.remove());

    state.channels.forEach(channel => {
      const card = document.createElement("div");
      card.className = "card";
      card.dataset.dynamicChannel = channel.target;

      const title = document.createElement("strong");
      title.textContent = channel.target;

      const remove = document.createElement("button");
      remove.type = "button";
      remove.textContent = "entfernen";
      remove.addEventListener("click", () => {
        state.channels = state.channels.filter(item => item.target !== channel.target);
        save();
        renderChannels();
      });

      const row = document.createElement("div");
      row.className = "title";
      row.append(title, remove);

      const info = document.createElement("div");
      info.className = "empty";
      info.style.marginTop = "10px";
      info.textContent = "Kanal hinzugefügt. Für Live-Abfragen im Cowork-Fenster oder mit dem lokalen Werkzeug öffnen.";

      card.append(row, info);
      host.append(card);
    });
  }

  function addChannel(value) {
    const target = value.trim()
      .replace(/^@/, "")
      .replace(/^https?:\/\/t\.me\/(?:s\/)?/i, "")
      .replace(/\/.*$/, "");
    if (!target || state.channels.some(item => item.target.toLowerCase() === target.toLowerCase())) return;
    state.channels.push({ target: target });
    save();
    renderChannels();
    document.getElementById("addName").value = "";
  }

  document.getElementById("add").addEventListener("click", () =>
    addChannel(document.getElementById("addName").value));

  document.getElementById("addName").addEventListener("keydown", event => {
    if (event.key === "Enter") addChannel(event.target.value);
  });

  document.getElementById("pause").addEventListener("click", event => {
    state.paused = !state.paused;
    event.target.textContent = state.paused ? "Fortsetzen" : "Pause";
    setStatus(state.paused ? "pausiert" : "bereit", state.paused);
  });

  document.getElementById("now").addEventListener("click", () => {
    state.polls++;
    setStatus("Live-Abfrage benötigt das Cowork-Fenster oder das lokale Werkzeug", false);
  });

  document.getElementById("reset").addEventListener("click", () => {
    try { localStorage.removeItem(storageKey); } catch (_) {}
    state.channels = [];
    renderChannels();
    setStatus("bereit", false);
  });

  try {
    const saved = JSON.parse(localStorage.getItem(storageKey) || "[]");
    if (Array.isArray(saved)) state.channels = saved;
  } catch (_) {}

  renderChannels();
}());
JS

my $search_results = join "\n", map { search_markup($_) } @{$baked->{search}{results}};
my $channels = join "\n", map { channel_markup($_) } @{$baked->{overview}{entries}};
my $methods = join "\n", map {
    my $class = $_->{available} ? 'chip' : 'chip off';
    element('span', { class => $class, title => $_->{reason} },
        esc($_->{name}) . ($_->{available} ? ' aktiv' : ' inaktiv'))
} @{$baked->{methods}};

my $search_meta = 'Suchbegriff "' . esc($baked->{search}{query}) . '" · '
    . $baked->{search}{count} . ' Treffer · Methoden: '
    . esc(join ', ', @{$baked->{search}{methods_used}});

my @html;
push @html, '<!DOCTYPE html>';
push @html, element('html', { lang => 'de' },
    element('head', {},
        element('meta', { charset => 'utf-8' }, '')
        . text_element('title', 'Telegram Monitor - Live')
        . element('style', {}, $css)
    )
    . element('body', {},
        element('div', { class => 'wrap' },
            text_element('h1', 'Telegram Monitor')
            . text_element('p', 'Letzte Aktualisierung: 25. Juli 2026, 16:59 · neueste Beiträge oben · Verlauf wird in dieser Ansicht gesammelt',
                { class => 'sub', id => 'stand' })
            . element('div', { class => 'bar' },
                element('span', { class => 'live' },
                    element('span', { class => 'dot', id => 'dot' }, '')
                    . element('span', { id => 'liveLabel' }, 'bereit')
                )
                . '<select id="every">'
                . '<option value="30">alle 30 s</option>'
                . '<option value="60" selected>alle 60 s</option>'
                . '<option value="180">alle 3 min</option>'
                . '<option value="600">alle 10 min</option>'
                . '<option value="0">nur manuell</option>'
                . '</select>'
                . element('button', { class => 'primary', id => 'now', type => 'button' }, 'Jetzt abrufen')
                . element('button', { id => 'pause', type => 'button' }, 'Pause')
                . element('span', { class => 'chips', id => 'modeChips' }, '')
            )
            . text_element('h2', 'Beobachtete Kanäle')
            . element('div', { class => 'bar', style => 'margin-top:0' },
                element('input', {
                    id => 'addName',
                    placeholder => '@name eines öffentlichen Kanals',
                    style => 'flex:1;min-width:200px',
                }, '')
                . element('button', { id => 'add', type => 'button' }, 'Beobachten')
            )
            . element('div', { id => 'live' }, $channels)
            . text_element('h2', 'Suchtreffer')
            . text_element('p', $search_meta, { class => 'sub', id => 'searchmeta' })
            . element('div', { id => 'search' }, $search_results)
            . text_element('h2', 'Zugangsmethoden')
            . element('div', { class => 'chips', id => 'chips' }, $methods)
            . element('details', {},
                element('summary', {}, 'Wie die Live-Abfrage funktioniert')
                . text_element('p',
                    'Diese Ansicht fragt jeden beobachteten Kanal im eingestellten Turnus selbst ab. Zwei Wege, automatisch in dieser Reihenfolge:',
                    { class => 'sub', style => 'margin-top:10px' })
                . element('ol', { class => 'sub' },
                    element('li', {},
                        element('b', {}, 'Lokales Werkzeug')
                        . ' (bevorzugt) — führt '
                        . element('code', {}, 'cli.py --json live <kanal> --once')
                        . ' im Projektordner aus. Liefert exakte Zeitstempel, Aufrufzahlen und einen dauerhaften Verlauf auf der Festplatte.'
                    )
                    . element('li', {},
                        element('b', {}, 'Direktabruf der Web-Vorschau')
                        . ' — liest '
                        . element('code', {}, 't.me/s/<kanal>')
                        . ' und wertet den Text aus. Funktioniert ohne das lokale Werkzeug, kennt aber nur die Uhrzeit, nicht das Datum eines Beitrags.'
                    )
                )
                . text_element('p',
                    'Der gesammelte Verlauf bleibt in dieser Ansicht gespeichert und wächst mit jedem Durchlauf. Neue Beiträge werden grün markiert. Für Dauerbetrieb im Hintergrund: python server.py --poll-interval 120.',
                    { class => 'sub' })
                . element('div', { class => 'bar' },
                    element('button', { id => 'reset', type => 'button' }, 'Verlauf in dieser Ansicht löschen')
                )
            )
            . element('div', { class => 'note' },
                element('b', {}, 'Reichweite:')
                . ' Öffentliche Kanäle sind vollständig lesbar. Private Nutzerkonten liefern nur Name und Bio — dort bleibt der Verlauf leer, das ist eine Telegram-Einschränkung. Für nicht-öffentliche Kanäle wird Methode '
                . element('code', {}, 'mtproto')
                . ' benötigt, für Discord-Nachrichten ein Bot-Token.'
            )
        )
        . element('script', {}, $javascript)
    )
);

open my $fh, '>:raw', $output or die "Kann '$output' nicht schreiben: $!\n";
print {$fh} encode('UTF-8', join "\n", @html), "\n"
    or die "Fehler beim Schreiben von '$output': $!\n";
close $fh or die "Fehler beim Schliessen von '$output': $!\n";
