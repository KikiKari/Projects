#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "00930dcd8167475c0d25e18ff0c9a51b108bfcb3dc3bbf4d4e86e19868726adb", "source_sha256": "6f0520ae03891dc25c6d08a38907c3c9c1c5f8bb7d8a33172bd65cf6a1d074d9", "target_language": "javascript"}
// sidepanel.html — portiert nach javascript
// Quelle: html, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/browser-extension/sidepanel.html
// Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

/**
 * sidepanel.js
 * Erzeugt die HTML-Datei sidepanel.html programmatisch und schreibt sie in eine Datei.
 * Aufruf: node sidepanel.js [output-file]
 * Standard-Ausgabe: sidepanel.html
 */

const fs = require('fs');
const path = require('path');

/**
 * Hilfsfunktion zum Erstellen eines HTML-Elements
 * @param {string} tag - Tag-Name
 * @param {Object} attrs - Attribut-Objekt
 * @param {string|Array} children - Textinhalt oder Array von Kind-Elementen
 * @returns {Object} - Element-Objekt
 */
function el(tag, attrs = {}, ...children) {
  return { tag, attrs, children };
}

/**
 * Hilfsfunktion zum Erstellen eines Textknotens
 * @param {string} text
 * @returns {Object}
 */
function text(text) {
  return { type: 'text', content: text };
}

/**
 * Hilfsfunktion zum Erstellen eines Fragments (für Listen von Elementen)
 * @param {Array} items
 * @returns {Object}
 */
function fragment(items) {
  return { type: 'fragment', items };
}

/**
 * Rekursive Funktion zum Rendern eines Elements in HTML
 * @param {Object} node
 * @returns {string}
 */
function render(node) {
  if (node.type === 'text') {
    return node.content;
  }

  if (node.type === 'fragment') {
    return node.items.map(render).join('');
  }

  const { tag, attrs, children } = node;
  const attrStr = Object.entries(attrs)
    .map(([key, value]) => {
      if (value === true) return key;
      if (value === false || value === undefined || value === null) return '';
      return `${key}="${String(value).replace(/"/g, '&quot;')}"`;
    })
    .filter(Boolean)
    .join(' ');

  const openTag = tag === 'input' || tag === 'meta' || tag === 'link'
    ? `<${tag}${attrStr ? ' ' + attrStr : ''}>`
    : `<${tag}${attrStr ? ' ' + attrStr : ''}>`;

  if (tag === 'input' || tag === 'meta' || tag === 'link') {
    return openTag;
  }

  const inner = Array.isArray(children) ? children.map(render).join('') : render(children);
  return `${openTag}${inner}</${tag}>`;
}

/**
 * Erstellt die gesamte HTML-Struktur
 * @returns {string}
 */
function generateSidepanelHTML() {
  const html = el('!doctype', {}, 'html');
  const htmlTag = el('html', { lang: 'de' },
    el('head',
      el('meta', { charset: 'utf-8' }),
      el('meta', { name: 'viewport', content: 'width=device-width, initial-scale=1' }),
      el('title', {}, 'TikTok LIVE Companion'),
      el('link', { rel: 'stylesheet', href: 'sidepanel.css' })
    ),
    el('body',
      el('header',
        el('p', { id: 'page-title', class: 'muted' }, 'Kein TikTok-Tab ausgewählt')
      ),
      el('main',
        // Chat section
        el('section', { 'aria-labelledby': 'chat-heading' },
          el('div', { class: 'section-title' },
            el('h2', { id: 'chat-heading' }, 'Chat'),
            el('div', { class: 'title-actions' },
              el('span', { id: 'chat-led', class: 'status-led off', role: 'status', 'aria-label': 'Chat inaktiv', title: 'Chat inaktiv' }),
              el('button', { id: 'chat-count', class: 'count count-button', type: 'button', 'aria-haspopup': 'dialog', title: 'Gesammelte Chatzeilen öffnen' }, '0'),
              el('button', { id: 'refresh-chat', class: 'secondary compact', title: 'Chatanzeige leeren' }, 'Refresh'),
              el('button', { id: 'toggle-speech', class: 'secondary compact', 'aria-pressed': 'false', 'aria-label': 'Vorlesen' }, 'On'),
              el('span', { id: 'speech-led', class: 'status-led off', role: 'status', 'aria-label': 'Vorlesen inaktiv', title: 'Vorlesen inaktiv' })
            )
          ),
          el('div', { id: 'chat-list', class: 'chat-list empty', role: 'log', 'aria-live': 'polite', 'aria-relevant': 'additions', 'aria-label': 'Die letzten fünf bereinigten Chatnachrichten' }, 'Noch keine Chatnachrichten erkannt.'),
          el('p', { id: 'speech-status', role: 'status', class: 'inline-status' }, 'Vorlesen ist ausgeschaltet.'),
          el('div', { class: 'control-label' },
            el('label', { for: 'speech-volume' }, 'Vorleselautstärke'),
            el('output', { id: 'speech-volume-output', for: 'speech-volume' }, '100%')
          ),
          el('input', { id: 'speech-volume', type: 'range', min: '0', max: '100', step: '5', value: '50' }),
          el('div', { class: 'button-row' },
            el('button', { id: 'service-action', class: 'secondary' }, 'Sprachdienst'),
            el('button', { id: 'sherpa-action', class: 'secondary' }, 'Sherpa'),
            el('button', { id: 'open-speech-settings', class: 'secondary compact settings-button', type: 'button', 'aria-label': 'Erweiterte Einstellungen öffnen', 'aria-haspopup': 'dialog', title: 'Einstellungen' }, '⚙')
          ),
          el('p', { id: 'service-status', class: 'inline-status' }, 'Lokaler Sprachdienst noch nicht geprüft.'),
          el('div', { id: 'service-setup', class: 'inline-status', hidden: true },
            el('button', { id: 'copy-service-setup', class: 'secondary compact' }, 'Installation abschließen!')
          ),
          el('label', { class: 'option-row' },
            el('input', { id: 'keep-speech-active', type: 'checkbox' }),
            text(' Permanent aktiv')
          )
        ),
        // Top chatters section
        el('section', { 'aria-labelledby': 'top-chatters-heading' },
          el('div', { class: 'section-title' },
            el('h2', { id: 'top-chatters-heading' }, 'Top-Chatter'),
            el('button', { id: 'open-audience', class: 'secondary compact' }, 'Zuschauer*innen')
          ),
          el('p', { id: 'team-tag-status', class: 'inline-status' }, 'Teamkürzel: noch nicht erkannt.'),
          el('div', { id: 'top-chatters', class: 'top-chatters empty' }, 'Noch keine Personen im Chat beobachtet.'),
          el('div', { id: 'top-chatters-actions', class: 'top-chatters-actions', hidden: true },
            el('button', { id: 'top-chatters-reset', class: 'top-chatter-link', type: 'button', hidden: true }, 'Reset'),
            el('button', { id: 'top-chatters-more', class: 'top-chatter-link', type: 'button' }, 'mehr…')
          )
        ),
        // Profile info section
        el('section', { id: 'page-info-section', 'aria-labelledby': 'page-info-heading' },
          el('div', { class: 'section-title' },
            el('h2', { id: 'page-info-heading' }, 'PROFIL-Information'),
            el('div', { class: 'title-actions' },
              el('span', { id: 'page-info-source', class: 'live-indicator' }, 'Metadaten'),
              el('button', { id: 'refresh-page-info', class: 'secondary compact' }, 'Refresh'),
              el('button', { id: 'force-page-info', class: 'secondary compact danger-outline' }, 'Force')
            )
          ),
          el('div', { id: 'profile-info', class: 'profile-info', hidden: true }),
          el('div', { id: 'summary-info', class: 'summary-info' })
        ),
        // Live info section
        el('section', { 'aria-labelledby': 'stats-heading' },
          el('div', { class: 'section-title' },
            el('h2', { id: 'stats-heading' }, 'LIVE-Information'),
            el('span', { id: 'stats-live', class: 'live-indicator' }, 'warte')
          ),
          el('div', { id: 'live-stats', class: 'status-grid stats-grid' }),
          el('p', { id: 'stats-status', class: 'inline-status' })
        ),
        // Connection section
        el('section', { 'aria-labelledby': 'hook-heading' },
          el('div', { class: 'section-title' },
            el('h2', { id: 'hook-heading' }, 'Connection'),
            el('span', { id: 'hook-led', class: 'status-led off', role: 'status', 'aria-label': 'Hook inaktiv', title: 'Hook inaktiv' })
          ),
          el('div', { class: 'button-row' },
            el('button', { id: 'toggle-hook', class: 'primary', 'aria-label': 'Connection', 'aria-pressed': 'false' }, 'On'),
            el('button', { id: 'reset-tab', class: 'secondary danger-outline' }, 'Refresh'),
            el('button', { id: 'open-embed-live', class: 'secondary' }, 'Embed'),
            el('button', { id: 'open-normal-live', class: 'secondary' }, 'Browser'),
            el('button', { id: 'player-vlc-frame', class: 'secondary compact' }, 'Player'),
            el('button', { id: 'open-connection-settings', class: 'secondary compact settings-button', type: 'button', 'aria-label': 'Connection-Einstellungen öffnen', 'aria-haspopup': 'dialog' }, '⚙')
          ),
          el('p', { id: 'hook-status', class: 'inline-status' }),
          el('p', { id: 'embed-startup-status', class: 'inline-status', role: 'status', 'aria-live': 'polite', hidden: true }),
          el('button', { id: 'cancel-embed-startup', class: 'secondary', hidden: true }, 'Embed-Start abbrechen'),
          el('label', { class: 'option-row' },
            el('input', { id: 'hook-autostart', type: 'checkbox' }),
            text(' Permanent Hook')
          ),
          el('p', { id: 'hook-reconnect-status', class: 'inline-status', role: 'status' }, 'Hook-Reconnect: aus'),
          el('p', { id: 'player-recovery-status', class: 'inline-status', role: 'status' }, 'Player-Recovery: aus')
        ),
        // Recommendations section
        el('section', { id: 'recommendations-section', 'aria-labelledby': 'recommendations-heading' },
          el('div', { class: 'section-title' },
            el('h2', { id: 'recommendations-heading' }, 'LIVE-Empfehlungen'),
            el('span', { id: 'recommendation-status', class: 'live-indicator' }, 'bereit')
          ),
          el('div', { class: 'recommendation-controls' },
            el('label',
              text('Anzahl'),
              el('input', { id: 'recommendation-limit', type: 'number', min: '1', max: '50', step: '1', value: '20', inputmode: 'numeric' })
            ),
            el('label',
              text('Sortierung'),
              el('select', { id: 'recommendation-sort' },
                el('option', { value: 'tiktok' }, 'TikTok-Reihenfolge'),
                el('option', { value: 'viewers' }, 'Zuschauer*innen')
              )
            )
          ),
          el('div', { class: 'button-row' },
            el('button', { id: 'scan-recommendations', class: 'primary' }, 'Empfehlungen scannen'),
            el('button', { id: 'cancel-recommendations', class: 'secondary', hidden: true }, 'Abbrechen')
          ),
          el('p', { id: 'recommendation-progress', class: 'inline-status', 'aria-live': 'polite' }, 'Noch kein Scan gestartet.'),
          el('div', { id: 'recommendation-list', class: 'recommendation-list empty' }, 'Noch keine Empfehlungen erfasst.'),
          el('div', { id: 'recommendation-actions', class: 'top-chatters-actions', hidden: true },
            el('button', { id: 'recommendation-more', class: 'top-chatter-link', type: 'button' }, 'mehr…')
          )
        ),
        // Caption section
        el('section', { 'aria-labelledby': 'caption-heading' },
          el('div', { class: 'section-title' },
            el('h2', { id: 'caption-heading' }, 'Titel'),
            el('button', { id: 'scan', class: 'secondary' }, 'Seite prüfen')
          ),
          el('div', { id: 'caption-status', class: 'status-grid' }),
          el('button', { id: 'enable-captions', class: 'primary' }, 'Untertitel aktivieren'),
          el('p', { id: 'caption-action-status', role: 'status', class: 'inline-status action-status' })
        ),
        // Player section
        el('section', { 'aria-labelledby': 'player-heading' },
          el('div', { class: 'section-title' },
            el('h2', { id: 'player-heading' }, 'Player'),
            el('span', { id: 'player-time', class: 'player-time' }, '–')
          ),
          el('div', { class: 'player-controls', role: 'group', 'aria-label': 'TikTok-Player steuern' },
            el('button', { id: 'player-play', class: 'secondary compact' }, 'Pause'),
            el('button', { id: 'player-replay', class: 'secondary compact' }, 'Neu laden'),
            el('button', { id: 'player-mute', class: 'secondary compact' }, 'Stumm'),
            el('button', { id: 'player-pip', class: 'secondary compact' }, 'Bild-in-Bild'),
            el('button', { id: 'player-fullscreen', class: 'secondary compact' }, 'Vollbild'),
            el('button', { id: 'player-report', class: 'secondary compact danger-outline' }, 'Melden öffnen')
          ),
          el('div', { class: 'audio-controls' },
            el('div', { class: 'control-label' },
              el('label', { for: 'player-volume' }, 'Lautstärke'),
              el('output', { id: 'player-volume-output', for: 'player-volume' }, '–')
            ),
            el('input', { id: 'player-volume', type: 'range', min: '0', max: '100', step: '1', value: '100' }),
            el('div', { class: 'audio-meter-row' },
              text('Spitzenpegel'),
              el('strong', { id: 'player-peak' }, '–')
            ),
            el('label', { class: 'option-row' },
              el('input', { id: 'limiter-enabled', type: 'checkbox' }),
              text(' Pegelschutz aktivieren')
            ),
            el('div', { class: 'control-label' },
              el('label', { for: 'limiter-strength' }, 'Schutzstärke'),
              el('output', { id: 'limiter-strength-output', for: 'limiter-strength' }, '30')
            ),
            el('input', { id: 'limiter-strength', type: 'range', min: '0', max: '100', step: '1', value: '30' })
          ),
          el('p', { id: 'multi-guest-status', class: 'inline-status' }, 'Verbundene Streams: noch nicht erkannt.'),
          el('p', { id: 'player-status', role: 'status', class: 'inline-status' }, 'Warte auf den TikTok-Player.')
        ),
        // Song section
        el('section', { 'aria-labelledby': 'song-heading' },
          el('div', { class: 'section-title' },
            el('h2', { id: 'song-heading' }, 'Songs'),
            el('span', { id: 'song-led', class: 'status-led off', role: 'status', 'aria-label': 'Songerkennung inaktiv' })
          ),
          el('label', { class: 'option-row' },
            el('input', { id: 'song-enabled', type: 'checkbox' }),
            text(' Songerkennung aktivieren')
          ),
          el('button', { id: 'recognize-song', class: 'primary', disabled: true }, 'Jetzt erkennen'),
          el('p', { id: 'song-status', class: 'inline-status' }),
          el('div', { id: 'song-result', class: 'song-result', hidden: true })
        ),
        // HAR logs section
        el('section', { 'aria-labelledby': 'links-heading' },
          el('div', { class: 'section-title' },
            el('h2', { id: 'links-heading' }, 'HAR-Logs'),
            el('span', { id: 'media-count', class: 'count' }, '0')
          ),
          el('div', { id: 'media-list', class: 'list empty' }, 'Noch keine FLV-/HLS-Links erkannt.'),
          el('p', { class: 'hint' }, 'Extern gestarteter VLC liegt außerhalb des Companion-Pegelschutzes.')
        ),
        // LIVE logs section
        el('section', { 'aria-labelledby': 'log-heading' },
          el('div', { class: 'section-title' },
            el('h2', { id: 'log-heading' }, 'LIVE-Logs'),
            el('span', { id: 'caption-count', class: 'count' }, '0')
          ),
          el('div', { class: 'button-row' },
            el('button', { id: 'export-log', class: 'secondary' }, 'JSON-L-Export'),
            el('button', { id: 'export-caption-raw', class: 'secondary' }, 'RAW-JSON-Export'),
            el('button', { id: 'clear', class: 'ghost' }, 'Anzeige leeren')
          ),
          el('div', { id: 'caption-list', class: 'list empty' }, 'Noch keine CaptionMessages empfangen.')
        ),
        // Debug section
        el('section', { 'aria-labelledby': 'debug-heading' },
          el('div', { class: 'section-title' },
            el('h2', { id: 'debug-heading' }, 'Debugmodus'),
            el('span', { id: 'debug-count', class: 'count' }, '0')
          ),
          el('label', { class: 'option-row' },
            el('input', { id: 'debug-enabled', type: 'checkbox' }),
            text(' Diagnoseereignisse für diesen Tab protokollieren')
          ),
          el('div', { class: 'button-row' },
            el('button', { id: 'export-debug', class: 'secondary' }, 'Debug exportieren'),
            el('button', { id: 'clear-debug', class: 'ghost' }, 'Debug leeren')
          ),
          el('p', { class: 'muted small' })
        ),
        // Audience modal
        el('div', { id: 'audience-modal', class: 'modal-backdrop', hidden: true },
          el('section', { class: 'modal', role: 'dialog', 'aria-modal': 'true', 'aria-labelledby': 'audience-heading' },
            el('div', { class: 'section-title' },
              el('h2', { id: 'audience-heading' }, 'Im Chat beobachtete Personen'),
              el('button', { id: 'close-audience', class: 'secondary compact', 'aria-label': 'Übersicht schließen' }, 'Schließen')
            ),
            el('p', { id: 'audience-limit', class: 'inline-status' }),
            el('div', { id: 'audience-list', class: 'audience-list' })
          )
        ),
        // Speech settings modal
        el('div', { id: 'speech-settings-modal', class: 'modal-backdrop', hidden: true },
          el('section', { class: 'modal', role: 'dialog', 'aria-modal': 'true', 'aria-labelledby': 'speech-settings-heading' },
            el('div', { class: 'section-title' },
              el('h2', { id: 'speech-settings-heading' }, 'Erweiterte Einstellungen'),
              el('button', { id: 'close-speech-settings', class: 'secondary compact', 'aria-label': 'Einstellungen schließen' }, 'Schließen')
            ),
            el('div', { class: 'settings-grid speech-integration-settings' },
              el('label',
                text('Sprache'),
                el('select', { id: 'speech-language' },
                  el('option', { value: 'auto' }, 'Auto'),
                  el('option', { value: 'de-DE' }, 'Deutsch'),
                  el('option', { value: 'en-US' }, 'Englisch'),
                  el('option', { value: 'ru-RU' }, 'Russisch'),
                  el('option', { value: 'uk-UA' }, 'Ukrainisch'),
                  el('option', { value: 'bg-BG' }, 'Bulgarisch'),
                  el('option', { value: 'sr-RS' }, 'Serbisch'),
                  el('option', { value: 'kk-KZ' }, 'Kasachisch'),
                  el('option', { value: 'zh-CN' }, 'Chinesisch'),
                  el('option', { value: 'ja-JP' }, 'Japanisch'),
                  el('option', { value: 'ko-KR' }, 'Koreanisch'),
                  el('option', { value: 'ar-JO' }, 'Arabisch'),
                  el('option', { value: 'fa-IR' }, 'Persisch'),
                  el('option', { value: 'ur-PK' }, 'Urdu'),
                  el('option', { value: 'hi-IN' }, 'Hindi'),
                  el('option', { value: 'ne-NP' }, 'Nepali'),
                  el('option', { value: 'ml-IN' }, 'Malayalam')
                )
              ),
              el('label',
                text('Stimme'),
                el('select', { id: 'speech-voice' },
                  el('option', { value: '' }, 'Standard')
                )
              ),
              el('label', { id: 'audd-token-setting' },
                el('span', { id: 'audd-token-label' },
                  text('AudD API-Token (optional - '),
                  el('a', { href: 'https://audd.io/', target: '_blank', rel: 'noopener noreferrer' }, 'https://AudD.io'),
                  text(' Trial/Paid)')
                ),
                el('input', { id: 'audd-token', type: 'password', autocomplete: 'off', spellcheck: 'false' })
              ),
              el('label', { id: 'pairing-code-setting' },
                text('Pairing-Code'),
                el('input', { id: 'pairing-code', type: 'password', autocomplete: 'off', spellcheck: 'false' })
              ),
              el('label',
                text('Universal API-Key'),
                el('input', { id: 'universal-caption-api-key', type: 'password', autocomplete: 'off', spellcheck: 'false' })
              )
            ),
            el('label', { class: 'option-row' },
              el('input', { id: 'speak-names', type: 'checkbox', checked: true }),
              text(' Chatnamen sprechen')
            ),
            el('label', { class: 'option-row' },
              el('input', { id: 'shorten-names', type: 'checkbox' }),
              text(' Chatnamen kürzen')
            ),
            el('label', { class: 'option-row auto-chat-refresh' },
              el('input', { id: 'auto-chat-refresh', type: 'checkbox' }),
              text(' Auto-Chat Refresh '),
              el('input', { id: 'auto-chat-refresh-minutes', type: 'number', min: '1', max: '60', step: '1', value: '5', inputmode: 'numeric', 'aria-label': 'Auto-Chat-Refresh in Minuten' }),
              text('min.')
            ),
            el('label', { class: 'option-row' },
              el('input', { id: 'game-mode', type: 'checkbox' }),
              text(' Game-Mode')
            ),
            el('label', { class: 'option-row' },
              el('input', { id: 'filter-external-speech-triggers', type: 'checkbox' }),
              text(' Trigger externer Sprachdienste filtern')
            )
          )
        ),
        // Chat history modal
        el('div', { id: 'chat-history-modal', class: 'modal-backdrop', hidden: true },
          el('section', { class: 'modal', role: 'dialog', 'aria-modal': 'true', 'aria-labelledby': 'chat-history-heading' },
            el('div', { class: 'section-title' },
              el('h2', { id: 'chat-history-heading' }, 'Gesammelte Chatnachrichten'),
              el('button', { id: 'close-chat-history', class: 'secondary compact', 'aria-label': 'Chatzeilen schließen' }, 'Schließen')
            ),
            el('p', { id: 'chat-history-limit', class: 'inline-status' }),
            el('div', { id: 'chat-history-list', class: 'chat-history-list' })
          )
        ),
        // Recommendation modal
        el('div', { id: 'recommendation-modal', class: 'modal-backdrop', hidden: true },
          el('section', { class: 'modal', role: 'dialog', 'aria-modal': 'true', 'aria-labelledby': 'recommendation-modal-heading' },
            el('div', { class: 'section-title' },
              el('h2', { id: 'recommendation-modal-heading' }, 'Gescannte LIVE-Empfehlungen'),
              el('button', { id: 'close-recommendations', class: 'secondary compact', 'aria-label': 'Empfehlungen schließen' }, 'Schließen')
            ),
            el('div', { id: 'recommendation-modal-list', class: 'recommendation-list' })
          )
        ),
        // Notice
        el('p', { id: 'notice', role: 'alert', class: 'notice' }),
        // Connection settings modal
        el('div', { id: 'connection-settings-modal', class: 'modal-backdrop', hidden: true },
          el('section', { class: 'modal', role: 'dialog', 'aria-modal': 'true', 'aria-labelledby': 'connection-settings-heading' },
            el('div', { class: 'section-title' },
              el('h2', { id: 'connection-settings-heading' }, 'Connection-Einstellungen'),
              el('button', { id: 'close-connection-settings', class: 'secondary compact' }, 'Schließen')
            ),
            el('label', { class: 'option-row quick-recover-setting' },
              el('input', { id: 'hook-reconnect', type: 'checkbox' }),
              text(' Hook-Reconnect '),
              el('input', { id: 'hook-reconnect-seconds', type: 'number', min: '1', max: '59', step: '1', value: '3', inputmode: 'numeric', 'aria-label': 'Hook-Reconnect-Wartezeit in Sekunden' }),
              text('Sek.')
            ),
            el('label', { class: 'option-row quick-recover-setting' },
              el('input', { id: 'quick-recover', type: 'checkbox' }),
              text(' Player-Recovery '),
              el('input', { id: 'quick-recover-seconds', type: 'number', min: '1', max: '59', step: '1', value: '3', inputmode: 'numeric', 'aria-label': 'Player-Recovery-Bestätigungszeit in Sekunden' }),
              text('Sek.')
            )
          )
        )
      ),
      el('script', { src: 'content-core.js' }),
      el('script', { src: 'sidepanel.js' })
    )
  );

  return render(htmlTag);
}

// Hauptfunktion: Datei schreiben
function main() {
  const outputFilename = process.argv[2] || 'sidepanel.html';
  const outputPath = path.resolve(outputFilename);
  const htmlContent = generateSidepanelHTML();

  try {
    fs.writeFileSync(outputPath, htmlContent, 'utf8');
    console.log(`Datei erfolgreich erzeugt: ${outputPath}`);
  } catch (err) {
    console.error(`Fehler beim Schreiben der Datei ${outputPath}:`, err.message);
    process.exit(1);
  }
}

main();
