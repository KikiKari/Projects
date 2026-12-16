// abstraction-provenance: {"artifact_sha256": "bd09a6d13ce13c0b0605f30eb74d55491bdfcb81fc3bfd62b11cf255177799f1", "source_sha256": "022885dd1cc9ffce3391c5884aff0801c07f1a1b0c1a09c24385e6c697ba1a3b", "target_language": "java"}
// visual-qa.mjs — portiert nach java
// Quelle: javascript, Onboarding@main:scripts/visual-qa.mjs
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

import com.microsoft.playwright.*;
import com.microsoft.playwright.options.*;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.stream.Collectors;

public class VisualQa {

    static final class Resolution {
        final String name;
        final int width;
        final int height;

        Resolution(String name, int width, int height) {
            this.name = name;
            this.width = width;
            this.height = height;
        }
    }

    static final class ManifestEntry {
        final String engine;
        final String res;
        final String file;
        final String phase;

        ManifestEntry(String engine, String res, String file, String phase) {
            this.engine = engine;
            this.res = res;
            this.file = file;
            this.phase = phase;
        }
    }

    static final List<Resolution> RESOLUTIONS = Arrays.asList(
        new Resolution("desktop-1920", 1920, 1080),
        new Resolution("desktop-1366", 1366, 768),
        new Resolution("laptop-1440", 1440, 900),
        new Resolution("tablet-1024", 1024, 768),
        new Resolution("mobile-390", 390, 844)
    );

    static final String[] CHROME_PATHS = {
        "/usr/bin/google-chrome-stable",
        "/usr/bin/google-chrome"
    };

    static List<String> args;
    static Playwright playwright;

    static String flag(String name, String def) {
        int i = args.indexOf("--" + name);
        if (i >= 0 && i + 1 < args.size()
            && !args.get(i + 1).isEmpty()
            && !args.get(i + 1).startsWith("--")) {
            return args.get(i + 1);
        }
        return def;
    }

    static boolean has(String name) {
        return args.contains("--" + name);
    }

    static Browser launch(String engine) {
        if ("chrome".equals(engine)) {
            String proxy = System.getenv("HTTPS_PROXY");
            if (proxy == null) {
                proxy = System.getenv("https_proxy");
            }
            BrowserType.LaunchOptions options = new BrowserType.LaunchOptions()
                .setExecutablePath(Paths.get(CHROME_PATHS[0]));
            if (proxy != null) {
                options.setProxy(new Proxy(proxy).setBypass("localhost,127.0.0.1,::1"));
            }
            List<String> launchArgs = new ArrayList<>();
            launchArgs.add("--autoplay-policy=no-user-gesture-required");
            launchArgs.add("--no-sandbox");
            // externe HTTPS-Ziele: TLS 1.2 max gegen den MITM-Proxy-Reset
            if (proxy != null) {
                launchArgs.add("--ssl-version-max=tls1.2");
            }
            options.setArgs(launchArgs);
            return playwright.chromium().launch(options);
        }
        if ("firefox".equals(engine)) {
            return playwright.firefox().launch();
        }
        if ("webkit".equals(engine)) {
            return playwright.webkit().launch();
        }
        throw new IllegalArgumentException("Unbekannte Engine: " + engine);
    }

    public static void main(String[] argv) {
        args = Arrays.asList(argv);
        List<String> positional = args.stream()
            .filter(a -> !a.startsWith("--"))
            .collect(Collectors.toList());

        String url = (positional.isEmpty() || positional.get(0).isEmpty())
            ? "http://localhost:3000"
            : positional.get(0);
        String out = flag("out", "/tmp/visual-qa");
        int wait = Integer.parseInt(flag("wait", "3500"));
        String click = flag("click", null);
        boolean full = has("full");
        List<String> engines = Arrays.stream(flag("engines", "chrome").split(","))
            .map(String::trim)
            .collect(Collectors.toList());

        try {
            Files.createDirectories(Paths.get(out));
        } catch (IOException e) {
            System.err.println("Ausgabeverzeichnis konnte nicht erstellt werden: " + e.getMessage());
            return;
        }

        List<ManifestEntry> manifest = new ArrayList<>();
        playwright = Playwright.create();

        try {
            for (String engine : engines) {
                Browser browser;
                try {
                    browser = launch(engine);
                } catch (Exception e) {
                    System.err.println("[" + engine + "] Start fehlgeschlagen: " + e.getMessage());
                    continue;
                }
                try {
                    for (Resolution res : RESOLUTIONS) {
                        BrowserContext ctx = browser.newContext(new Browser.NewContextOptions()
                            .setViewportSize(res.width, res.height)
                            .setDeviceScaleFactor(1));
                        Page page = ctx.newPage();
                        try {
                            page.navigate(url, new Page.NavigateOptions()
                                .setWaitUntil(WaitUntilState.NETWORKIDLE)
                                .setTimeout(60000));
                            page.waitForTimeout(wait);
                            if (click != null) {
                                try {
                                    page.getByRole(AriaRole.BUTTON, new Page.GetByRoleOptions().setName(click))
                                        .first()
                                        .click(new Locator.ClickOptions().setTimeout(8000));
                                    page.waitForTimeout(2000);
                                } catch (Exception e) {
                                    System.err.println("[" + engine + "/" + res.name + "] Klick '"
                                        + click + "' fehlgeschlagen: " + e.getMessage());
                                }
                            }
                            Path file = Paths.get(out, engine + "-" + res.name + ".png");
                            page.screenshot(new Page.ScreenshotOptions()
                                .setPath(file)
                                .setFullPage(full));
                            String phase;
                            try {
                                phase = page.locator("[data-pond-phase]").getAttribute("data-pond-phase");
                            } catch (Exception e) {
                                phase = null;
                            }
                            manifest.add(new ManifestEntry(engine, res.name, file.toString(), phase));
                            System.out.println(String.format(
                                "OK  %-8s %-13s phase=%s  %s",
                                engine, res.name, phase != null ? phase : "-", file));
                        } catch (Exception e) {
                            System.err.println("ERR " + engine + "/" + res.name + ": " + e.getMessage());
                        } finally {
                            ctx.close();
                        }
                    }
                } finally {
                    browser.close();
                }
            }
        } finally {
            playwright.close();
        }

        System.out.println("\n" + manifest.size() + " Screenshots in " + out);
    }
}
