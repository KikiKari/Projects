# abstraction-provenance: {"artifact_sha256": "1744e628b7f0a8a6fc89deaf50122e73a7f101afe7c0ab2b51744ea0082ae672", "source_sha256": "e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613", "target_language": "tcl"}
# index.html — portiert nach tcl
# Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html
# auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

<a class="reference internal" href="install/readme.html#how-to-get-eggdrop">How to Get Eggdrop</a></li>
<li class="toctree-l2"><a class="reference internal" href="install/readme.html#system-pre-requisites">System Pre-Requisites</a></li>
<li class="toctree-l2"><a class="reference internal" href="install/readme.html#minimum-requirements">Minimum Requirements</a></li>
<li class="toctree-l2"><a class="reference internal" href="install/readme.html#quick-startup">Quick Startup</a></li>
<li class="toctree-l2"><a class="reference internal" href="install/readme.html#upgrading">Upgrading</a></li>
<li class="toctree-l2"><a class="reference internal" href="install/readme.html#command-line">Command Line</a></li>
<li class="toctree-l2"><a class="reference internal" href="install/readme.html#auto-starting-eggdrop">Auto-starting Eggdrop</a></li>
<li class="toctree-l2"><a class="reference internal" href="install/readme.html#documentation">Documentation</a></li>
<li class="toctree-l2"><a class="reference internal" href="install/readme.html#obtaining-help">Obtaining Help</a></li>
</ul>
</li>
<li class="toctree-l1"><a class="reference internal" href="install/install.html">Installing Eggdrop</a><ul>
<li class="toctree-l2"><a class="reference internal" href="install/install.html#quick-startup">Quick Startup</a></li>
<li class="toctree-l2"><a class="reference internal" href="install/install.html#cygwin-requirements-windows">Cygwin Requirements (Windows)</a></li>
<li class="toctree-l2"><a class="reference internal" href="install/install.html#modules">Modules</a></li>
</ul>
</li>
<li class="toctree-l1"><a class="reference internal" href="install/upgrading.html">Upgrading Eggdrop</a><ul>
<li class="toctree-l2"><a class="reference internal" href="install/upgrading.html#how-to-upgrade">How to Upgrade</a></li>
<li class="toctree-l2"><a class="reference internal" href="install/upgrading.html#must-read-changes-for-eggdrop-v1-10">Must-read changes for Eggdrop v1.10</a></li>
</ul>
</li>
</ul>
</div>
```

Note the pattern: `<li class="toctree-l1"><a ...>TEXT</a><ul>` on one line, then l2 items, then `</ul>`, then `</li>`. And entries without children: `<li class="toctree-l1"><a ...>TEXT</a></li>`.

Hmm wait, let me look at the original carefully for the "Using Eggdrop" compound block:

```
<li class="toctree-l1"><a class="reference internal" href="using/features.html">Eggdrop Features</a></li>
```

features.html has no children — yes `</a></li>` on same line.

```
<li class="toctree-l1"><a class="reference internal" href="using/core.html">Eggdrop Core Settings</a><ul>
```

core has children.

OK.

Now data structure design for the Tcl program.

Sidebar TOC data:

```tcl
set sidebarToc {
    {"Installing Eggdrop" {
        {install/readme.html "README"}
        {install/install.html "Installing Eggdrop"}
        {install/upgrading.html "Upgrading Eggdrop"}
    }}
    ...
}
```

Compound toctree data (nested):

```tcl
set compoundTrees {
    {"Installing Eggdrop" {
        {install/readme.html "README" {
            {install/readme.html#notice "Notice"}
            ...
        }}
        {install/install.html "Installing Eggdrop" {
            ...
        }}
        {install/upgrading.html "Upgrading Eggdrop" {
            ...
        }}
    }}
    ...
}
```

Structure: each tree = caption + list of entries; each entry = list of 2 or 3 elements: href, text, optional children list.

Generation procs:

```tcl
proc a {class href text} {
    return "<a class=\"$class\" href=\"$href\">$text</a>"
}
```

Careful: `class` could be "reference internal" (two words). So pass full class string.

```t
