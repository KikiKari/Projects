#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "61db5f1ce97a35eecc1c76ff29d445af32ce776ef67f1e7862cc20b26a2efb06", "source_sha256": "32c553ff84db01353f38346d4062c20eca53266e73641dd91fab7299527d9d37", "target_language": "python"}
# eval-review.html — portiert nach python
# Quelle: html, Projects@python-hardener:python-hardener/eval-review.html
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

"""Generate an interactive Eval Review HTML document."""

from __future__ import annotations

import argparse
import html
import json
from pathlib import Path
from typing import Any


DATA: dict[str, Any] = {
    "skill_name": "python-hardener",
    "runs": [
        {
            "id": "eval-0-job-runner-with_skill",
            "prompt": (
                "This job_runner.py script is used in production cron jobs. "
                "Can you do a full review and fix — security, error handling, "
                "logging, and docstrings? It currently opens the log file on "
                "every single call and uses os.chdir() somewhere. Please fix "
                "the file and give me a documentation markdown."
            ),
            "outputs": [],
            "grading": {
                "assertions": [
                    {"text": "No bare except: blocks (AST-verified)", "passed": True},
                    {"text": "os.chdir() removed (AST-verified)", "passed": True},
                    {"text": "No shell=True in subprocess calls (AST-verified)", "passed": True},
                    {"text": "RotatingFileHandler used for logging", "passed": True},
                    {"text": "Atomic state write (tempfile/os.replace)", "passed": True},
                    {"text": "Documentation .md file produced", "passed": True},
                ]
            },
        },
        {
            "id": "eval-0-job-runner-without_skill",
            "prompt": (
                "This job_runner.py script is used in production cron jobs. "
                "Can you do a full review and fix — security, error handling, "
                "logging, and docstrings? It currently opens the log file on "
                "every single call and uses os.chdir() somewhere. Please fix "
                "the file and give me a documentation markdown."
            ),
            "outputs": [],
            "grading": {
                "assertions": [
                    {"text": "No bare except: blocks (AST-verified)", "passed": True},
                    {"text": "os.chdir() removed (AST-verified)", "passed": True},
                    {"text": "No shell=True in subprocess calls (AST-verified)", "passed": True},
                    {"text": "RotatingFileHandler used for logging", "passed": False},
                    {"text": "Atomic state write (tempfile/os.replace)", "passed": False},
                    {"text": "Documentation .md file produced", "passed": True},
                ]
            },
        },
        {
            "id": "eval-1-report-db-with_skill",
            "prompt": (
                "Please review report_db.py — add proper error handling "
                "(no bare excepts), fix any SQL injection issues, close the "
                "database connection properly, and add docstrings. Same "
                "filename please, and produce a markdown doc."
            ),
            "outputs": [],
            "grading": {
                "assertions": [
                    {"text": "SQL injection via unvalidated f-string removed", "passed": True},
                    {"text": "No bare except: blocks (AST-verified)", "passed": True},
                    {"text": "DB connection properly closed (contextmanager/finally)", "passed": True},
                    {"text": "Docstrings with Args: present", "passed": True},
                    {"text": "Documentation .md file produced", "passed": True},
                ]
            },
        },
        {
            "id": "eval-1-report-db-without_skill",
            "prompt": (
                "Please review report_db.py — add proper error handling "
                "(no bare excepts), fix any SQL injection issues, close the "
                "database connection properly, and add docstrings. Same "
                "filename please, and produce a markdown doc."
            ),
            "outputs": [],
            "grading": {
                "assertions": [
                    {"text": "SQL injection via unvalidated f-string removed", "passed": True},
                    {"text": "No bare except: blocks (AST-verified)", "passed": True},
                    {"text": "DB connection properly closed (contextmanager/finally)", "passed": True},
                    {"text": "Docstrings with Args: present", "passed": True},
                    {"text": "Documentation .md file produced", "passed": True},
                ]
            },
        },
    ],
    "previous_feedback": {},
    "previous_outputs": {},
    "benchmark": None,
}


CSS = r"""
:root{--bg:#faf9f5;--surface:#fff;--border:#e8e6dc;--text:#141413;
--muted:#8e8b82;--accent:#d97757;--green:#788c5d;--red:#c44}
*{box-sizing:border-box;margin:0;padding:0}
body{font-family:Lora,Georgia,serif;background:var(--bg);color:var(--text);
height:100vh;display:flex;flex-direction:column}
.header{background:#141413;color:#faf9f5;padding:1rem 2rem;display:flex;
justify-content:space-between;align-items:center;flex-shrink:0}
h1,.section-header,.view-tab,.nav-btn,.done-btn{font-family:Poppins,sans-serif}
h1{font-size:1.25rem}.instructions{font-size:.8rem;opacity:.7;margin-top:.25rem}
.progress{text-align:right;font-size:.875rem;opacity:.8}
.view-tabs{display:flex;padding:0 2rem;border-bottom:1px solid var(--border)}
.view-tab{padding:.625rem 1.25rem;border:0;background:none;color:var(--muted);
cursor:pointer;border-bottom:2px solid transparent}
.view-tab.active{color:var(--accent);border-bottom-color:var(--accent)}
.view-panel{display:none;flex:1;flex-direction:column;overflow:hidden}
.view-panel.active{display:flex}
.main{flex:1;overflow-y:auto;padding:1.5rem 2rem;display:flex;flex-direction:column;gap:1.25rem}
.section{background:var(--surface);border:1px solid var(--border);border-radius:6px;flex-shrink:0}
.section-header{padding:.75rem 1rem;font-size:.75rem;font-weight:500;text-transform:uppercase;
letter-spacing:.05em;color:var(--muted);border-bottom:1px solid var(--border);background:var(--bg)}
.section-body{padding:1rem}.prompt-text{white-space:pre-wrap;font-size:.9375rem;line-height:1.6}
.empty-state{color:var(--muted);font-style:italic;padding:2rem;text-align:center}
.output-file{border:1px solid var(--border);border-radius:6px;overflow:hidden}
.output-file+.output-file{margin-top:1rem}
.output-file-header{padding:.5rem .75rem;font:600 .8rem monospace;color:var(--muted);
background:var(--bg);border-bottom:1px solid var(--border);display:flex;justify-content:space-between}
.dl-btn{font:500 .7rem sans-serif;color:var(--accent);text-decoration:none}
.output-file-content{padding:.75rem;overflow-x:auto}
pre{font: .8125rem/1.5 monospace;white-space:pre-wrap;word-break:break-word}
.output-file-content img{max-width:100%;height:auto}
.output-file-content iframe{width:100%;height:600px;border:0}
.feedback-textarea{width:100%;min-height:100px;padding:.75rem;border:1px solid var(--border);
border-radius:4px;font:inherit;font-size:.9375rem;resize:vertical}
.feedback-textarea:focus{outline:none;border-color:var(--accent)}
.feedback-status{font-size:.75rem;color:var(--muted);margin-top:.5rem;min-height:1.1em}
.prev-feedback{margin-top:.75rem;padding:.625rem .75rem;background:var(--bg);
border:1px solid var(--border);color:var(--muted);font-size:.8125rem}
.prev-feedback-label{font-size:.7rem;font-weight:600;text-transform:uppercase;margin-bottom:.25rem}
.grades-toggle{cursor:pointer}.grades-content{display:none;padding:1rem}
.grades-content.open{display:block}.assertion-list{list-style:none}
.assertion-item{padding:.625rem 0;border-bottom:1px solid var(--border);font-size:.8125rem}
.pass{color:var(--green)}.fail{color:var(--red)}.assertion-status{font-weight:600;margin-right:.5rem}
.assertion-evidence{color:var(--muted);font-size:.75rem;margin:.25rem 0 0 1.5rem}
.nav{display:flex;justify-content:space-between;align-items:center;padding:1rem 2rem;
border-top:1px solid var(--border);background:var(--surface)}
.nav-btn,.done-btn{padding:.5rem 1.25rem;border:1px solid var(--border);
border-radius:6px;background:var(--surface);cursor:pointer;font-size:.875rem}
.nav-btn:disabled{opacity:.4;cursor:not-allowed}.done-btn.ready{background:var(--accent);color:white}
.done-overlay{display:none;position:fixed;inset:0;background:#0008;z-index:10;
justify-content:center;align-items:center}.done-overlay.visible{display:flex}
.done-card{background:white;border-radius:12px;padding:2rem 3rem;text-align:center;max-width:500px}
.done-card p{color:var(--muted);margin:1rem 0}.toast{position:fixed;bottom:5rem;left:50%;
transform:translateX(-50%);background:#141413;color:white;padding:.625rem 1.25rem;
opacity:0;pointer-events:none}.toast.visible{opacity:1}
.benchmark-view{padding:1.5rem 2rem;overflow:auto}
.benchmark-empty{color:var(--muted);text-align:center;padding:3rem}
"""


SCRIPT = r"""
const DATA = __DATA__;
let feedbackMap = {};
let currentIndex = 0;
const visitedRuns = new Set();

function byId(id){return document.getElementById(id)}
function escapeHtml(value){
  const node=document.createElement("span");
  node.textContent=String(value ?? "");
  return node.innerHTML;
}
function dataUri(file){
  if(file.data_uri)return file.data_uri;
  if(file.data_b64)return "data:application/octet-stream;base64,"+file.data_b64;
  if(file.type==="text")return "data:text/plain;charset=utf-8,"+encodeURIComponent(file.content||"");
  return "#";
}
function renderOutputs(run, container){
  container.replaceChildren();
  const outputs=run.outputs||[];
  if(!outputs.length){
    const empty=document.createElement("div");
    empty.className="empty-state";
    empty.textContent="No output files found";
    container.appendChild(empty);
    return;
  }
  for(const file of outputs){
    const box=document.createElement("div"); box.className="output-file";
    const header=document.createElement("div"); header.className="output-file-header";
    const name=document.createElement("span"); name.textContent=file.name;
    const download=document.createElement("a"); download.className="dl-btn";
    download.textContent="Download"; download.download=file.name; download.href=dataUri(file);
    header.append(name,download);
    const content=document.createElement("div"); content.className="output-file-content";
    if(file.type==="text"||file.type==="error"){
      const pre=document.createElement("pre"); pre.textContent=file.content||"";
      if(file.type==="error")pre.style.color="var(--red)";
      content.appendChild(pre);
    }else if(file.type==="image"){
      const img=document.createElement("img"); img.src=file.data_uri||""; img.alt=file.name;
      content.appendChild(img);
    }else if(file.type==="pdf"){
      const frame=document.createElement("iframe"); frame.src=file.data_uri||"";
      content.appendChild(frame);
    }else{
      const link=document.createElement("a"); link.href=dataUri(file);
      link.download=file.name; link.textContent="Download "+file.name;
      content.appendChild(link);
    }
    box.append(header,content); container.appendChild(box);
  }
}
function renderGrades(run){
  const section=byId("grades-section"), content=byId("grades-content");
  content.replaceChildren();
  if(!run.grading){section.style.display="none";return}
  section.style.display="block";
  const assertions=run.grading.assertions||[];
  const list=document.createElement("ul"); list.className="assertion-list";
  for(const assertion of assertions){
    const item=document.createElement("li"); item.className="assertion-item";
    const status=document.createElement("span");
    status.className="assertion-status "+(assertion.passed?"pass":"fail");
    status.textContent=assertion.passed?"✓":"✗";
    const text=document.createElement("span"); text.textContent=assertion.text||"";
    item.append(status,text);
    if(assertion.evidence){
      const evidence=document.createElement("div"); evidence.className="assertion-evidence";
      evidence.textContent=assertion.evidence; item.appendChild(evidence);
    }
    list.appendChild(item);
  }
  content.appendChild(list);
}
function showRun(index){
  const runs=DATA.runs||[];
  if(!runs.length)return;
  currentIndex=index;
  const run=runs[index];
  byId("progress").textContent=`${index+1} of ${runs.length}`;
  byId("prompt-text").textContent=run.prompt||"";
  renderOutputs(run,byId("outputs-body"));
  renderGrades(run);
  const previous=(DATA.previous_feedback||{})[run.id];
  byId("prev-feedback").style.display=previous?"block":"none";
  byId("prev-feedback-text").textContent=previous||"";
  byId("feedback").value=feedbackMap[run.id]||"";
  byId("feedback-status").textContent="";
  byId("prev-btn").disabled=index===0;
  byId("next-btn").disabled=index===runs.length-1;
  visitedRuns.add(index);
  if(visitedRuns.size>=runs.length)byId("done-btn").classList.add("ready");
  byId("main-content").scrollTop=0;
}
function saveCurrentFeedback(){
  const run=(DATA.runs||[])[currentIndex];
  if(!run)return;
  const text=byId("feedback").value;
  if(text.trim())feedbackMap[run.id]=text;else delete feedbackMap[run.id];
  const reviews=Object.entries(feedbackMap)
    .filter(([,feedback])=>feedback.trim())
    .map(([run_id,feedback])=>({run_id,feedback,timestamp:new Date().toISOString()}));
  fetch("/api/feedback",{
    method:"POST",headers:{"Content-Type":"application/json"},
    body:JSON.stringify({reviews,status:"in_progress"})
  }).then(()=>byId("feedback-status").textContent="Saved")
    .catch(()=>byId("feedback-status").textContent="Will download on submit");
}
function navigate(delta){
  const next=currentIndex+delta;
  if(next>=0&&next<(DATA.runs||[]).length){saveCurrentFeedback();showRun(next)}
}
function toggleGrades(){byId("grades-content").classList.toggle("open")}
function switchView(view){
  document.querySelectorAll(".view-tab").forEach(node=>node.classList.remove("active"));
  document.querySelectorAll(".view-panel").forEach(node=>node.classList.remove("active"));
  document.querySelector(`[data-view="${view}"]`).classList.add("active");
  byId("panel-"+view).classList.add("active");
}
function showDoneDialog(){
  const run=(DATA.runs||[])[currentIndex];
  if(run){
    const text=byId("feedback").value;
    if(text.trim())feedbackMap[run.id]=text;else delete feedbackMap[run.id];
  }
  const timestamp=new Date().toISOString();
  const reviews=(DATA.runs||[]).map(item=>({
    run_id:item.id,feedback:feedbackMap[item.id]||"",timestamp
  }));
  const payload=JSON.stringify({reviews,status:"complete"},null,2);
  fetch("/api/feedback",{
    method:"POST",headers:{"Content-Type":"application/json"},body:payload
  }).then(()=>byId("done-overlay").classList.add("visible"))
    .catch(()=>{
      const link=document.createElement("a");
      link.href=URL.createObjectURL(new Blob([payload],{type:"application/json"}));
      link.download="feedback.json";link.click();URL.revokeObjectURL(link.href);
      byId("done-overlay").classList.add("visible");
    });
}
function closeDoneDialog(){
  saveCurrentFeedback();byId("done-overlay").classList.remove("visible");
}
async function init(){
  const hasPrevious=Object.keys(DATA.previous_feedback||{}).length||
    Object.keys(DATA.previous_outputs||{}).length;
  if(!hasPrevious){
    try{
      const response=await fetch("/api/feedback");
      const data=await response.json();
      for(const review of data.reviews||[])feedbackMap[review.run_id]=review.feedback;
    }catch(_error){}
  }
  byId("skill-name").textContent=DATA.skill_name||"";
  if((DATA.runs||[]).length)showRun(0);
  let timer;
  byId("feedback").addEventListener("input",()=>{
    clearTimeout(timer);byId("feedback-status").textContent="";
    timer=setTimeout(saveCurrentFeedback,800);
  });
  document.addEventListener("keydown",event=>{
    if(event.target.tagName==="TEXTAREA")return;
    if(event.key==="ArrowLeft"||event.key==="ArrowUp"){event.preventDefault();navigate(-1)}
    if(event.key==="ArrowRight"||event.key==="ArrowDown"){event.preventDefault();navigate(1)}
  });
}
"""


def element(
    tag: str,
    *,
    attrs: dict[str, Any] | None = None,
    children: list[str] | None = None,
    text: str | None = None,
) -> str:
    """Build an escaped HTML element from its tag, attributes, and children."""
    attrs = attrs or {}
    rendered_attrs = "".join(
        f' {html.escape(str(key), quote=True)}="{html.escape(str(value), quote=True)}"'
        for key, value in attrs.items()
        if value is not None
    )
    content = html.escape(text) if text is not None else "".join(children or [])
    return f"<{tag}{rendered_attrs}>{content}</{tag}>"


def build_document(data: dict[str, Any]) -> str:
    """Construct the document tree and serialize it as HTML."""
    safe_json = json.dumps(data, ensure_ascii=False).replace("</", r"<\/")
    script = SCRIPT.replace("__DATA__", safe_json)

    head = "\n".join(
        [
            '<meta charset="UTF-8">',
            '<meta name="viewport" content="width=device-width, initial-scale=1.0">',
            element("title", text="Eval Review"),
            '<link rel="preconnect" href="https://fonts.googleapis.com">',
            '<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>',
            '<link href="https://fonts.googleapis.com/css2?family=Poppins:wght@500;600&family=Lora:wght@400;500&display=swap" rel="stylesheet">',
            '<script src="https://cdn.sheetjs.com/xlsx-0.20.3/package/dist/xlsx.full.min.js" crossorigin="anonymous"></script>',
            f"<style>{CSS}</style>",
        ]
    )

    header = element(
        "div",
        attrs={"class": "header"},
        children=[
            element(
                "div",
                children=[
                    element(
                        "h1",
                        children=[
                            "Eval Review: ",
                            element("span", attrs={"id": "skill-name"}),
                        ],
                    ),
                    element(
                        "div",
                        attrs={"class": "instructions"},
                        text=(
                            "Review each output and leave feedback below. Navigate "
                            "with arrow keys or buttons. When done, copy feedback "
                            "and paste into Claude Code."
                        ),
                    ),
                ],
            ),
            element("div", attrs={"class": "progress", "id": "progress"}),
        ],
    )

    tabs = element(
        "div",
        attrs={"class": "view-tabs", "id": "view-tabs"},
        children=[
            element("button", attrs={"class": "view-tab active", "data-view": "outputs",
                                     "onclick": "switchView('outputs')"}, text="Outputs"),
            element("button", attrs={"class": "view-tab", "data-view": "benchmark",
                                     "onclick": "switchView('benchmark')"}, text="Benchmark"),
        ],
    )

    prompt_section = element(
        "div",
        attrs={"class": "section"},
        children=[
            element("div", attrs={"class": "section-header"}, text="Prompt"),
            element(
                "div",
                attrs={"class": "section-body"},
                children=[element("div", attrs={"class": "prompt-text", "id": "prompt-text"})],
            ),
        ],
    )
    outputs_section = element(
        "div",
        attrs={"class": "section"},
        children=[
            element("div", attrs={"class": "section-header"}, text="Output"),
            element(
                "div",
                attrs={"class": "section-body", "id": "outputs-body"},
                children=[element("div", attrs={"class": "empty-state"}, text="No output files found")],
            ),
        ],
    )
    grades_section = element(
        "div",
        attrs={"class": "section", "id": "grades-section", "style": "display:none"},
        children=[
            element(
                "div",
                attrs={"class": "section-header"},
                children=[
                    element(
                        "div",
                        attrs={"class": "grades-toggle", "onclick": "toggleGrades()"},
                        text="Formal Grades",
                    )
                ],
            ),
            element("div", attrs={"class": "grades-content", "id": "grades-content"}),
        ],
    )
    feedback_section = element(
        "div",
        attrs={"class": "section"},
        children=[
            element("div", attrs={"class": "section-header"}, text="Your Feedback"),
            element(
                "div",
                attrs={"class": "section-body"},
                children=[
                    '<textarea class="feedback-textarea" id="feedback" '
                    'placeholder="What do you think of this output? Any issues, '
                    'suggestions, or things that look great?"></textarea>',
                    element("div", attrs={"class": "feedback-status", "id": "feedback-status"}),
                    element(
                        "div",
                        attrs={"class": "prev-feedback", "id": "prev-feedback", "style": "display:none"},
                        children=[
                            element("div", attrs={"class": "prev-feedback-label"}, text="Previous feedback"),
                            element("div", attrs={"id": "prev-feedback-text"}),
                        ],
                    ),
                ],
            ),
        ],
    )

    main_content = element(
        "div",
        attrs={"class": "main", "id": "main-content"},
        children=[prompt_section, outputs_section, grades_section, feedback_section],
    )
    nav = element(
        "div",
        attrs={"class": "nav"},
        children=[
            '<button class="nav-btn" id="prev-btn" onclick="navigate(-1)">&#8592; Previous</button>',
            '<button class="done-btn" id="done-btn" onclick="showDoneDialog()">Submit All Reviews</button>',
            '<button class="nav-btn" id="next-btn" onclick="navigate(1)">Next &#8594;</button>',
        ],
    )
    outputs_panel = element(
        "div",
        attrs={"class": "view-panel active", "id": "panel-outputs"},
        children=[main_content, nav],
    )
    benchmark_panel = element(
        "div",
        attrs={"class": "view-panel", "id": "panel-benchmark"},
        children=[
            element(
                "div",
                attrs={"class": "benchmark-view", "id": "benchmark-content"},
                children=[
                    element(
                        "div",
                        attrs={"class": "benchmark-empty"},
                        text="No benchmark data available. Run a benchmark to see quantitative results here.",
                    )
                ],
            )
        ],
    )
    app = element(
        "div",
        attrs={"id": "app", "style": "height:100vh;display:flex;flex-direction:column"},
        children=[header, tabs, outputs_panel, benchmark_panel],
    )
    overlay = element(
        "div",
        attrs={"class": "done-overlay", "id": "done-overlay"},
        children=[
            element(
                "div",
                attrs={"class": "done-card"},
                children=[
                    element("h2", text="Review Complete"),
                    element(
                        "p",
                        text=(
                            "Your feedback has been saved. Go back to your Claude "
                            "Code session and tell Claude you're done reviewing."
                        ),
                    ),
                    '<button onclick="closeDoneDialog()">OK</button>',
                ],
            )
        ],
    )

    return (
        '<!DOCTYPE html>\n'
        '<html lang="en">\n'
        f"<head>\n{head}\n</head>\n"
        f"<body>\n{app}\n{overlay}\n"
        '<div class="toast" id="toast"></div>\n'
        f"<script>{script}\ninit();</script>\n"
        "</body>\n</html>\n"
    )


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate an Eval Review HTML document.")
    parser.add_argument("output", type=Path, help="Path of the HTML file to create")
    parser.add_argument(
        "--data",
        type=Path,
        help="Optional JSON file containing review data in the embedded-data format",
    )
    args = parser.parse_args()

    data = DATA
    if args.data is not None:
        with args.data.open("r", encoding="utf-8") as source:
            loaded = json.load(source)
        if not isinstance(loaded, dict):
            parser.error("The JSON data file must contain an object.")
        data = loaded

    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(build_document(data), encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
