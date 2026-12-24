// abstraction-provenance: {"artifact_sha256": "d42e0048721c74e3151ed4612600e9f6fc608735585d371ca15f6e598dc0d90f", "source_sha256": "32c553ff84db01353f38346d4062c20eca53266e73641dd91fab7299527d9d37", "target_language": "c"}
// eval-review.html — portiert nach c
// Quelle: html, Projects@python-hardener:python-hardener/eval-review.html
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* Write an HTML element with plain text content. */
static void element(FILE *out, const char *tag, const char *attributes,
                    const char *content)
{
    fprintf(out, "<%s%s>%s</%s>\n", tag, attributes, content, tag);
}

static void write_document(FILE *out)
{
    fputs("<!DOCTYPE html>\n", out);
    fputs("<html lang=\"en\">\n<head>\n", out);
    fputs("  <meta charset=\"UTF-8\">\n", out);
    fputs("  <meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\">\n", out);
    element(out, "title", "", "Eval Review");
    fputs("  <link rel=\"preconnect\" href=\"https://fonts.googleapis.com\">\n", out);
    fputs("  <link rel=\"preconnect\" href=\"https://fonts.gstatic.com\" crossorigin>\n", out);
    fputs("  <link href=\"https://fonts.googleapis.com/css2?family=Poppins:wght@500;600&family=Lora:wght@400;500&display=swap\" rel=\"stylesheet\">\n", out);
    fputs("  <style>\n", out);
    fputs(
        ":root{--bg:#faf9f5;--surface:#fff;--border:#e8e6dc;--text:#141413;"
        "--muted:#b0aea5;--accent:#d97757;--green:#788c5d;--red:#c44}"
        "*{box-sizing:border-box;margin:0;padding:0}"
        "body{font-family:Lora,Georgia,serif;background:var(--bg);color:var(--text);height:100vh;display:flex;flex-direction:column}"
        ".header{background:#141413;color:#faf9f5;padding:1rem 2rem;display:flex;justify-content:space-between;align-items:center}"
        "h1,.section-header,.view-tab,.nav-btn,.done-btn{font-family:Poppins,sans-serif}"
        "h1{font-size:1.25rem}.instructions{font-size:.8rem;opacity:.7;margin-top:.25rem}.progress{text-align:right;opacity:.8}"
        ".view-tabs{display:flex;padding:0 2rem;border-bottom:1px solid var(--border)}"
        ".view-tab{padding:.625rem 1.25rem;border:0;background:none;color:var(--muted);cursor:pointer}"
        ".view-tab.active{color:var(--accent);border-bottom:2px solid var(--accent)}"
        ".view-panel{display:none;flex:1;overflow:hidden;flex-direction:column}.view-panel.active{display:flex}"
        ".main{flex:1;overflow-y:auto;padding:1.5rem 2rem;display:flex;flex-direction:column;gap:1.25rem}"
        ".section{background:var(--surface);border:1px solid var(--border);border-radius:6px;flex-shrink:0}"
        ".section-header{padding:.75rem 1rem;font-size:.75rem;text-transform:uppercase;letter-spacing:.05em;color:var(--muted);border-bottom:1px solid var(--border);background:var(--bg)}"
        ".section-body{padding:1rem}.config-badge{margin-left:.75rem;padding:.2rem .625rem;border-radius:9999px;font:600 .6875rem Poppins,sans-serif;background:#e7f1fb;color:#1976d2}"
        ".config-baseline{background:#fff4d7;color:#f57f17}.prompt-text{white-space:pre-wrap;line-height:1.6}"
        ".output-file{border:1px solid var(--border);border-radius:6px;overflow:hidden}.output-file+.output-file{margin-top:1rem}"
        ".output-file-header{padding:.5rem .75rem;background:var(--bg);display:flex;justify-content:space-between;font:600 .8rem monospace;color:var(--muted)}"
        ".dl-btn{font:500 .7rem sans-serif;color:var(--accent);cursor:pointer}.output-file-content{padding:.75rem;overflow:auto}"
        "pre{white-space:pre-wrap;word-break:break-word;font: .8125rem/1.5 monospace}"
        ".empty-state,.benchmark-empty{color:var(--muted);font-style:italic;padding:2rem;text-align:center}"
        ".feedback-textarea{width:100%;min-height:100px;padding:.75rem;border:1px solid var(--border);border-radius:4px;font:inherit;resize:vertical}"
        ".feedback-status{font-size:.75rem;color:var(--muted);margin-top:.5rem;min-height:1em}"
        ".prev-feedback{margin-top:.75rem;padding:.625rem;background:var(--bg);color:var(--muted);font-size:.8125rem}"
        ".prev-feedback-label{font-weight:bold;text-transform:uppercase;font-size:.7rem}"
        ".grades-toggle{cursor:pointer}.grades-content{display:none;padding:1rem}.grades-content.open{display:block}"
        ".grade-badge{padding:.125rem .5rem;border-radius:9999px;background:#eef2e8;color:var(--green);font-weight:bold}"
        ".assertion-item{padding:.625rem 0;border-bottom:1px solid var(--border);font-size:.8125rem}"
        ".assertion-status.pass,.benchmark-delta-positive{color:var(--green)}.assertion-status.fail,.benchmark-delta-negative{color:var(--red)}"
        ".nav{display:flex;justify-content:space-between;padding:1rem 2rem;background:#fff;border-top:1px solid var(--border)}"
        ".nav-btn,.done-btn{padding:.5rem 1.25rem;border:1px solid var(--border);border-radius:6px;background:#fff;cursor:pointer}"
        ".done-btn.ready{background:var(--accent);color:white}.nav-btn:disabled{opacity:.4;cursor:not-allowed}"
        ".benchmark-view{padding:1.5rem 2rem;overflow:auto}.benchmark-table{border-collapse:collapse;background:#fff;width:100%;margin:1rem 0;font-size:.8125rem}"
        ".benchmark-table th,.benchmark-table td{padding:.625rem .75rem;text-align:left;border:1px solid var(--border)}"
        ".benchmark-table th{background:#141413;color:#faf9f5;text-transform:uppercase;font:500 .75rem Poppins,sans-serif}"
        ".done-overlay{display:none;position:fixed;inset:0;background:#0008;z-index:10;justify-content:center;align-items:center}"
        ".done-overlay.visible{display:flex}.done-card{background:#fff;border-radius:12px;padding:2rem 3rem;text-align:center;max-width:500px}"
        ".done-card p{color:var(--muted);margin:1rem 0}.toast{display:none;position:fixed;bottom:5rem;left:50%;background:#141413;color:white;padding:.7rem 1.2rem}"
        ".toast.visible{display:block}",
        out);
    fputs("  </style>\n</head>\n<body>\n", out);

    fputs("  <div id=\"app\" style=\"height:100vh;display:flex;flex-direction:column\">\n", out);
    fputs("    <div class=\"header\"><div>\n", out);
    element(out, "h1", "", "Eval Review: <span id=\"skill-name\"></span>");
    element(out, "div", " class=\"instructions\"",
            "Review each output and leave feedback below. Navigate with arrow keys or buttons. When done, copy feedback and paste into Claude Code.");
    fputs("    </div><div class=\"progress\" id=\"progress\"></div></div>\n", out);

    fputs("    <div class=\"view-tabs\" id=\"view-tabs\" style=\"display:none\">\n", out);
    fputs("      <button class=\"view-tab active\" onclick=\"switchView('outputs')\">Outputs</button>\n", out);
    fputs("      <button class=\"view-tab\" onclick=\"switchView('benchmark')\">Benchmark</button>\n", out);
    fputs("    </div>\n", out);

    fputs("    <div class=\"view-panel active\" id=\"panel-outputs\"><div class=\"main\">\n", out);
    fputs("      <div class=\"section\"><div class=\"section-header\">Prompt <span class=\"config-badge\" id=\"config-badge\" style=\"display:none\"></span></div><div class=\"section-body\"><div class=\"prompt-text\" id=\"prompt-text\"></div></div></div>\n", out);
    fputs("      <div class=\"section\"><div class=\"section-header\">Output</div><div class=\"section-body\" id=\"outputs-body\"><div class=\"empty-state\">No output files found</div></div></div>\n", out);
    fputs("      <div class=\"section\" id=\"grades-section\" style=\"display:none\"><div class=\"section-header\"><div class=\"grades-toggle\" onclick=\"toggleGrades()\"><span id=\"grades-arrow\">&#9654;</span> Formal Grades</div></div><div class=\"grades-content\" id=\"grades-content\"></div></div>\n", out);
    fputs("      <div class=\"section\"><div class=\"section-header\">Your Feedback</div><div class=\"section-body\">\n", out);
    fputs("        <textarea class=\"feedback-textarea\" id=\"feedback\" placeholder=\"What do you think of this output? Any issues, suggestions, or things that look great?\"></textarea>\n", out);
    fputs("        <div class=\"feedback-status\" id=\"feedback-status\"></div><div class=\"prev-feedback\" id=\"prev-feedback\" style=\"display:none\"><div class=\"prev-feedback-label\">Previous feedback</div><div id=\"prev-feedback-text\"></div></div>\n", out);
    fputs("      </div></div>\n    </div>\n", out);
    fputs("    <div class=\"nav\"><button class=\"nav-btn\" id=\"prev-btn\" onclick=\"navigate(-1)\">&#8592; Previous</button><button class=\"done-btn\" id=\"done-btn\" onclick=\"showDoneDialog()\">Submit All Reviews</button><button class=\"nav-btn\" id=\"next-btn\" onclick=\"navigate(1)\">Next &#8594;</button></div>\n", out);
    fputs("    </div>\n", out);
    fputs("    <div class=\"view-panel\" id=\"panel-benchmark\"><div class=\"benchmark-view\" id=\"benchmark-content\"><div class=\"benchmark-empty\">No benchmark data available. Run a benchmark to see quantitative results here.</div></div></div>\n", out);
    fputs("  </div>\n", out);

    fputs("  <div class=\"done-overlay\" id=\"done-overlay\"><div class=\"done-card\"><h2>Review Complete</h2><p>Your feedback has been saved. Go back to your Claude Code session and tell Claude you're done reviewing.</p><button onclick=\"closeDoneDialog()\">OK</button></div></div>\n", out);
    fputs("  <div class=\"toast\" id=\"toast\"></div>\n", out);
    fputs("  <script>\n", out);
    fputs(
        "const DATA={skill_name:'python-hardener',runs:["
        "{id:'eval-0-job-runner-with_skill',prompt:'This job_runner.py script is used in production cron jobs. Can you do a full review and fix — security, error handling, logging, and docstrings? It currently opens the log file on every single call and uses os.chdir() somewhere. Please fix the file and give me a documentation markdown.',outputs:[{name:'job_runner.md',type:'text',content:'# job_runner.py\\n\\nProduction cron-job runner review. The hardened implementation configures a RotatingFileHandler once, runs subprocess commands without a shell, leaves the process working directory unchanged, handles timeouts and OS errors, and writes state atomically with a temporary file and replace.\\n\\n## Security and reliability\\n- Uses list arguments and shell=False.\\n- Uses git -C rather than os.chdir().\\n- Uses specific exception handling and logs failures.\\n- Adds type hints and docstrings.\\n- Persists state with tempfile and os.replace.'}],grading:{pass_rate:1,passed:6,failed:0,total:6,assertions:['No bare except blocks','os.chdir() removed','No shell=True in subprocess calls','RotatingFileHandler used','Atomic state write','Documentation produced']}},"
        "{id:'eval-0-job-runner-without_skill',prompt:'This job_runner.py script is used in production cron jobs. Can you do a full review and fix — security, error handling, logging, and docstrings? It currently opens the log file on every single call and uses os.chdir() somewhere. Please fix the file and give me a documentation markdown.',outputs:[{name:'job_runner.md',type:'text',content:'# job_runner.py — Review & Fix Documentation\\n\\nReview findings: replace shell execution with safe argument lists, avoid changing the process working directory, add timeouts and error handling, use standard logging, and close state files properly.\\n\\nThe revised design uses a logger configured at startup and records subprocess failures. State is saved after each run.'}],grading:{pass_rate:.667,passed:4,failed:2,total:6,assertions:['No bare except blocks','os.chdir() removed','No shell=True in subprocess calls','RotatingFileHandler used','Atomic state write','Documentation produced']}},"
        "{id:'eval-1-report-db-with_skill',prompt:'Please review report_db.py — add proper error handling (no bare excepts), fix any SQL injection issues, close the database connection properly, and add docstrings. Same filename please, and produce a markdown doc.',outputs:[{name:'report_db.md',type:'text',content:'# report_db — Review\\n\\nSQLite report exports use an allowlist for table identifiers, parameterized values for search queries, and a connection context manager that always closes the connection. CSV and JSON exports are written safely, and operations include documentation and error handling.'}],grading:{pass_rate:1,passed:5,failed:0,total:5,assertions:['SQL injection mitigated with allowlist and parameters','No bare except blocks','Database connection properly closed','Docstrings added','Documentation produced']}},"
        "{id:'eval-1-report-db-without_skill',prompt:'Please review report_db.py — add proper error handling (no bare excepts), fix any SQL injection issues, close the database connection properly, and add docstrings. Same filename please, and produce a markdown doc.',outputs:[{name:'report_db.md',type:'text',content:'# report_db.py — Code Review & Changes\\n\\nThe review addresses SQL injection, bare exception handlers, database connection lifecycle, and missing docstrings. Table names are checked against an allowlist, search values are parameterized, and the database object supports deterministic cleanup.'}],grading:{pass_rate:1,passed:5,failed:0,total:5,assertions:['SQL injection mitigated with allowlist and parameters','No bare except blocks','Database connection properly closed','Docstrings added','Documentation produced']}}],benchmark:{with_skill:1,without_skill:.8333}};\n",
        out);

    fputs(
        "let feedbackMap={},currentIndex=0,visitedRuns=new Set(),saveTimer=null;\n"
        "function escapeHtml(s){return String(s).replace(/[&<>\\\"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','\\\"':'&quot;',\"'\":'&#39;'}[c]));}\n"
        "function showRun(i){currentIndex=i;const r=DATA.runs[i];document.getElementById('progress').textContent=`${i+1} of ${DATA.runs.length}`;document.getElementById('prompt-text').textContent=r.prompt;const m=r.id.match(/(with_skill|without_skill|new_skill|old_skill)/),b=document.getElementById('config-badge');if(m){b.textContent=m[1].replace(/_/g,' ');b.className='config-badge '+(/without|old/.test(m[1])?'config-baseline':'');b.style.display='inline-block';}else b.style.display='none';\n"
        "const box=document.getElementById('outputs-body');box.replaceChildren();if(!r.outputs||!r.outputs.length){box.innerHTML='<div class=\"empty-state\">No output files</div>'; }else r.outputs.forEach(f=>{const d=document.createElement('div');d.className='output-file';const h=document.createElement('div');h.className='output-file-header';const n=document.createElement('span');n.textContent=f.name;const a=document.createElement('a');a.className='dl-btn';a.textContent='Download';a.download=f.name;a.href='data:text/plain;charset=utf-8,'+encodeURIComponent(f.content||'');h.append(n,a);const c=document.createElement('div');c.className='output-file-content';const pre=document.createElement('pre');pre.textContent=f.content||'';c.append(pre);d.append(h,c);box.append(d);});\n"
        "const gs=document.getElementById('grades-section'),gc=document.getElementById('grades-content');if(r.grading){gs.style.display='block';gc.classList.remove('open');const g=r.grading;gc.innerHTML='<div><span class=\"grade-badge\">'+Math.round(g.pass_rate*100)+'%</span> '+g.passed+' passed, '+g.failed+' failed of '+g.total+'<ul>'+g.assertions.map(x=>'<li class=\"assertion-item\"><span class=\"assertion-status pass\">✓</span>'+escapeHtml(x)+'</li>').join('')+'</ul></div>';}else gs.style.display='none';\n"
        "const fb=(DATA.previous_feedback||{})[r.id];document.getElementById('prev-feedback').style.display=fb?'block':'none';document.getElementById('prev-feedback-text').textContent=fb||'';document.getElementById('feedback').value=feedbackMap[r.id]||'';document.getElementById('feedback-status').textContent='';document.getElementById('prev-btn').disabled=i===0;document.getElementById('next-btn').disabled=i===DATA.runs.length-1;visitedRuns.add(i);if(visitedRuns.size>=DATA.runs.length)document.getElementById('done-btn').classList.add('ready');document.querySelector('.main').scrollTop=0;}\n"
        "function navigate(d){const n=currentIndex+d;if(n>=0&&n<DATA.runs.length){saveCurrentFeedback();showRun(n);}}\n"
        "function saveCurrentFeedback(){const r=DATA.runs[currentIndex],v=document.getElementById('feedback').value;if(v.trim())feedbackMap[r.id]=v;else delete feedbackMap[r.id];const reviews=Object.entries(feedbackMap).filter(x=>x[1].trim()).map(([run_id,feedback])=>({run_id,feedback,timestamp:new Date().toISOString()}));fetch('/api/feedback',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({reviews,status:'in_progress'})}).then(()=>document.getElementById('feedback-status').textContent='Saved').catch(()=>document.getElementById('feedback-status').textContent='Will download on submit');}\n"
        "function toggleGrades(){document.getElementById('grades-content').classList.toggle('open');}\n"
        "function switchView(v){document.querySelectorAll('.view-tab').forEach(x=>x.classList.remove('active'));document.querySelectorAll('.view-panel').forEach(x=>x.classList.remove('active'));document.querySelector(`[onclick=\"switchView('${v}')\"]`).classList.add('active');document.getElementById('panel-'+v).classList.add('active');}\n"
        "function renderBenchmark(){document.getElementById('view-tabs').style.display='flex';const c=document.getElementById('benchmark-content');c.innerHTML='<h2>Benchmark Results</h2><p>python-hardener — iteration 1</p><table class=\"benchmark-table\"><thead><tr><th>Metric</th><th>With Skill</th><th>Baseline</th><th>Delta</th></tr></thead><tbody><tr><td>Pass Rate</td><td>100%</td><td>83%</td><td>+17%</td></tr></tbody></table><h3>Evaluation summary</h3><table class=\"benchmark-table\"><thead><tr><th>Evaluation</th><th>With Skill</th><th>Baseline</th></tr></thead><tbody><tr><td>Job runner hardening</td><td>6/6</td><td>4/6</td></tr><tr><td>Report database security</td><td>5/5</td><td>5/5</td></tr></tbody></table>';}\n"
        "function showDoneDialog(){const r=DATA.runs[currentIndex],v=document.getElementById('feedback').value;if(v.trim())feedbackMap[r.id]=v;else delete feedbackMap[r.id];const ts=new Date().toISOString(),reviews=DATA.runs.map(x=>({run_id:x.id,feedback:feedbackMap[x.id]||'',timestamp:ts})),payload=JSON.stringify({reviews,status:'complete'},null,2);fetch('/api/feedback',{method:'POST',headers:{'Content-Type':'application/json'},body:payload}).catch(()=>{const a=document.createElement('a');a.href=URL.createObjectURL(new Blob([payload],{type:'application/json'}));a.download='feedback.json';a.click();}).finally(()=>document.getElementById('done-overlay').classList.add('visible'));}\n"
        "function closeDoneDialog(){saveCurrentFeedback();document.getElementById('done-overlay').classList.remove('visible');}\n"
        "document.getElementById('feedback').addEventListener('input',()=>{clearTimeout(saveTimer);document.getElementById('feedback-status').textContent='';saveTimer=setTimeout(saveCurrentFeedback,800);});\n"
        "document.addEventListener('keydown',e=>{if(e.target.tagName==='TEXTAREA')return;if(['ArrowLeft','ArrowUp'].includes(e.key)){e.preventDefault();navigate(-1);}else if(['ArrowRight','ArrowDown'].includes(e.key)){e.preventDefault();navigate(1);}});\n"
        "document.getElementById('skill-name').textContent=DATA.skill_name;showRun(0);renderBenchmark();\n"
        "  </script>\n</body>\n</html>\n",
        out);
}

int main(int argc, char **argv)
{
    if (argc != 2) {
        fprintf(stderr, "Usage: %s output-file.html\n", argv[0]);
        return EXIT_FAILURE;
    }

    FILE *out = fopen(argv[1], "wb");
    if (!out) {
        perror(argv[1]);
        return EXIT_FAILURE;
    }

    write_document(out);
    if (fclose(out) != 0) {
        perror(argv[1]);
        return EXIT_FAILURE;
    }
    return EXIT_SUCCESS;
}
