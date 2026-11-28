// abstraction-provenance: {"artifact_sha256": "d1ebbaf9b7ea7c7a1bd944e2a31ddcfe599731ba7881e74afdd769ef7af61a91", "source_sha256": "f76d25200d74ebc530580d7a7afb24c88ee8981f06c4d1734500f4cc830c4fe9", "target_language": "go"}
// scrape_to_markdown.py — portiert nach go
// Quelle: python, OpenClaw@gateway1:skills/web-markdown-scraper/scripts/scrape_to_markdown.py
// auch in: OpenClaw@gateway2:skills/web-markdown-scraper/scripts/scrape_to_markdown.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"encoding/json"
	"fmt"
	"io/ioutil"
	"net/url"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strings"
	"time"

	"github.com/PuerkitoBio/goquery"
	"github.com/gocolly/colly/v2"
	"github.com/olekukonko/tablewriter"
)

// toStr converts interface{} to string
func toStr(value interface{}) string {
	if value == nil {
		return ""
	}
	switch v := value.(type) {
	case string:
		return v
	case []byte:
		return string(v)
	default:
		return fmt.Sprintf("%v", v)
	}
}

// slugify creates a URL-safe filename from text
func slugify(text string, maxLen int) string {
	// Remove non-word characters
	reg := regexp.MustCompile(`[^\w\s-]`)
	text = reg.ReplaceAllString(text, "")
	text = strings.ToLower(strings.TrimSpace(text))
	
	// Replace spaces and hyphens with single hyphen
	reg = regexp.MustCompile(`[-\s]+`)
	text = reg.ReplaceAllString(text, "-")
	
	// Truncate and remove leading/trailing hyphens
	if len(text) > maxLen {
		text = text[:maxLen]
	}
	text = strings.Trim(text, "-")
	
	if text == "" {
		return "page"
	}
	return text
}

// extractTitle extracts title from HTML
func extractTitle(html string) string {
	re := regexp.MustCompile(`(?i)<title[^>]*>(.*?)</title>`)
	matches := re.FindStringSubmatch(html)
	if len(matches) < 2 {
		return ""
	}
	
	title := matches[1]
	// Remove HTML tags
	tagRe := regexp.MustCompile(`<[^>]+>`)
	title = tagRe.ReplaceAllString(title, " ")
	
	// Normalize whitespace
	spaceRe := regexp.MustCompile(`\s+`)
	title = spaceRe.ReplaceAllString(title, " ")
	
	return strings.TrimSpace(title)
}

// htmlToMarkdown converts HTML to Markdown-like text
func htmlToMarkdown(html string, preserveLinks bool, bodyWidth int) string {
	doc, err := goquery.NewDocumentFromReader(strings.NewReader(html))
	if err != nil {
		return ""
	}
	
	var result strings.Builder
	
	// Process elements
	doc.Find("*").Each(func(i int, s *goquery.Selection) {
		tagName := goquery.NodeName(s)
		text := strings.TrimSpace(s.Text())
		
		if text == "" {
			return
		}
		
		switch tagName {
		case "h1", "h2", "h3", "h4", "h5", "h6":
			result.WriteString("\n\n" + strings.Repeat("#", int(tagName[1]-'0')) + " " + text + "\n\n")
		case "p":
			result.WriteString("\n\n" + text + "\n")
		case "br":
			result.WriteString("\n")
		case "a":
			if preserveLinks {
				if href, exists := s.Attr("href"); exists {
					result.WriteString("[" + text + "](" + href + ")")
				} else {
					result.WriteString(text)
				}
			} else {
				result.WriteString(text)
			}
		case "strong", "b":
			result.WriteString("**" + text + "**")
		case "em", "i":
			result.WriteString("*" + text + "*")
		case "li":
			result.WriteString("* " + text + "\n")
		case "blockquote":
			lines := strings.Split(text, "\n")
			for _, line := range lines {
				result.WriteString("> " + line + "\n")
			}
		default:
			result.WriteString(text)
		}
	})
	
	markdown := result.String()
	
	// Clean up excessive newlines
	newlineRe := regexp.MustCompile(`\n{3,}`)
	markdown = newlineRe.ReplaceAllString(markdown, "\n\n")
	
	return strings.TrimSpace(markdown)
}

// loadUrls loads URLs from command line args and file
func loadUrls(urlArgs []string, urlFile string) ([]string, error) {
	urls := make([]string, 0)
	
	// Add URLs from command line
	urls = append(urls, urlArgs...)
	
	// Load URLs from file if provided
	if urlFile != "" {
		content, err := ioutil.ReadFile(urlFile)
		if err != nil {
			return nil, err
		}
		
		lines := strings.Split(string(content), "\n")
		for _, line := range lines {
			line = strings.TrimSpace(line)
			if line != "" && !strings.HasPrefix(line, "#") {
				urls = append(urls, line)
			}
		}
	}
	
	// Deduplicate URLs
	seen := make(map[string]bool)
	clean := make([]string, 0)
	for _, u := range urls {
		if !seen[u] {
			clean = append(clean, u)
			seen[u] = true
		}
	}
	
	return clean, nil
}

// validateURL checks if URL is valid
func validateURL(u string) bool {
	parsed, err := url.Parse(u)
	if err != nil {
		return false
	}
	return (parsed.Scheme == "http" || parsed.Scheme == "https") && parsed.Host != ""
}

// fetchPage fetches a web page
func fetchPage(pageURL string, timeout int) (string, int, error) {
	c := colly.NewCollector(
		colly.Async(true),
	)
	
	c.SetRequestTimeout(time.Duration(timeout) * time.Second)
	
	var htmlContent string
	var statusCode int
	
	c.OnResponse(func(r *colly.Response) {
		htmlContent = string(r.Body)
		statusCode = r.StatusCode
	})
	
	c.OnError(func(r *colly.Response, err error) {
		if htmlContent == "" {
			htmlContent = err.Error()
		}
	})
	
	err := c.Visit(pageURL)
	if err != nil {
		return "", 0, err
	}
	
	c.Wait()
	
	return htmlContent, statusCode, nil
}

// pickMainHTML tries to find main content area
func pickMainHTML(html string, preferredSelector string) (string, string) {
	doc, err := goquery.NewDocumentFromReader(strings.NewReader(html))
	if err != nil {
		return html, ""
	}
	
	selectors := []string{}
	if preferredSelector != "" {
		selectors = append(selectors, preferredSelector)
	}
	
	selectors = append(selectors, 
		"article",
		"main",
		"[role='main']",
		".post-content",
		".entry-content",
		".article-content",
		"body",
	)
	
	for _, selector := range selectors {
		s := doc.Find(selector).First()
		if s.Length() > 0 {
			htmlContent, _ := s.Html()
			if len(htmlContent) >= 120 {
				return htmlContent, selector
			}
		}
	}
	
	return html, ""
}

type Result struct {
	URL                  string `json:"url"`
	Ok                   bool   `json:"ok"`
	Title                string `json:"title"`
	Status               int    `json:"status,omitempty"`
	SelectorUsed         string `json:"selector_used,omitempty"`
	Backend              string `json:"backend,omitempty"`
	Markdown             string `json:"markdown"`
	Preview              string `json:"preview"`
	OutputMarkdownFile   string `json:"output_markdown_file,omitempty"`
	Error                string `json:"error,omitempty"`
}

type IndexPayload struct {
	Ok              bool     `json:"ok"`
	Count           int      `json:"count"`
	SuccessCount    int      `json:"success_count"`
	FailureCount    int      `json:"failure_count"`
	OutputIndexFile string   `json:"output_index_file"`
	Results         []Result `json:"results"`
}

func main() {
	// Parse command line arguments
	var urls []string
	var urlFile string
	var selector string
	var js bool
	var waitSelector string
	var preserveLinks bool
	var bodyWidth int
	var timeout int
	var outputDir string
	var automatchDomain string
	
	// Simple argument parsing
	args := os.Args[1:]
	for i := 0; i < len(args); i++ {
		arg := args[i]
		switch arg {
		case "--url":
			i++
			if i < len(args) {
				urls = append(urls, args[i])
			}
		case "--url-file":
			i++
			if i < len(args) {
				urlFile = args[i]
			}
		case "--selector":
			i++
			if i < len(args) {
				selector = args[i]
			}
		case "--js":
			js = true
		case "--wait-selector":
			i++
			if i < len(args) {
				waitSelector = args[i]
			}
		case "--preserve-links":
			preserveLinks = true
		case "--body-width":
			i++
			if i < len(args) {
				fmt.Sscanf(args[i], "%d", &bodyWidth)
			}
		case "--timeout":
			i++
			if i < len(args) {
				fmt.Sscanf(args[i], "%d", &timeout)
			}
		case "--output-dir":
			i++
			if i < len(args) {
				outputDir = args[i]
			}
		case "--automatch-domain":
			i++
			if i < len(args) {
				automatchDomain = args[i]
			}
		}
	}
	
	// Set defaults
	if timeout == 0 {
		timeout = 30
	}
	if outputDir == "" {
		outputDir = "outputs"
	}
	
	// Load URLs
	urlList, err := loadUrls(urls, urlFile)
	if err != nil {
		result := map[string]interface{}{
			"ok":    false,
			"error": fmt.Sprintf("Failed to load URLs: %v", err),
		}
		jsonData, _ := json.Marshal(result)
		fmt.Println(string(jsonData))
		os.Exit(1)
	}
	
	if len(urlList) == 0 {
		result := map[string]interface{}{
			"ok":    false,
			"error": "No URLs provided",
		}
		jsonData, _ := json.Marshal(result)
		fmt.Println(string(jsonData))
		os.Exit(1)
	}
	
	// Validate URLs
	for _, u := range urlList {
		if !validateURL(u) {
			result := map[string]interface{}{
				"ok":    false,
				"error": fmt.Sprintf("Invalid URL: %s", u),
			}
			jsonData, _ := json.Marshal(result)
			fmt.Println(string(jsonData))
			os.Exit(1)
		}
	}
	
	// Create output directory
	err = os.MkdirAll(outputDir, 0755)
	if err != nil {
		result := map[string]interface{}{
			"ok":    false,
			"error": fmt.Sprintf("Failed to create output directory: %v", err),
		}
		jsonData, _ := json.Marshal(result)
		fmt.Println(string(jsonData))
		os.Exit(1)
	}
	
	results := make([]Result, 0)
	
	// Process each URL
	for _, u := range urlList {
		item := Result{
			URL:  u,
			Ok:   false,
			Title: "",
		}
		
		func() {
			defer func() {
				if r := recover(); r != nil {
					item.Error = fmt.Sprintf("Panic occurred: %v", r)
				}
			}()
			
			// Fetch page
			htmlContent, statusCode, err := fetchPage(u, timeout)
			if err != nil {
				item.Error = err.Error()
				return
			}
			
			// Extract main HTML
			html, selectorUsed := pickMainHTML(htmlContent, selector)
			if html == "" {
				item.Error = "No HTML content extracted from page"
				return
			}
			
			// Extract title
			title := extractTitle(html)
			if title == "" {
				parsedURL, _ := url.Parse(u)
				title = parsedURL.Host
			}
			
			// Convert to markdown
			markdown := htmlToMarkdown(html, preserveLinks, bodyWidth)
			
			// Save markdown file
			filename := slugify(fmt.Sprintf("%s-%s", func() string {
				parsedURL, _ := url.Parse(u)
				return parsedURL.Host
			}(), title), 80) + ".md"
			
			mdPath := filepath.Join(outputDir, filename)
			err = ioutil.WriteFile(mdPath, []byte(markdown), 0644)
			if err != nil {
				item.Error = fmt.Sprintf("Failed to write markdown file: %v", err)
				return
			}
			
			item.Ok = true
			item.Title = title
			item.Status = statusCode
			item.SelectorUsed = selectorUsed
			item.Backend = "colly"
			item.Markdown = markdown
			if len(markdown) > 1200 {
				item.Preview = markdown[:1200]
			} else {
				item.Preview = markdown
			}
			item.OutputMarkdownFile = mdPath
		}()
		
		results = append(results, item)
	}
	
	// Calculate success statistics
	ok := false
	successCount := 0
	failureCount := 0
	
	for _, r := range results {
		if r.Ok {
			ok = true
			successCount++
		} else {
			failureCount++
		}
	}
	
	// Create index file
	indexPath := filepath.Join(outputDir, "index.json")
	payload := IndexPayload{
		Ok:              ok,
		Count:           len(results),
		SuccessCount:    successCount,
		FailureCount:    failureCount,
		OutputIndexFile: indexPath,
		Results:         results,
	}
	
	jsonData, err := json.MarshalIndent(payload, "", "  ")
	if err != nil {
		result := map[string]interface{}{
			"ok":    false,
			"error": fmt.Sprintf("Failed to marshal JSON: %v", err),
		}
		jsonResult, _ := json.Marshal(result)
		fmt.Println(string(jsonResult))
		os.Exit(1)
	}
	
	err = ioutil.WriteFile(indexPath, jsonData, 0644)
	if err != nil {
		result := map[string]interface{}{
			"ok":    false,
			"error": fmt.Sprintf("Failed to write index file: %v", err),
		}
		jsonResult, _ := json.Marshal(result)
		fmt.Println(string(jsonResult))
		os.Exit(1)
	}
	
	fmt.Println(string(jsonData))
}
