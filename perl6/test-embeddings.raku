#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "7ad404e70232ed28b25cde7549c884341a3f8681eb436347f4e7e922283e2cd6", "source_sha256": "28ad3a35010164ac39fa0365d55c13b161321427a1a3be5a36fa3f7c01805c2b", "target_language": "perl6"}
# test-embeddings.sh — portiert nach perl6
# Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-embeddings.sh
# auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-embeddings.sh
# auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-embeddings.sh
# auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-embeddings.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

use JSON::Fast;

# Set strict mode equivalent
sub MAIN() {
    # Check for required environment variable
    my $PERPLEXITY_API_KEY = %*ENV<PERPLEXITY_API_KEY> // die "PERPLEXITY_API_KEY is required";
    
    # Define output file path
    my $TMPDIR = %*ENV<TMPDIR> // '/tmp';
    my $out = "$TMPDIR/perplexity-embeddings-test.json";
    
    # Create payload data
    my $input = [
        "Scientists explore the universe driven by curiosity.",
        "Curiosity compels us to seek explanations, not just observations.",
        "Historical discoveries began with curious questions.",
        "The pursuit of knowledge distinguishes human curiosity from mere stimulus response.",
        "Philosophy examines the nature of curiosity."
    ];
    
    my $payload_data = {
        input => $input,
        model => "pplx-embed-v1-4b"
    };
    
    my $payload = to-json($payload_data);
    
    # Make HTTP request
    my $proc = run('curl', '-sS', '-o', $out, '-w', '%{http_code}',
                   '-X', 'POST', 'https://api.perplexity.ai/v1/embeddings',
                   '-H', "Authorization: Bearer $PERPLEXITY_API_KEY",
                   '-H', 'Content-Type: application/json',
                   '-d', $payload,
                   :out);
    
    my $code = $proc.out.slurp-rest.chomp;
    
    say "embeddings_http=$code";
    
    # Process and display results
    if $code eq '200' {
        my $json_content = slurp($out);
        my $data = from-json($json_content);
        
        my $result = {
            keys => $data.keys.sort,
            model => $data<model> // Nil,
            item_count => ($data<data> // []).elems,
            first_dim => ((($data<data> // [])[0]<embedding> // [])).elems,
            error => $data<error> // Nil
        };
        
        say to-json($result, :pretty);
    } else {
        # Handle error case by creating minimal output
        my $result = {
            keys => [],
            model => Nil,
            item_count => 0,
            first_dim => 0,
            error => "HTTP Error: $code"
        };
        
        say to-json($result, :pretty);
    }
}
