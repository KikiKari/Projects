#!/usr/bin/env tclsh8.6
# abstraction-provenance: {"artifact_sha256": "131f545285afca9f8f75e47779841358a8a3681fd13bf1d8987b05bb87bde739", "source_sha256": "bd5e8471aaea5c0363d9dc02d463bb9457ebc4a5966d80d8e676c05884c60936", "target_language": "tcl"}
# OnboardingandProjects_canvablock.css — portiert nach tcl
# Quelle: css, Projects@abstractions:css/OnboardingandProjects_canvablock.css
# Erzeugt: 2026-12-30 durch ABSTRACTIONS_MANAGER.py

# OnboardingandProjects_canvablock.css generator in Tcl 8.6
# Generates the CSS file structurally from data definitions

package require Tcl 8.6

proc write_css {filename} {
    set css [generate_css]
    set fh [open $filename w]
    puts -nonewline $fh $css
    close $fh
}

proc generate_css {} {
    set out ""
    
    # Header comments
    append out "/* abstraction-provenance: {\"artifact_sha256\": \"780f336dc86e57cf6c7529620a3f20415b0a1eafe37069e744934473451ad32d\", \"source_sha256\": \"96e8663e926f71c6b1a355b794bf7ff5344b02ff0653455b4248fc26545b5836\", \"target_language\": \"css\"} */\n"
    append out "/* OnboardingandProjects_canvablock.html \u2014 portiert nach css */\n"
    append out "/* Quelle: html, Onboarding@main:docs/appendix/claude-cowork/OnboardingandProjects_canvablock.html */\n"
    append out "/* Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py */\n\n"
    
    # :root custom properties
    append out ":root {\n"
    
    # Color tokens
    append out "  /* ===== Color tokens ===== */\n"
    set colors {
        bg              #FAF8F4
        surface         #FFFFFF
        surface-2       #F1EEE7
        ink             #1B1A17
        ink-2           #3C3A34
        muted           #6E6A61
        line            #E5E1D8
        line-strong     #D4CFC3
        accent          #A8542F
        accent-press    #8E4526
        accent-tint     #F1E5DD
        on-accent       #FFFFFF
        accent-2        #2E7D7B
        accent-2-press  #225E5B
        accent-3        #C77D2E
        footer-bg       #191815
        footer-fg       #EFEAE0
        footer-muted    #9A958A
    }
    foreach {name value} $colors {
        append out "  --$name: $value;\n"
    }
    
    # Type tokens
    append out "\n  /* ===== Type tokens ===== */\n"
    set fonts {
        font-display    "'Newsreader', Georgia, 'Times New Roman', serif"
        font-sans       "'Hanken Grotesk', system-ui, -apple-system, sans-serif"
        font-mono       "'JetBrains Mono', ui-monospace, 'SFMono-Regular', monospace"
    }
    foreach {name value} $fonts {
        append out "  --$name: $value;\n"
    }
    
    # Radius tokens
    append out "\n  /* ===== Radius tokens ===== */\n"
    set radii {
        radius-sm       6px
        radius-md       10px
        radius-lg       18px
        radius-pill     999px
    }
    foreach {name value} $radii {
        append out "  --$name: $value;\n"
    }
    
    # Shadow tokens
    append out "\n  /* ===== Shadow tokens ===== */\n"
    set shadows {
        shadow-sm       "0 1px 2px rgba(27, 26, 23, .06)"
        shadow-md       "0 10px 30px -16px rgba(27, 26, 23, .22)"
        shadow-lg       "0 34px 70px -34px rgba(27, 26, 23, .32)"
    }
    foreach {name value} $shadows {
        append out "  --$name: $value;\n"
    }
    
    append out "}\n\n"
    
    # Universal selector
    append out "* {\n"
    append out "  box-sizing: border-box;\n"
    append out "}\n\n"
    
    # html, body
    append out "html,\nbody {\n"
    append out "  margin: 0;\n"
    append out "  padding: 0;\n"
    append out "}\n\n"
    
    # body
    append out "body {\n"
    append out "  background: var(--bg);\n"
    append out "}\n\n"
    
    # a selector
    append out "a {\n"
    append out "  color: inherit;\n"
    append out "}\n\n"
    
    # Keyframes animations
    set keyframes {
        verbIn {
            from {opacity: 0; transform: translateY(.55em);}
            to   {opacity: 1; transform: none;}
        }
        orbFloat {
            "0%, 100%" {transform: translateY(0);}
            "50%"      {transform: translateY(-9px);}
        }
        orbShimmer {
            from {transform: rotate(0deg);}
            to   {transform: rotate(360deg);}
        }
        stripeMove {
            from {background-position: 0 0;}
            to   {background-position: 12px 0;}
        }
        softGlow {
            "0%, 100%" {opacity: .55;}
            "50%"      {opacity: .9;}
        }
        auroraFlicker {
            "0%"   {opacity: .32;}
            "12%"  {opacity: .72;}
            "24%"  {opacity: .4;}
            "38%"  {opacity: .85;}
            "52%"  {opacity: .46;}
            "66%"  {opacity: .78;}
            "80%"  {opacity: .5;}
            "100%" {opacity: .34;}
        }
        auroraDrift {
            "0%, 100%" {transform: translateY(0) rotate(0deg) scale(1);}
            "50%"      {transform: translateY(-6%) rotate(9deg) scale(1.09);}
        }
        auroraHue {
            from {filter: blur(7px) hue-rotate(-22deg);}
            to   {filter: blur(10px) hue-rotate(46deg);}
        }
        heroKenburns {
            "0%"   {transform: scale(1.06) translate(0, 0);}
            "50%"  {transform: scale(1.14) translate(-2.5%, -2%);}
            "100%" {transform: scale(1.06) translate(0, 0);}
        }
        cloudDrift1 {
            "0%, 100%" {transform: translate(0, 0);}
            "50%"      {transform: translate(10%, -6%);}
        }
        cloudDrift2 {
            "0%, 100%" {transform: translate(0, 0);}
            "50%"      {transform: translate(-9%, 5%);}
        }
        cloudDrift3 {
            "0%, 100%" {transform: translate(0, 0);}
            "50%"      {transform: translate(6%, 8%);}
        }
        auroraSpin {
            from {transform: rotate(0deg);}
            to   {transform: rotate(360deg);}
        }
        cloudOrbit {
            from {transform: rotate(0deg);}
            to   {transform: rotate(360deg);}
        }
    }
    
    foreach {name frames} $keyframes {
        append out "@keyframes $name {\n"
        foreach {selector props} $frames {
            append out "  $selector {\n"
            foreach prop [split $props ";"] {
                set prop [string trim $prop]
                if {$prop ne ""} {
                    append out "    $prop;\n"
                }
            }
            append out "  }\n"
        }
        append out "}\n\n"
    }
    
    # ::selection
    append out "::selection {\n"
    append out "  background: var(--accent-tint);\n"
    append out "  color: var(--ink);\n"
    append out "}\n"
    
    return $out
}

# Main execution
if {$argc != 1} {
    puts stderr "Usage: $argv0 <output-file>"
    exit 1
}

write_css [lindex $argv 0]
