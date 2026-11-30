// abstraction-provenance: {"artifact_sha256": "47095bc43636c08163a60bc3bacc1580b3fedf7b37dc3c292baa69f995a6428e", "source_sha256": "85c10749ac4985dfb3dc810211a5e3ccc7a7f2467f05476cc255a24ddf0989a8", "target_language": "c"}
// telegram-monitor-uebersicht.css — portiert nach c
// Quelle: css, Projects@abstractions:css/telegram-monitor-uebersicht.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>

void write_css_file(const char *filename) {
    FILE *file = fopen(filename, "w");
    if (!file) {
        perror("Failed to open file");
        exit(EXIT_FAILURE);
    }

    fprintf(file, "/* abstraction-provenance: {\"artifact_sha256\": \"5b8cfaaba77e653e13e5534372bd3b6fd0149728a758265aafaff7c082e0de88\", \"source_sha256\": \"bdaea3cd05017579d05e8b52ede1035ca4c79a0f4611b00db39ddc11d8950ab4\", \"target_language\": \"css\"} */\n");
    fprintf(file, "/* telegram-monitor-uebersicht.html — portiert nach css */\n");
    fprintf(file, "/* Quelle: html, Projects@Telegram-Monitor:telegram-monitor-uebersicht.html */\n");
    fprintf(file, "/* Erzeugt: 2026-11-27 durch ABSTRACTIONS_MANAGER.py */\n\n");

    fprintf(file, ":root{\n");
    fprintf(file, "  --bg:#ffffff; --soft:#f6f7f9; --line:#e3e6ea; --text:#16191d; --muted:#6b7280;\n");
    fprintf(file, "  --accent:#2481cc; --accent-soft:#e8f2fb; --discord:#5865f2; --discord-soft:#eceefe;\n");
    fprintf(file, "  --ok:#15803d; --ok-soft:#e7f6ec; --err:#b91c1c; --err-soft:#fdeceb;\n");
    fprintf(file, "  --warn:#b45309; --warn-soft:#fdf3e3;\n");
    fprintf(file, "  color-scheme: light;\n");
    fprintf(file, "}\n");
    
    fprintf(file, "*{box-sizing:border-box}\n");
    
    fprintf(file, "body{margin:0;background:var(--bg);color:var(--text);\n");
    fprintf(file, "     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}\n");
    
    fprintf(file, ".wrap{max-width:940px;margin:0 auto;padding:4px 2px 40px}\n");
    
    fprintf(file, "h1{font-size:20px;margin:0 0 4px}\n");
    
    fprintf(file, "h2{font-size:14px;margin:26px 0 10px;text-transform:uppercase;letter-spacing:.05em;\n");
    fprintf(file, "   color:var(--muted);font-weight:650}\n");
    
    fprintf(file, ".sub{color:var(--muted);font-size:13px;margin:0 0 12px}\n");
    
    fprintf(file, ".bar{display:flex;gap:8px;flex-wrap:wrap;align-items:center;margin:12px 0 6px}\n");
    
    fprintf(file, "select,input{font:inherit;border:1px solid var(--line);border-radius:8px;padding:7px 10px;\n");
    fprintf(file, "             background:var(--bg);color:var(--text)}\n");
    
    fprintf(file, "button{font:inherit;font-weight:600;border:1px solid var(--line);background:var(--bg);\n");
    fprintf(file, "       color:var(--text);border-radius:8px;padding:7px 13px;cursor:pointer}\n");
    
    fprintf(file, "button.primary{background:var(--accent);border-color:var(--accent);color:#fff}\n");
    
    fprintf(file, "button:disabled{opacity:.55;cursor:default}\n");
    
    fprintf(file, ".live{display:inline-flex;align-items:center;gap:7px;font-size:12.5px;color:var(--muted);\n");
    fprintf(file, "      font-weight:600}\n");
    
    fprintf(file, ".dot{width:9px;height:9px;border-radius:50%;background:var(--ok);\n");
    fprintf(file, "     animation:pulse 1.8s infinite}\n");
    
    fprintf(file, ".dot.paused{background:var(--muted);animation:none}\n");
    
    fprintf(file, ".dot.err{background:var(--err);animation:none}\n");
    
    fprintf(file, "@keyframes pulse{0%%,100%%{opacity:1}50%%{opacity:.3}}\n");
    
    fprintf(file, ".chips{display:flex;gap:6px;flex-wrap:wrap;margin:8px 0 4px}\n");
    
    fprintf(file, ".chip{font-size:11.5px;padding:3px 9px;border-radius:99px;background:var(--ok-soft);\n");
    fprintf(file, "      color:var(--ok);font-weight:650}\n");
    
    fprintf(file, ".chip.off{background:var(--soft);color:var(--muted)}\n");
    
    fprintf(file, ".chip.mode{background:var(--accent-soft);color:var(--accent)}\n");
    
    fprintf(file, ".chip.warn{background:var(--warn-soft);color:var(--warn)}\n");
    
    fprintf(file, ".card{border:1px solid var(--line);border-radius:12px;padding:14px 16px;margin-bottom:10px}\n");
    
    fprintf(file, ".head{display:flex;gap:11px;align-items:flex-start}\n");
    
    fprintf(file, ".avatar{width:38px;height:38px;border-radius:50%%;object-fit:cover;background:var(--soft);flex:none}\n");
    
    fprintf(file, ".title{font-weight:650;font-size:15px;display:flex;gap:7px;align-items:center;flex-wrap:wrap}\n");
    
    fprintf(file, ".meta{color:var(--muted);font-size:12.5px;margin-top:2px}\n");
    
    fprintf(file, ".desc{font-size:13.5px;margin-top:7px;white-space:pre-wrap}\n");
    
    fprintf(file, ".tag{font-size:11px;padding:2px 7px;border-radius:5px;background:var(--soft);\n");
    fprintf(file, "     color:var(--muted);font-weight:650}\n");
    
    fprintf(file, ".tag.tg{background:var(--accent-soft);color:var(--accent)}\n");
    
    fprintf(file, ".tag.dc{background:var(--discord-soft);color:var(--discord)}\n");
    
    fprintf(file, ".tag.ok{background:var(--ok-soft);color:var(--ok)}\n");
    
    fprintf(file, ".tag.no{background:var(--err-soft);color:var(--err)}\n");
    
    fprintf(file, ".score{font-variant-numeric:tabular-nums;font-size:11.5px;color:var(--muted);\n");
    fprintf(file, "       border:1px solid var(--line);border-radius:5px;padding:1px 6px}\n");
    
    fprintf(file, ".stream{max-height:430px;overflow:auto;border:1px solid var(--line);border-radius:10px;\n");
    fprintf(file, "        padding:4px 12px;margin-top:11px;background:var(--soft)}\n");
    
    fprintf(file, ".post{border-left:3px solid var(--accent-soft);padding:6px 0 6px 11px;margin:9px 0;\n");
    fprintf(file, "      background:var(--bg);border-radius:0 6px 6px 0;padding-right:8px}\n");
    
    fprintf(file, ".post.fresh{border-left-color:var(--ok);background:#f3fbf5}\n");
    
    fprintf(file, ".when{color:var(--muted);font-size:12px}\n");
    
    fprintf(file, ".txt{font-size:13.5px;white-space:pre-wrap;margin-top:3px;word-break:break-word}\n");
    
    fprintf(file, ".reac{font-size:12px;color:var(--muted);margin-top:4px}\n");
    
    fprintf(file, ".new-badge{background:var(--ok);color:#fff;font-size:10.5px;font-weight:700;\n");
    fprintf(file, "           padding:1px 6px;border-radius:4px;margin-left:6px}\n");
    
    fprintf(file, ".empty{color:var(--muted);border:1px dashed var(--line);border-radius:10px;\n");
    fprintf(file, "       padding:16px;text-align:center;font-size:13.5px}\n");
    
    fprintf(file, ".errbox{background:var(--err-soft);border:1px solid #f5c6c2;color:var(--err);\n");
    fprintf(file, "        padding:9px 12px;border-radius:8px;font-size:13px;margin-top:8px}\n");
    
    fprintf(file, ".note{background:var(--soft);border:1px solid var(--line);border-radius:10px;\n");
    fprintf(file, "      padding:12px 14px;font-size:13.5px;color:var(--muted);margin-top:18px}\n");
    
    fprintf(file, ".note b{color:var(--text)}\n");
    
    fprintf(file, "code{background:var(--soft);padding:1px 5px;border-radius:4px;font-size:12.5px;\n");
    fprintf(file, "     font-family:ui-monospace,SFMono-Regular,Menlo,monospace}\n");
    
    fprintf(file, "a{color:var(--accent);text-decoration:none} a:hover{text-decoration:underline}\n");
    
    fprintf(file, "details{margin-top:20px;border:1px solid var(--line);border-radius:12px;padding:12px 14px}\n");
    
    fprintf(file, "summary{cursor:pointer;font-weight:650;font-size:14px}\n");

    fclose(file);
}

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Usage: %s <output_filename>\n", argv[0]);
        return EXIT_FAILURE;
    }

    write_css_file(argv[1]);
    return EXIT_SUCCESS;
}
