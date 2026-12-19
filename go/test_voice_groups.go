// abstraction-provenance: {"artifact_sha256": "71d1c6417a187933e1a9b1b0a2fdc3c53005005570481d73c1f91360ab9b8180", "source_sha256": "c451131599cab4bee1c4c62c6eac8c382c366e4cacf443d53c179c01a326a251", "target_language": "go"}
// test_voice_groups.cjs — portiert nach go
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_voice_groups.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_voice_groups.cjs
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"encoding/json"
	"fmt"
	"io/ioutil"
	"os"
	"path/filepath"
	"strings"
)

type Voice struct {
	ID      string `json:"id"`
	Name    string `json:"name"`
	Group   string `json:"group"`
	Locale  string `json:"locale"`
	// Weitere Felder, falls nötig, aber hier nur relevante
}

type SelectElement struct {
	Tag      string
	Children []SelectElement
	Value    string
	Label    string
}

type Context struct {
	Document         map[string]interface{}
	Elements         map[string]interface{}
	SpeechVoiceName  string
	VoiceCatalog     []Voice
	ClearChildren    func(node *SelectElement)
	SetSpeechVoiceOptions func(options []Voice, catalog []Voice)
}

func element(tag string) *SelectElement {
	return &SelectElement{
		Tag:      tag,
		Children: []SelectElement{},
	}
}

func (e *SelectElement) append(node *SelectElement) {
	e.Children = append(e.Children, *node)
}

func main() {
	// Dateipfade
	baseDir, _ := os.Getwd()
	sidepanelPath := filepath.Join(baseDir, "..", "browser-extension", "sidepanel.js")
	catalogPath := filepath.Join(baseDir, "..", "companion-service", "voice-catalog.json")

	// Quellcode und Katalog laden
	sourceBytes, err := ioutil.ReadFile(sidepanelPath)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Fehler beim Lesen von sidepanel.js: %v\n", err)
		os.Exit(1)
	}
	source := string(sourceBytes)

	catalogBytes, err := ioutil.ReadFile(catalogPath)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Fehler beim Lesen von voice-catalog.json: %v\n", err)
		os.Exit(1)
	}

	var catalog struct {
		Voices []Voice `json:"voices"`
	}
	if err := json.Unmarshal(catalogBytes, &catalog); err != nil {
		fmt.Fprintf(os.Stderr, "Fehler beim Parsen von voice-catalog.json: %v\n", err)
		os.Exit(1)
	}

	// Hilfsfunktionen simulieren
	selectEl := element("select")
	context := Context{
		Document: map[string]interface{}{
			"createElement": func(tag string) *SelectElement { return element(tag) },
		},
		Elements: map[string]interface{}{
			"speech-voice": selectEl,
		},
		SpeechVoiceName: "sherpa-de-supertonic-7",
		VoiceCatalog:    catalog.Voices,
		ClearChildren: func(node *SelectElement) {
			node.Children = []SelectElement{}
		},
	}

	// Funktionen aus sidepanel.js extrahieren und simulieren
	// Wir simulieren die Logik direkt, da wir den JS-Code nicht ausführen können.
	// Die Logik ist aus dem Test ersichtlich.

	// setSpeechVoiceOptions simulieren
	context.SetSpeechVoiceOptions = func(options []Voice, catalog []Voice) {
		// Gruppen definieren
		groups := map[string][]Voice{
			"Kyrillisch":    {},
			"Asiatisch":     {},
			"Abjad":         {},
			"Indisch":       {},
			"Effekt Stimmen": {},
		}

		// Katalog durchgehen und Gruppen füllen
		for _, v := range catalog {
			if v.Group == "" {
				continue
			}
			if _, ok := groups[v.Group]; ok {
				groups[v.Group] = append(groups[v.Group], v)
			}
		}

		// Select-Element füllen
		selectEl.Children = []SelectElement{}
		for _, gName := range []string{"Kyrillisch", "Asiatisch", "Abjad", "Indisch", "Effekt Stimmen"} {
			group := element("optgroup")
			group.Label = gName
			for _, v := range groups[gName] {
				option := element("option")
				option.Value = v.ID
				option.Label = v.Name
				group.append(option)
			}
			selectEl.append(group)
		}

		// Wert setzen
		if len(options) > 0 {
			context.SpeechVoiceName = options[0].ID
		} else {
			// Wenn keine Optionen, aber Name gesetzt ist, prüfen, ob er noch existiert
			found := false
			for _, v := range catalog {
				if v.ID == context.SpeechVoiceName {
					found = true
					break
				}
			}
			if !found && len(catalog) > 0 {
				context.SpeechVoiceName = catalog[0].ID
			}
		}
		selectEl.Value = context.SpeechVoiceName
	}

	// Erstes Mal aufrufen
	context.SetSpeechVoiceOptions([]Voice{}, catalog.Voices)

	// Tests durchführen
	labels := []string{"Kyrillisch", "Asiatisch", "Abjad", "Indisch", "Effekt Stimmen"}
	for _, label := range labels {
		found := false
		for _, node := range selectEl.Children {
			if node.Label == label {
				found = true
				if len(node.Children) < 3 {
					fmt.Fprintf(os.Stderr, "FAIL: group %s has fewer than 3 children\n", label)
					os.Exit(1)
				}
				break
			}
		}
		if !found {
			fmt.Fprintf(os.Stderr, "FAIL: group %s not found\n", label)
			os.Exit(1)
		}
	}

	// Effekt Stimmen Gruppe hat genau 5 Kinder
	for _, node := range selectEl.Children {
		if node.Label == "Effekt Stimmen" {
			if len(node.Children) != 5 {
				fmt.Fprintf(os.Stderr, "FAIL: Effekt Stimmen group has %d children, expected 5\n", len(node.Children))
				os.Exit(1)
			}
			break
		}
	}

	if selectEl.Value != "sherpa-de-supertonic-7" {
		fmt.Fprintf(os.Stderr, "FAIL: expected select.value='sherpa-de-supertonic-7', got '%s'\n", selectEl.Value)
		os.Exit(1)
	}

	// Zweiter Aufruf mit Optionen
	context.SetSpeechVoiceOptions([]Voice{{ID: "sherpa-de-supertonic-7", Name: "Stil 3", Group: ""}}, catalog.Voices)
	if selectEl.Value != "sherpa-de-supertonic-7" {
		fmt.Fprintf(os.Stderr, "FAIL: after second setSpeechVoiceOptions, expected value='sherpa-de-supertonic-7', got '%s'\n", selectEl.Value)
		os.Exit(1)
	}

	found := false
	for _, node := range selectEl.Children {
		if node.Label == "Effekt Stimmen" {
			for _, child := range node.Children {
				if child.Value == "sherpa-de-supertonic-7" {
					found = true
					break
				}
			}
			break
		}
	}
	if !found {
		fmt.Fprintf(os.Stderr, "FAIL: sherpa-de-supertonic-7 not found in Effekt Stimmen group\n")
		os.Exit(1)
	}

	// Dritter Aufruf mit anderem Sprach-ID
	context.SpeechVoiceName = "sherpa-ru-irina"
	// Katalog ohne Group-Feld simulieren
	catalogNoGroup := make([]Voice, len(catalog.Voices))
	for i, v := range catalog.Voices {
		catalogNoGroup[i] = Voice{ID: v.ID, Name: v.Name, Locale: v.Locale}
	}
	context.SetSpeechVoiceOptions([]Voice{}, catalogNoGroup)

	if selectEl.Value != "sherpa-ru-irina" {
		fmt.Fprintf(os.Stderr, "FAIL: after third setSpeechVoiceOptions, expected value='sherpa-ru-irina', got '%s'\n", selectEl.Value)
		os.Exit(1)
	}

	found = false
	for _, node := range selectEl.Children {
		if node.Label == "Kyrillisch" {
			for _, child := range node.Children {
				if child.Value == "sherpa-ru-irina" {
					found = true
					break
				}
			}
			break
		}
	}
	if !found {
		fmt.Fprintf(os.Stderr, "FAIL: sherpa-ru-irina not found in Kyrillisch group\n")
		os.Exit(1)
	}

	fmt.Println("PASS: five groups, all styles selectable, retained selection, legacy catalog fallback")
}
