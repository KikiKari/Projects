#!/usr/bin/env python3.12
# abstraction-provenance: {"artifact_sha256": "db0730839c6792c0195f691ae98096667f3158cc444af1678be5e326f12b9284", "source_sha256": "522e893aa1dff47ecf88bed2bac45610a2aba1dac61214545a4d1c336a763055", "target_language": "python"}
# sidepanel.css — portiert nach python
# Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/sidepanel.css
# Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py

"""Generate sidepanel.css from a structured representation."""

from __future__ import annotations

import argparse
import sys
from dataclasses import dataclass, field
from typing import Any


@dataclass
class Declaration:
    property: str
    value: str
    important: bool = False

    def __str__(self) -> str:
        imp = " !important" if self.important else ""
        return f"  {self.property}: {self.value}{imp};"


@dataclass
class Rule:
    selector: str
    declarations: list[Declaration] = field(default_factory=list)

    def add(self, prop: str, value: str, important: bool = False) -> Rule:
        self.declarations.append(Declaration(prop, value, important))
        return self

    def __str__(self) -> str:
        if not self.declarations:
            return ""
        body = "\n".join(str(d) for d in self.declarations)
        return f"{self.selector} {{\n{body}\n}}"


@dataclass
class AtRule:
    name: str
    params: str
    rules: list[Rule] = field(default_factory=list)

    def add_rule(self, selector: str) -> Rule:
        rule = Rule(selector)
        self.rules.append(rule)
        return rule

    def __str__(self) -> str:
        if not self.rules:
            return ""
        inner = "\n\n".join(str(r) for r in self.rules)
        return f"@{self.name} {self.params} {{\n{inner}\n}}"


@dataclass
class Comment:
    text: str

    def __str__(self) -> str:
        return f"/* {self.text} */"


@dataclass
class StyleSheet:
    rules: list[Rule | AtRule | Comment] = field(default_factory=list)

    def add_rule(self, selector: str) -> Rule:
        rule = Rule(selector)
        self.rules.append(rule)
        return rule

    def add_at_rule(self, name: str, params: str) -> AtRule:
        at_rule = AtRule(name, params)
        self.rules.append(at_rule)
        return at_rule

    def add_comment(self, text: str) -> Comment:
        comment = Comment(text)
        self.rules.append(comment)
        return comment

    def __str__(self) -> str:
        parts = []
        for item in self.rules:
            s = str(item)
            if s:
                parts.append(s)
        return "\n\n".join(parts)


def build_stylesheet() -> StyleSheet:
    css = StyleSheet()

    # :root
    root = css.add_rule(":root")
    root.add("color-scheme", "light dark")
    root.add("font-family", 'Inter, "Segoe UI", system-ui, sans-serif')
    root.add("--accent", "#fe2c55")
    root.add("--accent-dark", "#d91f46")
    root.add("--surface", "color-mix(in srgb, Canvas 94%, CanvasText 6%)")
    root.add("--border", "color-mix(in srgb, CanvasText 18%, transparent)")
    root.add("--muted", "color-mix(in srgb, CanvasText 65%, transparent)")
    root.add("--good", "#147d45")
    root.add("--warn", "#a65f00")
    root.add("--bad", "#b42318")

    # * { box-sizing: border-box; }
    css.add_rule("*").add("box-sizing", "border-box")

    # body
    body = css.add_rule("body")
    body.add("margin", "0")
    body.add("background", "Canvas")
    body.add("color", "CanvasText")
    body.add("min-width", "300px")

    # header
    header = css.add_rule("header")
    header.add("padding", "11px 18px")
    header.add(
        "background",
        "linear-gradient(135deg, color-mix(in srgb, var(--accent) 18%, Canvas), Canvas)",
    )
    header.add("border-bottom", "1px solid var(--border)")

    # h2
    css.add_rule("h2").add("margin", "0").add("font-size", "15px")

    # main
    main = css.add_rule("main")
    main.add("padding", "14px")
    main.add("display", "grid")
    main.add("grid-template-columns", "minmax(0, 1fr)")
    main.add("gap", "12px")

    # section
    section = css.add_rule("section")
    section.add("min-width", "0")
    section.add("padding", "14px")
    section.add("background", "var(--surface)")
    section.add("border", "1px solid var(--border)")
    section.add("border-radius", "13px")
    section.add(
        "box-shadow", "0 5px 20px color-mix(in srgb, CanvasText 6%, transparent)"
    )

    # .section-title, .button-row
    st_br = css.add_rule(".section-title, .button-row")
    st_br.add("display", "flex")
    st_br.add("align-items", "center")
    st_br.add("justify-content", "space-between")
    st_br.add("gap", "8px")

    # .section-title
    st = css.add_rule(".section-title")
    st.add("min-width", "0")
    st.add("flex-wrap", "wrap")

    # .title-actions
    ta = css.add_rule(".title-actions")
    ta.add("display", "flex")
    ta.add("min-width", "0")
    ta.add("max-width", "100%")
    ta.add("align-items", "center")
    ta.add("justify-content", "flex-end")
    ta.add("flex-wrap", "wrap")
    ta.add("gap", "6px")

    # .status-led
    sl = css.add_rule(".status-led")
    sl.add("width", "11px")
    sl.add("height", "11px")
    sl.add("flex", "0 0 11px")
    sl.add("border-radius", "50%")
    sl.add("background", "var(--bad)")
    sl.add(
        "box-shadow", "0 0 0 3px color-mix(in srgb, var(--bad) 15%, transparent)"
    )

    # .status-led.on
    sl_on = css.add_rule(".status-led.on")
    sl_on.add("background", "var(--good)")
    sl_on.add(
        "box-shadow", "0 0 0 3px color-mix(in srgb, var(--good) 17%, transparent)"
    )

    # .status-led.off
    css.add_rule(".status-led.off").add("background", "var(--bad)")

    # .button-row
    br = css.add_rule(".button-row")
    br.add("justify-content", "flex-start")
    br.add("flex-wrap", "wrap")
    br.add("margin-top", "10px")

    # button
    btn = css.add_rule("button")
    btn.add("border", "0")
    btn.add("border-radius", "9px")
    btn.add("padding", "9px 11px")
    btn.add("font", "inherit")
    btn.add("font-size", "12px")
    btn.add("font-weight", "700")
    btn.add("cursor", "pointer")

    # button:disabled
    btn_dis = css.add_rule("button:disabled")
    btn_dis.add("cursor", "not-allowed")
    btn_dis.add("opacity", ".55")

    # .compact
    css.add_rule(".compact").add("padding", "7px 9px")

    # .settings-button
    sb = css.add_rule(".settings-button")
    sb.add("min-width", "34px")
    sb.add("font-size", "17px")
    sb.add("line-height", "1")

    # .primary
    prim = css.add_rule(".primary")
    prim.add("color", "white")
    prim.add("background", "var(--accent)")

    # .primary:hover
    css.add_rule(".primary:hover").add("background", "var(--accent-dark)")

    # .secondary
    sec = css.add_rule(".secondary")
    sec.add("color", "CanvasText")
    sec.add("background", "color-mix(in srgb, CanvasText 9%, Canvas)")
    sec.add("border", "1px solid var(--border)")

    # .ghost
    css.add_rule(".ghost").add("color", "var(--muted)").add("background", "transparent")

    # .danger-outline
    css.add_rule(".danger-outline").add("color", "var(--bad)").add(
        "border-color", "color-mix(in srgb, var(--bad) 45%, transparent)"
    )

    # #enable-captions
    css.add_rule("#enable-captions").add("width", "100%").add("margin-top", "11px")

    # .muted
    css.add_rule(".muted").add("color", "var(--muted)")

    # .small
    css.add_rule(".small").add("font-size", "12px").add("line-height", "1.45")

    # #page-title
    pt = css.add_rule("#page-title")
    pt.add("margin", "0")
    pt.add("font-size", "12px")
    pt.add("white-space", "nowrap")
    pt.add("overflow", "hidden")
    pt.add("text-overflow", "ellipsis")

    # .status-grid
    sg = css.add_rule(".status-grid")
    sg.add("display", "grid")
    sg.add("grid-template-columns", "1fr 1fr")
    sg.add("gap", "7px")
    sg.add("margin-top", "11px")

    # .status
    sts = css.add_rule(".status")
    sts.add("padding", "9px")
    sts.add("border", "1px solid var(--border)")
    sts.add("border-radius", "9px")
    sts.add("background", "Canvas")

    # .status-label
    slbl = css.add_rule(".status-label")
    slbl.add("display", "block")
    slbl.add("color", "var(--muted)")
    slbl.add("font-size", "10px")
    slbl.add("text-transform", "uppercase")
    slbl.add("letter-spacing", ".06em")

    # .status-value
    sv = css.add_rule(".status-value")
    sv.add("display", "block")
    sv.add("margin-top", "3px")
    sv.add("font-size", "12px")
    sv.add("font-weight", "750")

    # .good .status-value
    css.add_rule(".good .status-value").add("color", "var(--good)")

    # .warn .status-value
    css.add_rule(".warn .status-value").add("color", "var(--warn)")

    # .bad .status-value
    css.add_rule(".bad .status-value").add("color", "var(--bad)")

    # .count
    cnt = css.add_rule(".count")
    cnt.add("min-width", "25px")
    cnt.add("padding", "3px 7px")
    cnt.add("border-radius", "999px")
    cnt.add("background", "color-mix(in srgb, var(--accent) 15%, Canvas)")
    cnt.add("color", "var(--accent)")
    cnt.add("text-align", "center")
    cnt.add("font-size", "11px")
    cnt.add("font-weight", "800")

    # .count-button
    cb = css.add_rule(".count-button")
    cb.add("border", "1px solid color-mix(in srgb, var(--accent) 30%, transparent)")
    cb.add("cursor", "pointer")

    # .count-button:hover, .count-button:focus-visible
    css.add_rule(".count-button:hover, .count-button:focus-visible").add(
        "background", "color-mix(in srgb, var(--accent) 25%, Canvas)"
    )

    # .live-indicator
    li = css.add_rule(".live-indicator")
    li.add("padding", "3px 7px")
    li.add("border-radius", "999px")
    li.add("background", "color-mix(in srgb, var(--muted) 15%, Canvas)")
    li.add("color", "var(--muted)")
    li.add("font-size", "10px")
    li.add("font-weight", "800")
    li.add("text-transform", "uppercase")

    # .live-indicator.active
    css.add_rule(".live-indicator.active").add(
        "background", "color-mix(in srgb, var(--good) 16%, Canvas)"
    ).add("color", "var(--good)")

    # .stats-grid .status-value
    css.add_rule(".stats-grid .status-value").add("font-size", "16px").add(
        "font-variant-numeric", "tabular-nums"
    )

    # .chat-list
    cl = css.add_rule(".chat-list")
    cl.add("display", "grid")
    cl.add("gap", "6px")
    cl.add("margin-top", "11px")

    # .chat-list.empty
    css.add_rule(".chat-list.empty").add("color", "var(--muted)").add(
        "font-size", "12px"
    )

    # .chat-line
    cln = css.add_rule(".chat-line")
    cln.add("margin", "0")
    cln.add("padding", "7px 8px")
    cln.add("border-left", "3px solid color-mix(in srgb, var(--accent) 45%, var(--border))")
    cln.add("border-radius", "6px")
    cln.add("background", "Canvas")
    cln.add("font-size", "12px")
    cln.add("line-height", "1.4")
    cln.add("overflow-wrap", "anywhere")

    # .chat-author
    css.add_rule(".chat-author").add("font-weight", "800")

    # .player-controls
    pc = css.add_rule(".player-controls")
    pc.add("display", "grid")
    pc.add("grid-template-columns", "repeat(2, minmax(0, 1fr))")
    pc.add("gap", "7px")
    pc.add("margin-top", "11px")

    # .player-controls button
    css.add_rule(".player-controls button").add("width", "100%")

    # .player-time
    css.add_rule(".player-time").add("font-size", "13px").add("font-weight", "800").add(
        "font-variant-numeric", "tabular-nums"
    )

    # .audio-controls
    ac = css.add_rule(".audio-controls")
    ac.add("display", "grid")
    ac.add("gap", "7px")
    ac.add("margin-top", "12px")
    ac.add("padding-top", "11px")
    ac.add("border-top", "1px solid var(--border)")

    # .control-label, .audio-meter-row
    cl_amr = css.add_rule(".control-label, .audio-meter-row")
    cl_amr.add("display", "flex")
    cl_amr.add("align-items", "center")
    cl_amr.add("justify-content", "space-between")
    cl_amr.add("gap", "8px")
    cl_amr.add("font-size", "11px")

    # .control-label output, .audio-meter-row strong
    css.add_rule(".control-label output, .audio-meter-row strong").add(
        "font-variant-numeric", "tabular-nums"
    )

    # input[type="range"]
    css.add_rule('input[type="range"]').add("width", "100%").add(
        "accent-color", "var(--accent)"
    )

    # .settings-grid
    sg2 = css.add_rule(".settings-grid")
    sg2.add("display", "grid")
    sg2.add("gap", "7px")
    sg2.add("margin-top", "10px")

    # .settings-grid label
    sgl = css.add_rule(".settings-grid label")
    sgl.add("display", "grid")
    sgl.add("gap", "4px")
    sgl.add("color", "var(--muted)")
    sgl.add("font-size", "10px")

    # .settings-grid label[hidden]
    css.add_rule(".settings-grid label[hidden]").add("display", "none")

    # input[type="url"], input[type="text"], input[type="password"], input[type="number"], select
    inp = css.add_rule(
        'input[type="url"], input[type="text"], input[type="password"], input[type="number"], select'
    )
    inp.add("width", "100%")
    inp.add("min-width", "0")
    inp.add("padding", "7px 8px")
    inp.add("border", "1px solid var(--border)")
    inp.add("border-radius", "7px")
    inp.add("background", "Canvas")
    inp.add("color", "CanvasText")
    inp.add("font", "inherit")
    inp.add("font-size", "11px")

    # .top-chatters
    tc = css.add_rule(".top-chatters")
    tc.add("display", "grid")
    tc.add("gap", "6px")
    tc.add("margin-top", "8px")

    # .top-chatters.empty
    css.add_rule(".top-chatters.empty").add("color", "var(--muted)").add(
        "font-size", "12px"
    )

    # .top-chatters-actions
    tca = css.add_rule(".top-chatters-actions")
    tca.add("display", "flex")
    tca.add("justify-content", "flex-end")
    tca.add("gap", "9px")
    tca.add("margin-top", "7px")

    # .top-chatters-actions[hidden]
    css.add_rule(".top-chatters-actions[hidden]").add("display", "none")

    # .top-chatter-link
    tcl = css.add_rule(".top-chatter-link")
    tcl.add("padding", "0")
    tcl.add("color", "var(--accent)")
    tcl.add("background", "transparent")
    tcl.add("border", "0")
    tcl.add("border-radius", "0")
    tcl.add("font-weight", "700")

    # .top-chatter-link:hover
    css.add_rule(".top-chatter-link:hover").add("text-decoration", "underline")

    # .chatter-row
    cr = css.add_rule(".chatter-row")
    cr.add("display", "grid")
    cr.add("grid-template-columns", "minmax(0, 1fr) auto auto")
    cr.add("align-items", "center")
    cr.add("gap", "7px")
    cr.add("padding", "7px 8px")
    cr.add("border", "1px solid var(--border)")
    cr.add("border-radius", "8px")
    cr.add("background", "Canvas")

    # .chatter-name
    cn = css.add_rule(".chatter-name")
    cn.add("min-width", "0")
    cn.add("overflow", "hidden")
    cn.add("text-overflow", "ellipsis")
    cn.add("white-space", "nowrap")
    cn.add("font-size", "11px")
    cn.add("font-weight", "800")

    # .chatter-metrics
    css.add_rule(".chatter-metrics").add("color", "var(--muted)").add(
        "font-size", "10px"
    ).add("white-space", "nowrap")

    # .mute-toggle
    mt = css.add_rule(".mute-toggle")
    mt.add("display", "flex")
    mt.add("align-items", "center")
    mt.add("gap", "4px")
    mt.add("color", "var(--muted)")
    mt.add("font-size", "10px")

    # #recognize-song
    css.add_rule("#recognize-song").add("width", "100%").add("margin-top", "10px")

    # .song-result
    sr = css.add_rule(".song-result")
    sr.add("margin-top", "9px")
    sr.add("padding", "9px")
    sr.add("border", "1px solid var(--border)")
    sr.add("border-radius", "9px")
    sr.add("background", "Canvas")
    sr.add("font-size", "11px")
    sr.add("line-height", "1.45")

    # .song-result strong, .song-result span, .song-result a
    css.add_rule(".song-result strong, .song-result span, .song-result a").add(
        "display", "block"
    )

    # .song-result a
    css.add_rule(".song-result a").add("margin-top", "4px").add(
        "color", "var(--accent)"
    ).add("overflow-wrap", "anywhere")

    # .modal-backdrop
    mb = css.add_rule(".modal-backdrop")
    mb.add("position", "fixed")
    mb.add("inset", "0")
    mb.add("z-index", "100")
    mb.add("padding", "14px")
    mb.add("background", "color-mix(in srgb, CanvasText 42%, transparent)")
    mb.add("overflow", "auto")

    # .modal
    md = css.add_rule(".modal")
    md.add("width", "min(520px, 100%)")
    md.add("max-height", "calc(100vh - 28px)")
    md.add("margin", "0 auto")
    md.add("overflow", "auto")
    md.add("background", "Canvas")

    # .audience-list, .chat-history-list, .recommendation-list
    css.add_rule(
        ".audience-list, .chat-history-list, .recommendation-list"
    ).add("display", "grid").add("gap", "7px").add("margin-top", "9px")

    # .chat-history-row
    chr = css.add_rule(".chat-history-row")
    chr.add("padding", "8px 9px")
    chr.add("border", "1px solid var(--border)")
    chr.add("border-radius", "9px")
    chr.add("background", "var(--surface)")
    chr.add("font-size", "11px")
    chr.add("line-height", "1.4")
    chr.add("overflow-wrap", "anywhere")

    # .chat-history-meta
    chm = css.add_rule(".chat-history-meta")
    chm.add("display", "block")
    chm.add("margin-bottom", "3px")
    chm.add("color", "var(--muted)")
    chm.add("font-size", "10px")

    # .audience-row
    ar = css.add_rule(".audience-row")
    ar.add("display", "grid")
    ar.add("gap", "6px")
    ar.add("padding", "9px")
    ar.add("border", "1px solid var(--border)")
    ar.add("border-radius", "9px")
    ar.add("background", "var(--surface)")

    # .audience-row-head
    arh = css.add_rule(".audience-row-head")
    arh.add("display", "flex")
    arh.add("align-items", "center")
    arh.add("justify-content", "space-between")
    arh.add("gap", "8px")

    # .audience-row select
    css.add_rule(".audience-row select").add("width", "auto").add("max-width", "170px")

    # .audience-metrics
    css.add_rule(".audience-metrics").add("color", "var(--muted)").add(
        "font-size", "10px"
    ).add("line-height", "1.45")

    # .option-row
    orow = css.add_rule(".option-row")
    orow.add("display", "flex")
    orow.add("align-items", "flex-start")
    orow.add("gap", "7px")
    orow.add("margin-top", "8px")
    orow.add("color", "var(--muted)")
    orow.add("font-size", "11px")
    orow.add("line-height", "1.35")

    # .option-row input
    css.add_rule(".option-row input").add("margin", "1px 0 0").add(
        "accent-color", "var(--accent)"
    )

    # .auto-chat-refresh
    css.add_rule(".auto-chat-refresh").add("align-items", "center")

    # .external-speech-trigger-row
    estr = css.add_rule(".external-speech-trigger-row")
    estr.add("align-items", "center")

    # .external-speech-trigger-row label
    css.add_rule(".external-speech-trigger-row label").add("display", "flex").add(
        "align-items", "center"
    ).add("gap", "7px")

    # .external-speech-trigger-row input[type="text"]
    estr_inp = css.add_rule('.external-speech-trigger-row input[type="text"]')
    estr_inp.add("width", "48px")
    estr_inp.add("margin-left", "3px")
    estr_inp.add("padding", "3px 4px")
    estr_inp.add("border", "1px solid var(--border)")
    estr_inp.add("border-radius", "6px")
    estr_inp.add("background", "Canvas")
    estr_inp.add("color", "CanvasText")
    estr_inp.add("font", "inherit")
    estr_inp.add("font-size", "11px")

    # .auto-chat-refresh input[type="number"]
    acr_inp = css.add_rule('.auto-chat-refresh input[type="number"]')
    acr_inp.add("width", "48px")
    acr_inp.add("margin-left", "3px")
    acr_inp.add("padding", "3px 4px")
    acr_inp.add("border", "1px solid var(--border)")
    acr_inp.add("border-radius", "6px")
    acr_inp.add("background", "Canvas")
    acr_inp.add("color", "CanvasText")
    acr_inp.add("font", "inherit")
    acr_inp.add("font-size", "11px")

    # .quick-recover-setting input[type="number"]
    qrs_inp = css.add_rule('.quick-recover-setting input[type="number"]')
    qrs_inp.add("width", "48px")
    qrs_inp.add("margin-left", "3px")
    qrs_inp.add("padding", "3px 4px")
    qrs_inp.add("border", "1px solid var(--border)")
    qrs_inp.add("border-radius", "6px")
    qrs_inp.add("background", "Canvas")
    qrs_inp.add("color", "CanvasText")
    qrs_inp.add("font", "inherit")
    qrs_inp.add("font-size", "11px")

    # .audio-note
    css.add_rule(".audio-note").add("margin", "1px 0 0")

    # .profile-info
    pi = css.add_rule(".profile-info")
    pi.add("display", "grid")
    pi.add("gap", "8px")
    pi.add("margin-top", "11px")

    # .profile-heading
    css.add_rule(".profile-heading").add("margin", "0").add("font-size", "14px").add(
        "font-weight", "800"
    )

    # .profile-handle, .profile-bio
    css.add_rule(".profile-handle, .profile-bio").add("margin", "0").add(
        "color", "var(--muted)"
    ).add("font-size", "11px").add("line-height", "1.45").add(
        "white-space", "pre-wrap"
    )

    # .profile-stats
    ps = css.add_rule(".profile-stats")
    ps.add("display", "grid")
    ps.add("grid-template-columns", "repeat(3, minmax(0, 1fr))")
    ps.add("gap", "6px")

    # .profile-stat
    pst = css.add_rule(".profile-stat")
    pst.add("padding", "7px")
    pst.add("border", "1px solid var(--border)")
    pst.add("border-radius", "8px")
    pst.add("background", "Canvas")

    # .profile-stat strong, .profile-stat span
    css.add_rule(".profile-stat strong, .profile-stat span").add("display", "block")

    # .profile-stat span
    css.add_rule(".profile-stat span").add("margin-top", "2px").add(
        "color", "var(--muted)"
    ).add("font-size", "9px").add("text-transform", "uppercase")

    # .summary-info
    si = css.add_rule(".summary-info")
    si.add("margin-top", "10px")
    si.add("padding-top", "9px")
    si.add("border-top", "1px solid var(--border)")
    si.add("font-size", "11px")
    si.add("line-height", "1.45")

    # .summary-text
    css.add_rule(".summary-text").add("margin", "6px 0 0").add(
        "white-space", "pre-wrap"
    )

    # .recommendation-controls
    rc = css.add_rule(".recommendation-controls")
    rc.add("display", "grid")
    rc.add("grid-template-columns", "minmax(70px, .7fr) minmax(150px, 1.3fr)")
    rc.add("gap", "8px")
    rc.add("margin-top", "10px")

    # .recommendation-controls label
    rcl = css.add_rule(".recommendation-controls label")
    rcl.add("display", "grid")
    rcl.add("gap", "4px")
    rcl.add("color", "var(--muted)")
    rcl.add("font-size", "10px")

    # .recommendation-list.empty
    css.add_rule(".recommendation-list.empty").add("display", "block").add(
        "color", "var(--muted)"
    ).add("font-size", "12px")

    # .recommendation-row
    rr = css.add_rule(".recommendation-row")
    rr.add("padding", "9px")
    rr.add("border", "1px solid var(--border)")
    rr.add("border-radius", "9px")
    rr.add("background", "Canvas")

    # .recommendation-head
    rh = css.add_rule(".recommendation-head")
    rh.add("display", "flex")
    rh.add("align-items", "flex-start")
    rh.add("justify-content", "space-between")
    rh.add("gap", "8px")

    # .recommendation-name
    rn = css.add_rule(".recommendation-name")
    rn.add("min-width", "0")
    rn.add("margin", "0")
    rn.add("font-size", "11px")
    rn.add("font-weight", "800")
    rn.add("overflow-wrap", "anywhere")

    # .recommendation-viewers
    css.add_rule(".recommendation-viewers").add("flex", "0 0 auto").add(
        "color", "var(--muted)"
    ).add("font-size", "10px").add("font-variant-numeric", "tabular-nums")

    # .recommendation-description
    rd = css.add_rule(".recommendation-description")
    rd.add("margin", "5px 0 0")
    rd.add("color", "var(--muted)")
    rd.add("font-size", "10px")
    rd.add("line-height", "1.4")
    rd.add("overflow-wrap", "anywhere")

    # .recommendation-link
    rl = css.add_rule(".recommendation-link")
    rl.add("display", "inline-block")
    rl.add("margin-top", "6px")
    rl.add("color", "var(--accent)")
    rl.add("font-size", "11px")
    rl.add("font-weight", "700")

    # .list
    lst = css.add_rule(".list")
    lst.add("display", "grid")
    lst.add("gap", "8px")
    lst.add("margin-top", "11px")
    lst.add("max-height", "300px")
    lst.add("overflow", "auto")

    # .list.empty
    css.add_rule(".list.empty").add("display", "block").add("color", "var(--muted)").add(
        "font-size", "12px"
    )

    # .item
    it = css.add_rule(".item")
    it.add("padding", "10px")
    it.add("border", "1px solid var(--border)")
    it.add("border-radius", "9px")
    it.add("background", "Canvas")

    # .item-head
    ih = css.add_rule(".item-head")
    ih.add("display", "flex")
    ih.add("align-items", "center")
    ih.add("justify-content", "space-between")
    ih.add("gap", "8px")

    # .item-title
    css.add_rule(".item-title").add("font-size", "12px").add("font-weight", "800")

    # .item-meta, .item-url, .caption-meta
    css.add_rule(".item-meta, .item-url, .caption-meta").add(
        "color", "var(--muted)"
    ).add("font-size", "10px")

    # .item-url
    iu = css.add_rule(".item-url")
    iu.add("margin-top", "6px")
    iu.add("overflow-wrap", "anywhere")
    iu.add("max-height", "42px")
    iu.add("overflow", "hidden")

    # .copy
    css.add_rule(".copy").add("flex", "0 0 auto").add("padding", "6px 8px")

    # .caption-text
    ct = css.add_rule(".caption-text")
    ct.add("margin", "5px 0 0")
    ct.add("white-space", "pre-wrap")
    ct.add("font-size", "12px")
