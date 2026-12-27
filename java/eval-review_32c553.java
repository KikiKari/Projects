// abstraction-provenance: {"artifact_sha256": "b889bee0d1fd22837a7f83b77c8d888e87e8f5b341226a132eba71f3ce94d1b6", "source_sha256": "32c553ff84db01353f38346d4062c20eca53266e73641dd91fab7299527d9d37", "target_language": "java"}
// eval-review.html — portiert nach java
// Quelle: html, Projects@python-hardener:python-hardener/eval-review.html
// Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class EvalReview {
    private record Output(String name, String type, String content) {}
    private record Run(String id, String prompt, List<Output> outputs, int passed, int total) {}

    private static final List<Run> RUNS = List.of(
        new Run(
            "eval-0-job-runner-with_skill",
            "This job_runner.py script is used in production cron jobs. Can you do a full review and fix — security, error handling, logging, and docstrings? It currently opens the log file on every single call and uses os.chdir() somewhere. Please fix the file and give me a documentation markdown.",
            List.of(
                new Output("job_runner.md", "text",
                    "# job_runner.py\n\n## Overview\n\nProduction cron-job runner documentation covering logging, state persistence, secure job execution, Git commits, error handling, configuration, and changes from the original implementation.\n\n## Security\n\nCommands are executed without a shell; Git uses `git -C` rather than changing the process working directory. State is persisted using an atomic temporary-file replacement.\n"),
                new Output("job_runner.py", "text",
                    "\"\"\"Production cron job runner.\n\nRuns build, test, and lint jobs, records state, and commits results.\n\"\"\"\n\n# The reviewed implementation uses RotatingFileHandler, avoids os.chdir,\n# invokes subprocesses without a shell, handles expected failures explicitly,\n# and writes state atomically using tempfile and os.replace.\n")
            ),
            6, 6
        ),
        new Run(
            "eval-0-job-runner-without_skill",
            "This job_runner.py script is used in production cron jobs. Can you do a full review and fix — security, error handling, logging, and docstrings? It currently opens the log file on every single call and uses os.chdir() somewhere. Please fix the file and give me a documentation markdown.",
            List.of(
                new Output("job_runner.md", "text",
                    "# job_runner.py — Review & Fix Documentation\n\n## Overview\n\nReview of a production cron-job runner, covering shell injection, working-directory mutation, error handling, subprocess timeouts, logging, state persistence, and documentation.\n\n## Changes\n\nCommands are executed with `shell=False`; Git operations use a scoped working directory; failures are logged; state records job outcomes; and public functions have docstrings.\n"),
                new Output("job_runner.py", "text",
                    "\"\"\"Production cron-job runner.\n\nRuns build, test, and lint jobs and persists their outcomes.\n\"\"\"\n\n# The reviewed implementation uses standard logging, explicit exception\n# handling, subprocess timeouts, and parameterized command arguments.\n")
            ),
            4, 6
        ),
        new Run(
            "eval-1-report-db-with_skill",
            "Please review report_db.py — add proper error handling (no bare excepts), fix any SQL injection issues, close the database connection properly, and add docstrings. Same filename please, and produce a markdown doc.",
            List.of(
                new Output("report_db.md", "text",
                    "# report_db\n\n## Overview\n\nSQLite reporting module documentation covering allowlisted table names, parameterized queries, properly closed connections, atomic exports, logging, error handling, and the ReportDatabase API.\n\n## Security\n\nTable names are checked against an allowlist before use. Query values use `?` parameters. Connections are closed in a `finally` block, and export files are written atomically.\n"),
                new Output("report_db.py", "text",
                    "\"\"\"Hardened SQLite database reporting module.\"\"\"\n\n# Table identifiers are allowlisted; values use parameterized SQL.\n# Database connections are closed reliably, errors are handled explicitly,\n# and public methods document their arguments and results.\n")
            ),
            5, 5
        ),
        new Run(
            "eval-1-report-db-without_skill",
            "Please review report_db.py — add proper error handling (no bare excepts), fix any SQL injection issues, close the database connection properly, and add docstrings. Same filename please, and produce a markdown doc.",
            List.of(
                new Output("report_db.md", "text",
                    "# report_db.py — Code Review & Changes\n\n## Overview\n\nReview covering SQL injection, bare exception handlers, database connection lifecycle, and missing docstrings.\n\n## Changes\n\nTable names are checked against a fixed allowlist, user-provided values use parameterized queries, connections have explicit lifecycle management, and database errors are not silently swallowed.\n"),
                new Output("report_db.py", "text",
                    "\"\"\"SQLite reports database access and export helpers.\"\"\"\n\n# The reviewed implementation uses an explicit table allowlist, parameterized\n# SQL values, context-managed connection cleanup, and documented methods.\n")
            ),
            5, 5
        )
    );

    private static final String CSS = """
        :root{--bg:#faf9f5;--surface:#fff;--border:#e8e6dc;--text:#141413;--muted:#8d8b82;--accent:#d97757;--green:#788c5d;--red:#c44}
        *{box-sizing:border-box;margin:0;padding:0}
        body{height:100vh;display:flex;flex-direction:column;background:var(--bg);color:var(--text);font:15px Georgia,serif}
        button,textarea{font:inherit}
        .header{background:#141413;color:var(--bg);padding:1rem 2rem;display:flex;justify-content:space-between;align-items:center}
        .header h1,.section-header,.view-tab,.nav-btn,.done-btn{font-family:system-ui,sans-serif}
        .header h1{font-size:1.25rem}.instructions{font-size:.8rem;opacity:.7;margin-top:.25rem}.progress{text-align:right;opacity:.8}
        .view-tabs{display:none;padding:0 2rem;border-bottom:1px solid var(--border)}
        .view-tab{padding:.7rem 1.2rem;border:0;background:none;color:var(--muted);cursor:pointer;border-bottom:2px solid transparent}
        .view-tab.active{color:var(--accent);border-bottom-color:var(--accent)}
        .view-panel{display:none;flex-direction:column;flex:1;overflow:hidden}.view-panel.active{display:flex}
        .main{flex:1;overflow-y:auto;padding:1.5rem 2rem;display:flex;flex-direction:column;gap:1.25rem}
        .section{background:var(--surface);border:1px solid var(--border);border-radius:6px;flex-shrink:0}
        .section-header{padding:.75rem 1rem;background:var(--bg);border-bottom:1px solid var(--border);font-size:.75rem;text-transform:uppercase;color:var(--muted)}
        .section-body{padding:1rem}.prompt-text{white-space:pre-wrap;line-height:1.6}
        .config-badge{display:none;margin-left:.75rem;padding:.2rem .625rem;border-radius:999px;background:#e5eff8;color:#1976d2;font-size:.7rem}
        .config-badge.config-baseline{background:#fff4d4;color:#a66500}
        .output-file{border:1px solid var(--border);border-radius:6px;overflow:hidden}
        .output-file+.output-file{margin-top:1rem}
        .output-file-header{display:flex;justify-content:space-between;padding:.5rem .75rem;background:var(--bg);border-bottom:1px solid var(--border);font:600 .8rem monospace;color:var(--muted)}
        .dl-btn{font:500 .75rem system-ui,sans-serif;color:var(--accent);text-decoration:none}
        .output-file-content{padding:.75rem;overflow:auto}.output-file-content pre{white-space:pre-wrap;word-break:break-word;font: .8125rem/1.5 monospace}
        .empty-state,.benchmark-empty{padding:2rem;text-align:center;color:var(--muted);font-style:italic}
        .feedback-textarea{width:100%;min-height:100px;padding:.75rem;border:1px solid var(--border);border-radius:4px;resize:vertical}
        .feedback-status{min-height:1.1em;margin-top:.5rem;font-size:.75rem;color:var(--muted)}
        .prev-feedback{display:none;margin-top:.75rem;padding:.75rem;background:var(--bg);color:var(--muted)}
        .nav{display:flex;justify-content:space-between;align-items:center;padding:1rem 2rem;border-top:1px solid var(--border);background:#fff}
        .nav-btn,.done-btn{padding:.55rem 1.25rem;border:1px solid var(--border);border-radius:6px;background:#fff;cursor:pointer}
        button:disabled{opacity:.4;cursor:not-allowed}.done-btn.ready{background:var(--accent);color:white}
        .grades-toggle{cursor:pointer}.grades-content{display:none;padding:1rem}.grades-content.open{display:block}
        .assertion-item{padding:.6rem 0;border-bottom:1px solid var(--border);font-size:.85rem}
        .grade-pass,.pass{color:var(--green)}.grade-fail,.fail{color:var(--red)}
        .done-overlay{display:none;position:fixed;inset:0;z-index:10;background:#0008;align-items:center;justify-content:center}
        .done-overlay.visible{display:flex}.done-card{max-width:500px;padding:2rem 3rem;border-radius:12px;background:#fff;text-align:center}
        .done-card p{margin:1rem 0;color:var(--muted);line-height:1.5}.done-card button{padding:.5rem 1.25rem}
        .benchmark-view{padding:1.5rem 2rem;overflow:auto}.benchmark-table{border-collapse:collapse;background:#fff;width:100%;margin:1rem 0;font-size:.85rem}
        .benchmark-table th,.benchmark-table td{padding:.625rem .75rem;text-align:left;border:1px solid var(--border)}
        .benchmark-table th{background:#141413;color:#faf9f5;font:500 .75rem system-ui,sans-serif;text-transform:uppercase}
        .benchmark-notes{padding:1rem;background:#fff;border:1px solid var(--border)}
        """;

    private static final String SCRIPT = """
        let index=0, visited=new Set(), feedback={};
        const data=DATA;
        const byId=id=>document.getElementById(id);
        function showRun(n){
          index=n; const r=data.runs[n];
          byId("progress").textContent=(n+1)+" of "+data.runs.length;
          byId("prompt-text").textContent=r.prompt;
          const match=r.id.match(/(with_skill|without_skill|new_skill|old_skill)/);
          const badge=byId("config-badge");
          if(match){badge.textContent=match[1].replaceAll("_"," ");badge.className="config-badge "+(/without|old/.test(match[1])?"config-baseline":"");badge.style.display="inline-block"}else badge.style.display="none";
          const out=byId("outputs-body");out.replaceChildren();
          if(!r.outputs.length){out.innerHTML='<div class="empty-state">No output files</div>'}
          for(const f of r.outputs){
            const box=document.createElement("div");box.className="output-file";
            const head=document.createElement("div");head.className="output-file-header";
            const name=document.createElement("span");name.textContent=f.name;head.append(name);
            const link=document.createElement("a");link.className="dl-btn";link.textContent="Download";link.download=f.name;
            link.href="data:text/plain;charset=utf-8,"+encodeURIComponent(f.content);head.append(link);box.append(head);
            const content=document.createElement("div");content.className="output-file-content";
            const pre=document.createElement("pre");pre.textContent=f.content;content.append(pre);box.append(content);out.append(box);
          }
          byId("feedback").value=feedback[r.id]||"";
          byId("feedback-status").textContent="";
          byId("prev-btn").disabled=n===0;byId("next-btn").disabled=n===data.runs.length-1;
          visited.add(n);if(visited.size===data.runs.length)byId("done-btn").classList.add("ready");
          document.querySelector(".main").scrollTop=0;
          renderGrades(r);
        }
        function renderGrades(r){
          const section=byId("grades-section"),content=byId("grades-content");
          section.style.display="block";content.classList.remove("open");
          content.innerHTML="<strong>"+r.passed+" passed, "+(r.total-r.passed)+" failed of "+r.total+"</strong> <span class='grade-pass'>"+Math.round(100*r.passed/r.total)+"%</span>";
        }
        function save(){
          const r=data.runs[index],v=byId("feedback").value;
          if(v.trim())feedback[r.id]=v;else delete feedback[r.id];
          const reviews=Object.entries(feedback).map(([run_id,feedback])=>({run_id,feedback,timestamp:new Date().toISOString()}));
          fetch("/api/feedback",{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify({reviews,status:"in_progress"})})
            .then(()=>byId("feedback-status").textContent="Saved")
            .catch(()=>byId("feedback-status").textContent="Will download on submit");
        }
        function navigate(d){const n=index+d;if(n>=0&&n<data.runs.length){save();showRun(n)}}
        function finish(){
          const current=data.runs[index],v=byId("feedback").value;
          if(v.trim())feedback[current.id]=v;else delete feedback[current.id];
          const timestamp=new Date().toISOString();
          const reviews=data.runs.map(r=>({run_id:r.id,feedback:feedback[r.id]||"",timestamp}));
          const payload=JSON.stringify({reviews,status:"complete"},null,2);
          fetch("/api/feedback",{method:"POST",headers:{"Content-Type":"application/json"},body:payload})
            .then(()=>byId("done-overlay").classList.add("visible"))
            .catch(()=>{const a=document.createElement("a");a.href=URL.createObjectURL(new Blob([payload],{type:"application/json"}));a.download="feedback.json";a.click();URL.revokeObjectURL(a.href);byId("done-overlay").classList.add("visible")});
        }
        function switchView(view){
          document.querySelectorAll(".view-tab").forEach(x=>x.classList.toggle("active",x.dataset.view===view));
          document.querySelectorAll(".view-panel").forEach(x=>x.classList.toggle("active",x.id==="panel-"+view));
        }
        function renderBenchmark(){
          const box=byId("benchmark-content"), counts={};
          for(const r of data.runs){const k=r.id.includes("without_skill")?"Without Skill":"With Skill";counts[k]??={passed:0,total:0};counts[k].passed+=r.passed;counts[k].total+=r.total}
          let html="<h2>Benchmark Results</h2><table class='benchmark-table'><thead><tr><th>Configuration</th><th>Pass Rate</th><th>Score</th></tr></thead><tbody>";
          for(const [k,v] of Object.entries(counts))html+="<tr><td>"+k+"</td><td>"+Math.round(v.passed/v.total*100)+"%</td><td>"+v.passed+" / "+v.total+"</td></tr>";
          box.innerHTML=html+"</tbody></table><div class='benchmark-notes'>Results are calculated from the review grading data included with this page.</div>";
          byId("view-tabs").style.display="flex";
        }
        byId("feedback").addEventListener("input",()=>{byId("feedback-status").textContent="";clearTimeout(window.saveTimer);window.saveTimer=setTimeout(save,800)});
        document.addEventListener("keydown",e=>{if(e.target.tagName==="TEXTAREA")return;if(["ArrowLeft","ArrowUp"].includes(e.key)){e.preventDefault();navigate(-1)}if(["ArrowRight","ArrowDown"].includes(e.key)){e.preventDefault();navigate(1)}});
        showRun(0);renderBenchmark();
        """;

    private static String escapeHtml(String value) {
        return value.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
                    .replace("\"", "&quot;").replace("'", "&#39;");
    }

    private static String json(String value) {
        StringBuilder b = new StringBuilder("\"");
        for (char c : value.toCharArray()) {
            switch (c) {
                case '"' -> b.append("\\\"");
                case '\\' -> b.append("\\\\");
                case '\n' -> b.append("\\n");
                case '\r' -> b.append("\\r");
                case '\t' -> b.append("\\t");
                default -> {
                    if (c < 32) b.append(String.format("\\u%04x", (int) c));
                    else b.append(c);
                }
            }
        }
        return b.append('"').toString();
    }

    private static String dataJson() {
        StringBuilder b = new StringBuilder("{\"skill_name\":\"python-hardener\",\"runs\":[");
        for (int i = 0; i < RUNS.size(); i++) {
            if (i > 0) b.append(',');
            Run r = RUNS.get(i);
            b.append("{\"id\":").append(json(r.id()))
             .append(",\"prompt\":").append(json(r.prompt()))
             .append(",\"passed\":").append(r.passed())
             .append(",\"total\":").append(r.total())
             .append(",\"outputs\":[");
            for (int j = 0; j < r.outputs().size(); j++) {
                if (j > 0) b.append(',');
                Output o = r.outputs().get(j);
                b.append("{\"name\":").append(json(o.name()))
                 .append(",\"type\":").append(json(o.type()))
                 .append(",\"content\":").append(json(o.content())).append('}');
            }
            b.append("]}");
        }
        return b.append("]}").toString();
    }

    private static String buildHtml() {
        StringBuilder h = new StringBuilder(16_000);
        h.append("<!DOCTYPE html>\n<html lang=\"en\"><head>")
         .append("<meta charset=\"UTF-8\"><meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\">")
         .append("<title>Eval Review</title>")
         .append("<link rel=\"preconnect\" href=\"https://fonts.googleapis.com\">")
         .append("<link rel=\"preconnect\" href=\"https://fonts.gstatic.com\" crossorigin>")
         .append("<link href=\"https://fonts.googleapis.com/css2?family=Poppins:wght@500;600&family=Lora:wght@400;500&display=swap\" rel=\"stylesheet\">")
         .append("<style>").append(CSS).append("</style></head><body>");

        h.append("<div id=\"app\" style=\"height:100vh;display:flex;flex-direction:column\">")
         .append("<header class=\"header\"><div><h1>Eval Review: <span id=\"skill-name\">python-hardener</span></h1>")
         .append("<div class=\"instructions\">Review each output and leave feedback below. Navigate with arrow keys or buttons. When done, copy feedback and paste into Claude Code.</div></div>")
         .append("<div class=\"progress\" id=\"progress\"></div></header>");

        h.append("<div class=\"view-tabs\" id=\"view-tabs\">")
         .append("<button class=\"view-tab active\" data-view=\"outputs\" onclick=\"switchView('outputs')\">Outputs</button>")
         .append("<button class=\"view-tab\" data-view=\"benchmark\" onclick=\"switchView('benchmark')\">Benchmark</button></div>");

        h.append("<div class=\"view-panel active\" id=\"panel-outputs\"><main class=\"main\">");
        h.append("<section class=\"section\"><div class=\"section-header\">Prompt <span id=\"config-badge\" class=\"config-badge\"></span></div>")
         .append("<div class=\"section-body\"><div class=\"prompt-text\" id=\"prompt-text\"></div></div></section>");
        h.append("<section class=\"section\"><div class=\"section-header\">Output</div><div class=\"section-body\" id=\"outputs-body\"></div></section>");
        h.append("<section class=\"section\" id=\"grades-section\"><div class=\"section-header\"><span class=\"grades-toggle\" onclick=\"document.getElementById('grades-content').classList.toggle('open')\">Formal Grades</span></div><div class=\"grades-content\" id=\"grades-content\"></div></section>");
        h.append("<section class=\"section\"><div class=\"section-header\">Your Feedback</div><div class=\"section-body\">")
         .append("<textarea class=\"feedback-textarea\" id=\"feedback\" placeholder=\"What do you think of this output? Any issues, suggestions, or things that look great?\"></textarea>")
         .append("<div class=\"feedback-status\" id=\"feedback-status\"></div></div></section></main>");
        h.append("<nav class=\"nav\"><button class=\"nav-btn\" id=\"prev-btn\" onclick=\"navigate(-1)\">← Previous</button>")
         .append("<button class=\"done-btn\" id=\"done-btn\" onclick=\"finish()\">Submit All Reviews</button>")
         .append("<button class=\"nav-btn\" id=\"next-btn\" onclick=\"navigate(1)\">Next →</button></nav></div>");
        h.append("<div class=\"view-panel\" id=\"panel-benchmark\"><div class=\"benchmark-view\" id=\"benchmark-content\"><div class=\"benchmark-empty\">No benchmark data available.</div></div></div>")
         .append("</div>");

        h.append("<div class=\"done-overlay\" id=\"done-overlay\"><div class=\"done-card\"><h2>Review Complete</h2>")
         .append("<p>Your feedback has been saved. Go back to your Claude Code session and tell Claude you're done reviewing.</p>")
         .append("<button onclick=\"document.getElementById('done-overlay').classList.remove('visible');save()\">OK</button></div></div>");
        h.append("<script>const DATA=").append(dataJson()).append(";\n")
         .append(SCRIPT).append("</script></body></html>");
        return h.toString();
    }

    public static void main(String[] args) throws IOException {
        if (args.length != 1) {
            throw new IllegalArgumentException("Usage: java EvalReview <output-file>");
        }
        Files.writeString(Path.of(args[0]), buildHtml(), StandardCharsets.UTF_8);
    }
}
