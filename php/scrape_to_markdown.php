<?php
// abstraction-provenance: {"artifact_sha256": "ac23b6a7fd707bdf6d4f3630bd4974442b068853d416c67d8df3f1f3e98eacf8", "source_sha256": "f76d25200d74ebc530580d7a7afb24c88ee8981f06c4d1734500f4cc830c4fe9", "target_language": "php"}
// scrape_to_markdown.py — portiert nach php
// Quelle: python, OpenClaw@gateway1:skills/web-markdown-scraper/scripts/scrape_to_markdown.py
// auch in: OpenClaw@gateway2:skills/web-markdown-scraper/scripts/scrape_to_markdown.py
// Erzeugt: 2026-12-09 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

// SECURITY MANIFEST:
// Environment variables accessed: none
// External endpoints called: only URLs supplied by the user at runtime via --url / --url-file
// Local files read: --url-file path (if provided by user)
// Local files written: --output-dir/*.md, --output-dir/index.json (if --output-dir provided)
//                      Scrapling automatch SQLite DB (managed by Scrapling, local only)
// Credentials handled: --proxy value (never logged or transmitted beyond the proxy itself)
// Shell injection risk: none (pure PHP, no exec or shell interpolation)

use Symfony\Component\Console\Input\InputArgument;
use Symfony\Component\Console\Input\InputDefinition;
use Symfony\Component\Console\Input\InputOption;
use Symfony\Component\Console\Output\OutputInterface;

// Autoloading for external dependencies
require_once __DIR__ . '/vendor/autoload.php';

use Symfony\Component\Console\Application;
use Symfony\Component\Console\Command\Command;
use Symfony\Component\Console\Input\InputInterface;
use Symfony\Component\Console\Output\OutputInterface;

class ScrapeToMarkdownCommand extends Command
{
    protected static $defaultName = 'scrape:to-markdown';

    protected function configure(): void
    {
        $this->setDescription('Scrape web pages to Markdown files');
        $this->setDefinition(new InputDefinition([
            new InputOption('url', null, InputOption::VALUE_IS_ARRAY | InputOption::VALUE_OPTIONAL, 'URL to scrape'),
            new InputOption('url-file', null, InputOption::VALUE_REQUIRED, 'File containing URLs (one per line)'),
            new InputOption('selector', null, InputOption::VALUE_REQUIRED, 'Preferred CSS selector for main content'),
            new InputOption('js', null, InputOption::VALUE_NONE, 'Use JavaScript-enabled fetcher'),
            new InputOption('wait-selector', null, InputOption::VALUE_REQUIRED, 'Selector to wait for before scraping'),
            new InputOption('preserve-links', null, InputOption::VALUE_NONE, 'Preserve links in Markdown output'),
            new InputOption('body-width', null, InputOption::VALUE_REQUIRED, 'Line width for Markdown output (0 = no wrapping)', 0),
            new InputOption('timeout', null, InputOption::VALUE_REQUIRED, 'Request timeout in seconds', 30),
            new InputOption('output-dir', null, InputOption::VALUE_REQUIRED, 'Output directory for Markdown files', 'outputs'),
            new InputOption('automatch-domain', null, InputOption::VALUE_REQUIRED, 'Domain for automatch feature'),
        ]));
    }

    protected function execute(InputInterface $input, OutputInterface $output): int
    {
        $urls = $this->loadUrls($input);
        if (empty($urls)) {
            $this->writeJsonOutput($output, ['ok' => false, 'error' => 'No URLs provided']);
            return 1;
        }

        foreach ($urls as $url) {
            if (!$this->validateUrl($url)) {
                $this->writeJsonOutput($output, ['ok' => false, 'error' => "Invalid URL: {$url}"]);
                return 1;
            }
        }

        $outputDir = $input->getOption('output-dir');
        if (!is_dir($outputDir)) {
            mkdir($outputDir, 0755, true);
        }

        $results = [];
        foreach ($urls as $url) {
            $item = [
                'url' => $url,
                'ok' => false,
                'title' => '',
                'status' => null,
                'selector_used' => null,
                'backend' => null,
                'markdown' => '',
                'preview' => '',
                'output_markdown_file' => null,
                'error' => null,
            ];

            try {
                $page = $this->fetchPage($url, $input);
                $html = $this->pickMainHtml($page, $input->getOption('selector'));
                if (!$html || strlen($html) < 120) {
                    throw new RuntimeException('No HTML content extracted from page');
                }

                $title = $this->extractTitle($html) ?: parse_url($url, PHP_URL_HOST);
                $markdown = $this->htmlToMarkdown($html, $input->getOption('preserve-links'), (int)$input->getOption('body-width'));

                $filename = $this->slugify("{$title}-{$url}") . '.md';
                $mdPath = $outputDir . DIRECTORY_SEPARATOR . $filename;
                file_put_contents($mdPath, $markdown, LOCK_EX);

                $status = $this->getPageStatus($page);

                $item = [
                    'ok' => true,
                    'title' => $title,
                    'status' => $status,
                    'selector_used' => $this->lastSelectorUsed,
                    'backend' => $this->lastBackend,
                    'markdown' => $markdown,
                    'preview' => substr($markdown, 0, 1200),
                    'output_markdown_file' => $mdPath,
                ];
            } catch (Exception $e) {
                $item['error'] = $e->getMessage();
            }

            $results[] = $item;
        }

        $ok = array_filter($results, fn($x) => $x['ok']);
        $indexPath = $outputDir . DIRECTORY_SEPARATOR . 'index.json';
        $payload = [
            'ok' => !empty($ok),
            'count' => count($results),
            'success_count' => count($ok),
            'failure_count' => count($results) - count($ok),
            'output_index_file' => $indexPath,
            'results' => $results,
        ];

        file_put_contents($indexPath, json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_PRETTY_PRINT), LOCK_EX);
        $this->writeJsonOutput($output, $payload);

        return 0;
    }

    private function loadUrls(InputInterface $input): array
    {
        $urls = $input->getOption('url') ?: [];
        $urlFile = $input->getOption('url-file');
        if ($urlFile && file_exists($urlFile)) {
            $lines = file($urlFile, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES);
            foreach ($lines as $line) {
                $line = trim($line);
                if ($line && $line[0] !== '#') {
                    $urls[] = $line;
                }
            }
        }

        // Remove duplicates while preserving order
        $seen = [];
        $clean = [];
        foreach ($urls as $url) {
            if (!in_array($url, $seen, true)) {
                $seen[] = $url;
                $clean[] = $url;
            }
        }
        return $clean;
    }

    private function validateUrl(string $url): bool
    {
        $parts = parse_url($url);
        return isset($parts['scheme'], $parts['host']) &&
            in_array($parts['scheme'], ['http', 'https']) &&
            !empty($parts['host']);
    }

    private function fetchPage(string $url, InputInterface $input): object
    {
        $js = $input->getOption('js');
        $waitSelector = $input->getOption('wait-selector') ?: null;
        $timeout = (int)$input->getOption('timeout');
        $automatchDomain = $input->getOption('automatch-domain') ?: null;

        $candidates = $js ? [
            ['scrapling\\fetchers', 'DynamicFetcher'],
            ['scrapling\\fetchers', 'PlayWrightFetcher'],
            ['scrapling\\default', 'PlayWrightFetcher'],
            ['scrapling\\defaults', 'PlayWrightFetcher'],
        ] : [
            ['scrapling\\fetchers', 'Fetcher'],
            ['scrapling\\default', 'Fetcher'],
            ['scrapling\\defaults', 'Fetcher'],
        ];

        $errors = [];
        foreach ($candidates as [$module, $className]) {
            try {
                $fullClass = $module . '\\' . $className;
                if (!class_exists($fullClass)) {
                    continue;
                }

                $methodNames = ['get', 'fetch'];
                foreach ($methodNames as $methodName) {
                    $reflection = new ReflectionMethod($fullClass, $methodName);
                    if ($reflection && $reflection->isStatic()) {
                        $this->lastBackend = $fullClass . '::' . $methodName;
                        $method = [$fullClass, $methodName];
                        $kwargs = $js ? ['headless' => true] : ['timeout' => $timeout];
                        if ($js && $waitSelector) {
                            $kwargs['wait_selector'] = $waitSelector;
                        }

                        if ($automatchDomain && !$js) {
                            try {
                                $instance = new $fullClass(['automatch_domain' => $automatchDomain]);
                                $method = [$instance, $methodName];
                                $page = $method($url, $kwargs);
                                return $page;
                            } catch (Exception $e) {
                                // fallback to static method
                            }
                        }

                        $page = $method($url, $kwargs);
                        return $page;
                    }
                }
            } catch (Exception $e) {
                $errors[] = "$module\\$className: " . $e->getMessage();
            }
        }

        throw new RuntimeException('No compatible Scrapling fetcher found: ' . implode(' | ', array_slice($errors, 0, 5)));
    }

    private $lastSelectorUsed = null;
    private $lastBackend = null;

    private function pickMainHtml($page, ?string $preferredSelector = null): string
    {
        $selectors = [];
        if ($preferredSelector) {
            $selectors[] = $preferredSelector;
        }
        $selectors = array_merge($selectors, [
            'article',
            'main',
            "[role='main']",
            '.post-content',
            '.entry-content',
            '.article-content',
            'body',
        ]);

        if (method_exists($page, 'css_first')) {
            foreach ($selectors as $selector) {
                try {
                    $node = $page->css_first($selector);
                    $html = $this->extractHtml($node);
                    if ($html && strlen($html) >= 120) {
                        $this->lastSelectorUsed = $selector;
                        return $html;
                    }
                } catch (Exception $e) {
                    continue;
                }
            }
        }

        $html = $this->extractHtml($page);
        return $html;
    }

    private function extractHtml($obj): string
    {
        if ($obj === null) {
            return '';
        }

        $attrs = ['html', 'raw_html', 'content', 'markup', 'body', 'inner_html'];
        foreach ($attrs as $attr) {
            $value = null;
            if (is_object($obj)) {
                $value = $obj->$attr ?? null;
                if (is_callable($value)) {
                    try {
                        $value = $value();
                    } catch (Exception $e) {
                        $value = null;
                    }
                }
            } else {
                $value = $obj;
            }

            $text = $this->toString($value);
            if ($text && strpos($text, '<') !== false && strpos($text, '>') !== false) {
                return $text;
            }
        }

        $text = $this->toString($obj);
        return (strpos($text, '<') !== false && strpos($text, '>') !== false) ? $text : '';
    }

    private function toString($value): string
    {
        if ($value === null) {
            return '';
        }
        if (is_resource($value)) {
            return '';
        }
        if (is_object($value)) {
            return (string)$value;
        }
        if (is_string($value)) {
            return $value;
        }
        if (is_int($value) || is_float($value)) {
            return (string)$value;
        }
        if (is_bool($value)) {
            return $value ? '1' : '';
        }
        if (is_array($value)) {
            return json_encode($value);
        }
        return '';
    }

    private function extractTitle(string $html): string
    {
        $matches = [];
        if (preg_match('/<title[^>]*>(.*?)<\/title>/is', $html, $matches)) {
            $title = strip_tags($matches[1]);
            $title = preg_replace('/\s+/', ' ', $title);
            return trim($title);
        }
        return '';
    }

    private function htmlToMarkdown(string $html, bool $preserveLinks = false, int $bodyWidth = 0): string
    {
        $converter = new League\HTMLToMarkdown\HtmlConverter([
            'ignore_links' => !$preserveLinks,
            'ignore_images' => true,
            'body_width' => $bodyWidth,
            'ignore_emphasis' => false,
            'ignore_tables' => false,
        ]);
        $markdown = $converter->convert($html);
        $markdown = preg_replace('/\n{3,}/', "\n\n", $markdown);
        return trim($markdown);
    }

    private function getPageStatus($page): ?int
    {
        if (is_object($page)) {
            if (property_exists($page, 'status')) {
                return $page->status;
            }
            if (method_exists($page, 'getStatus')) {
                return $page->getStatus();
            }
            if (method_exists($page, 'getStatusCode')) {
                return $page->getStatusCode();
            }
        }
        return null;
    }

    private function slugify(string $text, int $maxLen = 80): string
    {
        $text = preg_replace('/[^\w\s-]/u', '', $text);
        $text = trim(strtolower($text));
        $text = preg_replace('/[-\s]+/', '-', $text);
        $text = substr($text, 0, $maxLen);
        $text = trim($text, '-');
        return $text ?: 'page';
    }

    private function writeJsonOutput(OutputInterface $output, array $data): void
    {
        $output->writeln(json_encode($data, JSON_UNESCAPED_UNICODE | JSON_PRETTY_PRINT));
    }
}

$application = new Application();
$application->add(new ScrapeToMarkdownCommand());
$application->run();
