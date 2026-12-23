<?php
// abstraction-provenance: {"artifact_sha256": "3d4fd5478bf2cb3e62c3268638e94550e107d4ea0caea8b61f1430fa56818e2a", "source_sha256": "5b19bba778485b72894d3e7b04adf4782d842ad89c9cb89bd33639183c7b6075", "target_language": "php"}
// tavily_search.py — portiert nach php
// Quelle: python, OpenClaw@gateway1:skills/tavily/scripts/tavily_search.py
// auch in: OpenClaw@gateway2:skills/tavily/scripts/tavily_search.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py
/**
 * Tavily AI Search - Optimized search for LLMs and AI applications.
 */

function search(
    string $query,
    ?string $api_key,
    string $search_depth = "basic",
    string $topic = "general",
    int $max_results = 5,
    bool $include_answer = true,
    bool $include_raw_content = false,
    bool $include_images = false,
    ?array $include_domains = null,
    ?array $exclude_domains = null
): array {
    if (!$api_key) {
        return [
            "error" => "Tavily API key required. Get one at https://tavily.com",
            "setup_instructions" => "Set TAVILY_API_KEY environment variable or pass --api-key",
        ];
    }

    try {
        // Build search parameters.
        $searchParams = [
            "api_key" => $api_key,
            "query" => $query,
            "search_depth" => $search_depth,
            "topic" => $topic,
            "max_results" => $max_results,
            "include_answer" => $include_answer,
            "include_raw_content" => $include_raw_content,
            "include_images" => $include_images,
        ];

        if ($include_domains) {
            $searchParams["include_domains"] = $include_domains;
        }
        if ($exclude_domains) {
            $searchParams["exclude_domains"] = $exclude_domains;
        }

        $requestBody = json_encode($searchParams);
        if ($requestBody === false) {
            throw new RuntimeException("Unable to encode request as JSON.");
        }

        $context = stream_context_create([
            "http" => [
                "method" => "POST",
                "header" => "Content-Type: application/json\r\nAccept: application/json\r\n",
                "content" => $requestBody,
                "timeout" => 30,
                "ignore_errors" => true,
            ],
        ]);

        $responseBody = @file_get_contents(
            "https://api.tavily.com/search",
            false,
            $context
        );

        if ($responseBody === false) {
            $lastError = error_get_last();
            throw new RuntimeException(
                $lastError["message"] ?? "Unable to connect to the Tavily API."
            );
        }

        $response = json_decode($responseBody, true);
        if (!is_array($response)) {
            throw new RuntimeException("Invalid JSON response from the Tavily API.");
        }

        $statusCode = 0;
        foreach ($http_response_header ?? [] as $header) {
            if (preg_match('/^HTTP\/\S+\s+(\d+)/', $header, $matches)) {
                $statusCode = (int) $matches[1];
            }
        }

        if ($statusCode < 200 || $statusCode >= 300) {
            $message = $response["detail"]
                ?? $response["message"]
                ?? $response["error"]
                ?? "Tavily API request failed with HTTP status {$statusCode}.";
            if (is_array($message)) {
                $message = json_encode($message);
            }
            throw new RuntimeException((string) $message);
        }

        return [
            "success" => true,
            "query" => $query,
            "answer" => $response["answer"] ?? null,
            "results" => $response["results"] ?? [],
            "images" => $response["images"] ?? [],
            "response_time" => $response["response_time"] ?? null,
            "usage" => $response["usage"] ?? [],
        ];
    } catch (Throwable $e) {
        return [
            "error" => $e->getMessage(),
            "query" => $query,
        ];
    }
}

function printUsage(string $program): void
{
    $examples = <<<TEXT

Examples:
  # Basic search
  {$program} "What is quantum computing?"

  # Advanced search with more results
  {$program} "Climate change solutions" --depth advanced --max-results 10

  # News-focused search
  {$program} "AI developments" --topic news

  # Domain filtering
  {$program} "Python tutorials" --include-domains python.org --exclude-domains w3schools.com

  # Include images in results
  {$program} "Eiffel Tower" --images

Environment Variables:
  TAVILY_API_KEY    Your Tavily API key (get one at https://tavily.com)
TEXT;

    echo "Tavily AI Search - Optimized search for LLMs\n\n";
    echo "Usage: {$program} [options] query\n\n";
    echo "Options:\n";
    echo "  --api-key KEY          Tavily API key (or set TAVILY_API_KEY env var)\n";
    echo "  --depth DEPTH          Search depth: basic or advanced (default: basic)\n";
    echo "  --topic TOPIC          Search topic: general or news (default: general)\n";
    echo "  --max-results NUMBER   Maximum number of results (1-10; default: 5)\n";
    echo "  --no-answer            Exclude AI-generated answer summary\n";
    echo "  --raw-content          Include raw HTML content of sources\n";
    echo "  --images               Include relevant images in results\n";
    echo "  --include-domains ...  List of domains to specifically include\n";
    echo "  --exclude-domains ...  List of domains to exclude\n";
    echo "  --json                 Output raw JSON response\n";
    echo "  -h, --help             Show this help message\n";
    echo $examples . "\n";
}

function argumentError(string $message, string $program): never
{
    fwrite(STDERR, "{$program}: error: {$message}\n");
    fwrite(STDERR, "Usage: {$program} [options] query\n");
    exit(2);
}

function parseArguments(array $argv): array
{
    $program = $argv[0] ?? "tavily_search.php";
    $args = array_slice($argv, 1);
    $options = [
        "api_key" => null,
        "depth" => "basic",
        "topic" => "general",
        "max_results" => 5,
        "no_answer" => false,
        "raw_content" => false,
        "images" => false,
        "include_domains" => null,
        "exclude_domains" => null,
        "json" => false,
    ];
    $positionals = [];
    $optionsEnded = false;

    for ($i = 0; $i < count($args); $i++) {
        $arg = $args[$i];

        if ($optionsEnded) {
            $positionals[] = $arg;
            continue;
        }

        if ($arg === "--") {
            $optionsEnded = true;
            continue;
        }

        if ($arg === "-h" || $arg === "--help") {
            printUsage($program);
            exit(0);
        }

        if ($arg === "--no-answer") {
            $options["no_answer"] = true;
            continue;
        }
        if ($arg === "--raw-content") {
            $options["raw_content"] = true;
            continue;
        }
        if ($arg === "--images") {
            $options["images"] = true;
            continue;
        }
        if ($arg === "--json") {
            $options["json"] = true;
            continue;
        }

        $name = $arg;
        $inlineValue = null;
        $hasInlineValue = false;
        if (str_starts_with($arg, "--") && str_contains($arg, "=")) {
            [$name, $inlineValue] = explode("=", $arg, 2);
            $hasInlineValue = true;
        }

        if (in_array($name, ["--api-key", "--depth", "--topic", "--max-results"], true)) {
            if ($hasInlineValue) {
                $value = $inlineValue;
            } else {
                if (!isset($args[$i + 1]) || str_starts_with($args[$i + 1], "--")) {
                    argumentError("argument {$name}: expected one argument", $program);
                }
                $value = $args[++$i];
            }

            switch ($name) {
                case "--api-key":
                    $options["api_key"] = $value;
                    break;
                case "--depth":
                    if (!in_array($value, ["basic", "advanced"], true)) {
                        argumentError(
                            "argument --depth: invalid choice: '{$value}' (choose from 'basic', 'advanced')",
                            $program
                        );
                    }
                    $options["depth"] = $value;
                    break;
                case "--topic":
                    if (!in_array($value, ["general", "news"], true)) {
                        argumentError(
                            "argument --topic: invalid choice: '{$value}' (choose from 'general', 'news')",
                            $program
                        );
                    }
                    $options["topic"] = $value;
                    break;
                case "--max-results":
                    if (!preg_match('/^[+-]?\d+$/', $value)) {
                        argumentError(
                            "argument --max-results: invalid int value: '{$value}'",
                            $program
                        );
                    }
                    $options["max_results"] = (int) $value;
                    break;
            }
            continue;
        }

        if ($name === "--include-domains" || $name === "--exclude-domains") {
            $domains = [];
            if ($hasInlineValue) {
                $domains[] = $inlineValue;
            } else {
                while (isset($args[$i + 1]) && !str_starts_with($args[$i + 1], "-")) {
                    $domains[] = $args[++$i];
                }
            }

            if (!$domains) {
                argumentError("argument {$name}: expected at least one argument", $program);
            }
            $key = $name === "--include-domains" ? "include_domains" : "exclude_domains";
            $options[$key] = $domains;
            continue;
        }

        if (str_starts_with($arg, "-")) {
            argumentError("unrecognized arguments: {$arg}", $program);
        }

        $positionals[] = $arg;
    }

    if (count($positionals) !== 1) {
        if (count($positionals) === 0) {
            argumentError("the following arguments are required: query", $program);
        }
        argumentError("unrecognized arguments: " . implode(" ", array_slice($positionals, 1)), $program);
    }

    return [$program, $positionals[0], $options];
}

function main(): void
{
    [$program, $query, $args] = parseArguments($GLOBALS["argv"] ?? []);

    // Get the API key from arguments or the environment.
    $environmentKey = getenv("TAVILY_API_KEY");
    $apiKey = $args["api_key"] ?: ($environmentKey !== false ? $environmentKey : null);

    $result = search(
        query: $query,
        api_key: $apiKey,
        search_depth: $args["depth"],
        topic: $args["topic"],
        max_results: $args["max_results"],
        include_answer: !$args["no_answer"],
        include_raw_content: $args["raw_content"],
        include_images: $args["images"],
        include_domains: $args["include_domains"],
        exclude_domains: $args["exclude_domains"]
    );

    if ($args["json"]) {
        echo json_encode($result, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES) . "\n";
        return;
    }

    if (array_key_exists("error", $result)) {
        fwrite(STDERR, "Error: {$result['error']}\n");
        if (isset($result["install_command"])) {
            fwrite(STDERR, "\nTo install: {$result['install_command']}\n");
        }
        if (isset($result["setup_instructions"])) {
            fwrite(STDERR, "\nSetup: {$result['setup_instructions']}\n");
        }
        exit(1);
    }

    $responseTime = $result["response_time"] ?? "N/A";
    $credits = $result["usage"]["credits"] ?? "N/A";

    echo "Query: {$result['query']}\n";
    echo "Response time: {$responseTime}s\n";
    echo "Credits used: {$credits}\n\n";

    if (!empty($result["answer"])) {
        echo "=== AI ANSWER ===\n";
        echo $result["answer"] . "\n\n";
    }

    if (!empty($result["results"])) {
        echo "=== RESULTS ===\n";
        foreach ($result["results"] as $index => $item) {
            $title = $item["title"] ?? "No title";
            $url = $item["url"] ?? "N/A";
            $score = $item["score"] ?? "N/A";

            echo "\n" . ($index + 1) . ". {$title}\n";
            echo "   URL: {$url}\n";
            echo "   Score: " . (is_numeric($score) ? number_format((float) $score, 3, ".", "") : $score) . "\n";

            if (!empty($item["content"])) {
                $content = $item["content"];
                if (strlen($content) > 200) {
                    $content = substr($content, 0, 200) . "...";
                }
                echo "   {$content}\n";
            }
        }
    }

    if (!empty($result["images"])) {
        echo "\n=== IMAGES (" . count($result["images"]) . ") ===\n";
        foreach (array_slice($result["images"], 0, 5) as $imageUrl) {
            echo "   {$imageUrl}\n";
        }
    }
}

main();
