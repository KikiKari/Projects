// abstraction-provenance: {"artifact_sha256": "30670c3c5a80e147df6102b7b645b3f7996947f014039d30742df5445f583774", "source_sha256": "e4fcb95b6aa05b8fa419b7ed085317debab4e29b8cfb62a4d3ab8ec952610874", "target_language": "go"}
// tiktok-get-stream.js — portiert nach go
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-get-stream.js
// Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

//
// Erweiterter TikTok LIVE URL-Extraktor.
//
// Reihenfolge: Chromium/CDP-Netzwerk-Interception, streamlink, dann yt-dlp.
// Jedes Ergebnis wird schema-normalisiert und muss eine erlaubte HTTPS
// TikTok-CDN FLV-URL sein. Fallbacks nutzen feste Argument-Arrays,
// begrenzte Ausgaben, Timeouts und Prozessgruppen-Aufraeumung.
//
// Exit 0 = URL, 1 = offline/eingeschraenkt/keine URL, 2 = Abhaengigkeits-/
// technischer Fehler, 75 = ueberlastet vor dem Browser-Start.

package main

import (
	"bufio"
	"bytes"
	"context"
	"crypto/rand"
	"crypto/sha1"
	"crypto/tls"
	"encoding/base64"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"io"
	"net"
	"net/http"
	"net/url"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"sort"
	"strconv"
	"strings"
	"sync"
	"syscall"
	"time"
	"unicode/utf8"
)

// ---------------------------------------------------------------------------
// Konstant
