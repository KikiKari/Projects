#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "5615047a49c3c7679bc108a3e4f97cef9c588fbef660251a03c3d91d22525b1a", "source_sha256": "e90219318254f9b20057962724b153b7476a0511846415f2cc0a38bd9baa14f5", "target_language": "perl6"}
# tiktok-check-profile.js — portiert nach perl6
# Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-check-profile.js
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

if @*ARGS.elems == 0 || !@*ARGS[0] {
    note 'Usage: node tiktok-check-profile.js <username>';
    exit 1;
}

my $username = @*ARGS[0].subst(/^ \@+/, '');
if !$username {
    note 'Username must not be empty';
    exit 1;
}

my $raw-limit = %*ENV<TIKTOK_MAX_LOAD_PER_CPU>;
if $raw-limit.defined {
    my $limit = try { $raw-limit.trim.Num };
    if $limit.defined && $limit > 0 && $limit.abs < Inf {
        my $load;
        my $load-file = '/proc/loadavg'.IO;
        if $load-file.r {
            $load = try { $load-file.slurp.words[0].Num };
        }

        my $cpu-count = 0;
        my $cpu-file = '/proc/cpuinfo'.IO;
        if $cpu-file.r {
            $cpu-count = $cpu-file.slurp.lines.grep(*.starts-with('processor')).elems;
        }
        if $cpu-count < 1 {
            my $getconf = try { qx/getconf _NPROCESSORS_ONLN/.trim.Int };
            $cpu-count = $getconf // 1;
        }
        $cpu-count = 1 if $cpu-count < 1;

        if $load.defined {
            my $normalized-load = $load / $cpu-count;
            if $normalized-load > $limit {
                note sprintf('NODE_BUSY normalizedLoad=%.2f limit=%s', $normalized-load, $limit);
                exit 75;
            }
        }
    }
}

my $backend = q:to/JS/;
const { chromium } = require('playwright');

async function checkLiveStatus(username) {
    const browser = await chromium.launch({ headless: true });
    const context = await browser.newContext({
        userAgent: 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
        viewport: { width: 1920, height: 1080 }
    });
    const page = await context.newPage();

    try {
        // Zur Profilseite navigieren
        await page.goto(`https://www.tiktok.com/@${username}`, {
            waitUntil: 'domcontentloaded',
            timeout: 30000
        });

        // Auf den initialen Seitenaufbau warten
        await page.waitForTimeout(2000);

        // DSGVO-Banner schließen - mehrere Varianten probieren
        // Variante 1: "Verstanden" Button (deutsch)
        const verstandenButton = await page.$('button:has-text("Verstanden"), [data-e2e="cookie-banner-accept"], button:has-text("Accept")');
        if (verstandenButton) {
            await verstandenButton.click().catch(() => {});
            await page.waitForTimeout(1000);
        }

        // Variante 2: Andere Cookie-Buttons
        const cookieSelectors = [
            'button:has-text("Akzeptieren")',
            'button:has-text("Alle akzeptieren")',
            'button:has-text("Allow all")',
            'button:has-text("Accept all")',
            'button.TUXButton:has-text("Accept")',
            '[data-testid="cookie-policy-banner-accept"]'
        ];

        for (const selector of cookieSelectors) {
            const btn = await page.$(selector);
            if (btn) {
                await btn.click().catch(() => {});
                await page.waitForTimeout(500);
                break;
            }
        }

        // Auf vollständiges Laden warten ("Erneute Veröffentlichungen"-Reiter)
        // Dieser Reiter erscheint erst, wenn die Seite komplett geladen ist
        await page.waitForTimeout(3000);

        // Zusätzlich auf network idle für API-Aufrufe warten
        try {
            await page.waitForLoadState('networkidle', { timeout: 5000 });
        } catch (e) {
            // Ignorieren - die Seite sollte trotzdem genug geladen sein
        }

        // Noch einmal auf die Live-Status-Prüfung durch TikTok warten
        await page.waitForTimeout(2000);

        // Screenshot zur Fehlersuche (optional, nur wenn DEBUG=1)
        if (process.env.DEBUG === '1') {
            await page.screenshot({ path: `/tmp/tiktok-${username}.png` });
        }

        // Nach LIVE-Indikatoren suchen
        // Methode 1: data-e2e="live-icon"
        const profileScope = page.locator(
            '[data-e2e="creator-page-header"], [data-e2e="profile-avatar"]'
        );
        const liveIcon = profileScope.locator('[data-e2e="live-icon"]').first();
        const liveIconVisible = await liveIcon.isVisible().catch(() => false);

        // Methode 2: LIVE-Text/Badge (auf Profilkopf/Avatar beschränkt)
        let liveBadgeVisible = false;
        const profileBadge = profileScope.getByText(/^LIVE$/i).first();
        liveBadgeVisible = await profileBadge.isVisible().catch(() => false);

        // Methode 3: Roter Rahmen um das Profilbild - mehrere Selektoren
        const profileSelectors = [
            'img[data-e2e="avatar"]',
            'div[data-e2e="profile-avatar"] img',
            '[data-e2e="creator-page-header"] img[alt*="profile"]'
        ];

        let hasLiveBorder = false;
        for (const selector of profileSelectors) {
            const profileImg = await page.$(selector);
            if (profileImg) {
                const styles = await profileImg.evaluate(el => {
                    const computed = window.getComputedStyle(el);
                    const parent = el.parentElement;
                    const parentComputed = parent ? window.getComputedStyle(parent) : null;
                    return {
                        borderColor: computed.borderColor,
                        borderStyle: computed.borderStyle,
                        borderWidth: computed.borderWidth,
                        outlineColor: computed.outlineColor,
                        boxShadow: computed.boxShadow,
                        parentBorderColor: parentComputed ? parentComputed.borderColor : null,
                        parentBorderStyle: parentComputed ? parentComputed.borderStyle : null,
                        parentBorderWidth: parentComputed ? parentComputed.borderWidth : null
                    };
                });

                // Nach roten/live-farbigen Rahmen suchen
                const redIndicators = [
                    styles.borderColor,
                    styles.outlineColor,
                    styles.parentBorderColor
                ];

                for (const color of redIndicators) {
                    if (color && (color.includes('255') || color.includes('red') || color.includes('rgb(254') || color.includes('fe2c55') || color.includes('#fe2c'))) {
                        hasLiveBorder = true;
                        break;
                    }
                }

                // Box-Shadow als Live-Indikator (TikTok verwendet oft Glow-Effekte)
                if (styles.boxShadow && (styles.boxShadow.includes('255') || styles.boxShadow.includes('254'))) {
                    hasLiveBorder = true;
                }

                if (hasLiveBorder) break;
            }
        }

        // Methode 4: Nach Live-Link oder Live-Button suchen
        const liveLink = await page.$(`a[href*="/@${username}/live"]`);
        const hasLiveLink = liveLink !== null;

        // Methode 5: Nach pulsierendem roten Punkt (Live-Indikator) suchen
        const liveIndicator = profileScope.locator(
            '[class*="live-indicator"], div[class*="LiveBadge"]'
        ).first();
        const liveIndicatorVisible = await liveIndicator.isVisible().catch(() => false);

        const isLive = liveIconVisible || liveBadgeVisible || hasLiveBorder || hasLiveLink || liveIndicatorVisible;

        console.log(JSON.stringify({
            username,
            isLive,
            timestamp: new Date().toISOString(),
            indicators: {
                liveIcon: liveIconVisible,
                liveBadge: liveBadgeVisible,
                liveBorder: hasLiveBorder,
                liveLink: hasLiveLink,
                liveIndicator: liveIndicatorVisible
            }
        }, null, 2));

        await browser.close();
        return isLive;

    } catch (error) {
        await browser.close();
        console.error(JSON.stringify({
            error: true,
            message: error.message,
            stack: error.stack,
            timestamp: new Date().toISOString()
        }));
        process.exit(1);
    }
}

const username = process.argv[1];
checkLiveStatus(username).then(isLive => {
    process.exit(isLive ? 0 : 1);
}).catch(error => {
    console.error(JSON.stringify({
        error: true,
        message: error.message,
        timestamp: new Date().toISOString()
    }));
    process.exit(1);
});
JS

my $proc = try { run 'node', '-e', $backend, $username, :out, :err };
if !$proc.defined {
    note 'Unable to start Node.js Playwright backend';
    exit 1;
}

my $stdout = $proc.out.slurp;
my $stderr = $proc.err.slurp;
print $stdout;
note $stderr if $stderr.chars;
exit($proc.exitcode // 1);
