// abstraction-provenance: {"artifact_sha256": "29a1b633b138b1c077912383b9fb21d4510656d63626ef590a54d8e5d6dc02ce", "source_sha256": "b106449fde0ed210b069d125fd0b17bb17d8c11ecc40e2a91f92e132ccb39c0a", "target_language": "java"}
// viewer_5570a0.css — portiert nach java
// Quelle: css, Projects@abstractions:css/viewer_5570a0.css
// Erzeugt: 2026-12-08 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;

public final class ViewerCssGenerator {

    public static void main(String[] args) throws IOException {
        if (args.length < 1) {
            System.err.println("Usage: java ViewerCssGenerator <output.css>");
            System.exit(1);
        }
        String css = buildCss();
        Path out = Paths.get(args[0]);
        Files.write(out, css.getBytes(StandardCharsets.UTF_8));
    }

    static String buildCss() {
        Css css = new Css();

        css.comment("abstraction-provenance: {\"artifact_sha256\": \"c7a24390f749e18a210d8054e6335a7e46f588cf67f40621b9a7d87ee306b320\", \"source_sha256\": \"5570a085b07264d54b79f629da25edf9cfb15064a4cbbe97186e123bc07bcc14\", \"target_language\": \"css\"}");
        css.comment("viewer.html — portiert nach css");
        css.comment("Quelle: html, Projects@Telegram-Monitor:public/viewer.html");
        css.comment("Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py");
        css.blank();

        css.rule(":root",
                "--bg:#0f1115", "--card:#171a21", "--line:#262b36", "--text:#f2f4f8", "--muted:#9aa3b2",
                "--tt:#fe2c55", "--ok:#22c55e", "--warn:#f59e0b",
                "color-scheme: dark");

        css.atRule("@media (prefers-color-scheme: light)", () -> {
            css.rule(":root",
                    "--bg:#f6f7f9", "--card:#fff", "--line:#e3e6ea", "--text:#16191d", "--muted:#6b7280");
        });

        css.rule("*", "box-sizing:border-box");
        css.rule("body",
                "margin:0", "background:var(--bg)", "color:var(--text)",
                "font:15px/1.5 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif");
        css.rule(".wrap", "max-width:1180px", "margin:0 auto", "padding:16px");
        css.rule("header",
                "display:flex", "gap:12px", "align-items:center", "flex-wrap:wrap", "margin-bottom:12px");
        css.rule("h1", "font-size:17px", "margin:0", "font-weight:650");
        css.rule(".badge",
                "display:inline-flex", "align-items:center", "gap:6px", "font-size:11.5px", "font-weight:700",
                "padding:3px 10px", "border-radius:99px", "background:#2a2f3a", "color:var(--muted)");
        css.rule(".badge.live", "background:var(--tt)", "color:#fff");
        css.rule(".badge .dot", "width:6px", "height:6px", "border-radius:50%", "background:currentColor");
        css.rule(".badge.live .dot", "animation:pulse 1.6s infinite");

        css.atRule("@keyframes pulse", () -> {
            css.rule("0%,100%", "opacity:1");
            css.rule("50%", "opacity:.25");
        });

        css.rule("input,select,button",
                "font:inherit", "border-radius:8px", "border:1px solid var(--line)",
                "background:var(--card)", "color:var(--text)", "padding:9px 12px");
        css.rule("input", "min-width:220px");
        css.rule("button", "cursor:pointer", "font-weight:600");
        css.rule("button.primary", "background:var(--tt)", "border-color:var(--tt)", "color:#fff");
        css.rule(".row",
                "display:flex", "gap:8px", "flex-wrap:wrap", "align-items:center", "margin-bottom:10px");
        css.rule(".grid",
                "display:grid", "grid-template-columns:minmax(0,2fr) minmax(280px,1fr)", "gap:14px");

        css.atRule("@media (max-width:900px)", () -> {
            css.rule(".grid", "grid-template-columns:1fr");
        });

        css.rule(".card",
                "background:var(--card)", "border:1px solid var(--line)", "border-radius:12px", "padding:14px");
        css.rule(".player",
                "position:relative", "width:100%", "aspect-ratio:9/16", "max-height:80vh", "background:#000",
                "border-radius:12px", "overflow:hidden", "border:1px solid var(--line)");
        css.rule(".player iframe",
                "position:absolute", "inset:0", "width:100%", "height:100%", "border:0");
        css.rule(".ph",
                "position:absolute", "inset:0", "display:flex", "flex-direction:column", "gap:10px",
                "align-items:center", "justify-content:center", "color:var(--muted)", "text-align:center", "padding:26px");
        css.rule("h2",
                "font-size:11.5px", "text-transform:uppercase", "letter-spacing:.05em", "color:var(--muted)",
                "margin:0 0 8px", "font-weight:650");
        css.rule(".meta", "color:var(--muted)", "font-size:13px");
        css.rule(".strong", "color:var(--text)", "font-weight:600");
        css.rule(".stream",
                "display:flex", "gap:10px", "padding:6px 0", "border-bottom:1px solid var(--line)", "font-size:13px");
        css.rule(".stream:last-child", "border-bottom:0");
        css.rule(".stream .when",
                "color:var(--muted)", "white-space:nowrap", "font-variant-numeric:tabular-nums");
        css.rule(".stream .t",
                "flex:1", "min-width:0", "overflow:hidden", "text-overflow:ellipsis", "white-space:nowrap");
        css.rule(".stream.now", "color:var(--tt)", "font-weight:650");
        css.rule(".hint",
                "font-size:12.5px", "color:var(--muted)", "line-height:1.45", "margin-top:10px");
        css.rule("a", "color:var(--tt)");
        css.rule("a:hover", "text-decoration:underline");
        css.rule("code",
                "background:rgba(127,127,127,.15)", "padding:1px 5px", "border-radius:4px", "font-size:12.5px",
                "font-family:ui-monospace,SFMono-Regular,Menlo,monospace");

        return css.toString();
    }

    static final class Css {
        private final StringBuilder sb = new StringBuilder();
        private int indent = 0;

        void comment(String text) {
            indent();
            sb.append("/* ").append(text).append(" */\n");
        }

        void blank() {
            sb.append('\n');
        }

        void rule(String selector, String... declarations) {
            indent();
            sb.append(selector).append("{\n");
            indent++;
            for (String declaration : declarations) {
                indent();
                sb.append(declaration).append(";\n");
            }
            indent--;
            indent();
            sb.append("}\n");
        }

        void atRule(String prelude, Runnable body) {
            indent();
            sb.append(prelude).append("{\n");
            indent++;
            body.run();
            indent--;
            indent();
            sb.append("}\n");
        }

        private void indent() {
            for (int i = 0; i < indent; i++) {
                sb.append("  ");
            }
        }

        @Override
        public String toString() {
            return sb.toString();
        }
    }
}
