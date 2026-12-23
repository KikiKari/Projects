#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "51b7b3065a7a45c786684e733c7966739eb8d4468ecd03e4692e3bcbd255e728", "source_sha256": "5b19bba778485b72894d3e7b04adf4782d842ad89c9cb89bd33639183c7b6075", "target_language": "perl5"}
# tavily_search.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway1:skills/tavily/scripts/tavily_search.py
# auch in: OpenClaw@gateway2:skills/tavily/scripts/tavily_search.py
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use HTTP::Tiny;
use JSON::PP;
use Scalar::Util qw(looks_like_number);
use File::Basename qw(basename);

sub search {
    my (
        $query,
        $api_key,
        $search_depth,
        $topic,
        $max_results,
        $include_answer,
        $include_raw_content,
        $include_images,
        $include_domains,
        $exclude_domains,
    ) = @_;

    $search_depth       = 'basic'   unless defined $search_depth;
    $topic              = 'general' unless defined $topic;
    $max_results        = 5         unless defined $max_results;
    $include_answer     = 1         unless defined $include_answer;
    $include_raw_content = 0        unless defined $include_raw_content;
    $include_images     = 0         unless defined $include_images;

    unless (defined $api_key && length $api_key) {
        return {
            error              => 'Tavily API key required. Get one at https://tavily.com',
            setup_instructions => 'Set TAVILY_API_KEY environment variable or pass --api-key',
        };
    }

    my $params = {
        api_key             => $api_key,
        query               => $query,
        search_depth        => $search_depth,
        topic               => $topic,
        max_results         => $max_results,
        include_answer      => $include_answer ? JSON::PP::true : JSON::PP::false,
        include_raw_content => $include_raw_content ? JSON::PP::true : JSON::PP::false,
        include_images      => $include_images ? JSON::PP::true : JSON::PP::false,
    };

    $params->{include_domains} = $include_domains
        if defined $include_domains && @$include_domains;
    $params->{exclude_domains} = $exclude_domains
        if defined $exclude_domains && @$exclude_domains;

    my $json = JSON::PP->new->utf8;
    my $http = HTTP::Tiny->new(
        agent   => 'tavily-search-perl/1.0',
        timeout => 60,
    );

    my $response;
    eval {
        $response = $http->post(
            'https://api.tavily.com/search',
            {
                headers => { 'content-type' => 'application/json' },
                content => $json->encode($params),
            },
        );
        1;
    } or do {
        my $error = $@ || 'Unknown error';
        chomp $error;
        return { error => $error, query => $query };
    };

    unless ($response->{success}) {
        my $message = $response->{content} // $response->{reason} // 'Request failed';
        eval {
            my $decoded_error = $json->decode($message);
            if (ref($decoded_error) eq 'HASH') {
                $message = $decoded_error->{detail}
                    // $decoded_error->{error}
                    // $decoded_error->{message}
                    // $message;
            }
            1;
        };
        return {
            error => "HTTP $response->{status}: $message",
            query => $query,
        };
    }

    my $decoded;
    eval {
        $decoded = $json->decode($response->{content});
        1;
    } or do {
        my $error = $@ || 'Invalid JSON response';
        chomp $error;
        return { error => $error, query => $query };
    };

    unless (ref($decoded) eq 'HASH') {
        return { error => 'Unexpected response from Tavily API', query => $query };
    }

    return {
        success       => JSON::PP::true,
        query         => $query,
        answer        => $decoded->{answer},
        results       => $decoded->{results} // [],
        images        => $decoded->{images} // [],
        response_time => $decoded->{response_time},
        usage         => $decoded->{usage} // {},
    };
}

sub usage_text {
    my ($program) = @_;
    return <<"USAGE";
usage: $program [--api-key API_KEY] [--depth {basic,advanced}]
                [--topic {general,news}] [--max-results MAX_RESULTS]
                [--no-answer] [--raw-content] [--images]
                [--include-domains DOMAIN [DOMAIN ...]]
                [--exclude-domains DOMAIN [DOMAIN ...]] [--json]
                query

Tavily AI Search - Optimized search for LLMs

Examples:
  # Basic search
  $program "What is quantum computing?"

  # Advanced search with more results
  $program "Climate change solutions" --depth advanced --max-results 10

  # News-focused search
  $program "AI developments" --topic news

  # Domain filtering
  $program "Python tutorials" --include-domains python.org --exclude-domains w3schools.com

  # Include images in results
  $program "Eiffel Tower" --images

Environment Variables:
  TAVILY_API_KEY    Your Tavily API key (get one at https://tavily.com)
USAGE
}

sub parse_arguments {
    my (@argv) = @_;

    my %args = (
        depth       => 'basic',
        topic       => 'general',
        max_results => 5,
        no_answer   => 0,
        raw_content => 0,
        images      => 0,
        json        => 0,
    );
    my @positional;

    while (@argv) {
        my $arg = shift @argv;

        if ($arg eq '--') {
            push @positional, @argv;
            last;
        }
        if ($arg eq '--help' || $arg eq '-h') {
            print usage_text(basename($0));
            exit 0;
        }

        my ($option, $inline_value) = split(/=/, $arg, 2);
        my $has_inline = index($arg, '=') >= 0;

        if ($option eq '--no-answer' || $option eq '--raw-content'
            || $option eq '--images' || $option eq '--json') {
            die "option $option does not take a value\n" if $has_inline;
            my %map = (
                '--no-answer'   => 'no_answer',
                '--raw-content' => 'raw_content',
                '--images'      => 'images',
                '--json'        => 'json',
            );
            $args{$map{$option}} = 1;
            next;
        }

        if ($option eq '--include-domains' || $option eq '--exclude-domains') {
            my @domains;
            if ($has_inline) {
                push @domains, $inline_value;
            } else {
                while (@argv && $argv[0] !~ /^--/) {
                    push @domains, shift @argv;
                }
            }
            die "option $option requires at least one value\n" unless @domains;
            $args{$option eq '--include-domains' ? 'include_domains' : 'exclude_domains'} = \@domains;
            next;
        }

        if ($option eq '--api-key' || $option eq '--depth'
            || $option eq '--topic' || $option eq '--max-results') {
            my $value;
            if ($has_inline) {
                $value = $inline_value;
            } else {
                die "option $option requires a value\n" unless @argv;
                $value = shift @argv;
            }

            if ($option eq '--api-key') {
                $args{api_key} = $value;
            } elsif ($option eq '--depth') {
                die "invalid choice for --depth: '$value' (choose from 'basic', 'advanced')\n"
                    unless $value eq 'basic' || $value eq 'advanced';
                $args{depth} = $value;
            } elsif ($option eq '--topic') {
                die "invalid choice for --topic: '$value' (choose from 'general', 'news')\n"
                    unless $value eq 'general' || $value eq 'news';
                $args{topic} = $value;
            } else {
                die "argument --max-results: invalid int value: '$value'\n"
                    unless $value =~ /^[+-]?\d+$/;
                $args{max_results} = int($value);
            }
            next;
        }

        if ($arg =~ /^-/) {
            die "unrecognized arguments: $arg\n";
        }
        push @positional, $arg;
    }

    die "the following arguments are required: query\n" unless @positional;
    die "unrecognized arguments: " . join(' ', @positional[1 .. $#positional]) . "\n"
        if @positional > 1;

    $args{query} = $positional[0];
    return \%args;
}

sub main {
    my $args = eval { parse_arguments(@ARGV) };
    if (!$args) {
        my $error = $@ || "Invalid arguments\n";
        print STDERR usage_text(basename($0));
        print STDERR "$0: error: $error";
        exit 2;
    }

    my $api_key = (defined $args->{api_key} && length $args->{api_key})
        ? $args->{api_key}
        : $ENV{TAVILY_API_KEY};

    my $result = search(
        $args->{query},
        $api_key,
        $args->{depth},
        $args->{topic},
        $args->{max_results},
        !$args->{no_answer},
        $args->{raw_content},
        $args->{images},
        $args->{include_domains},
        $args->{exclude_domains},
    );

    if ($args->{json}) {
        print JSON::PP->new->utf8->pretty->canonical->encode($result);
        return;
    }

    if (exists $result->{error}) {
        print STDERR "Error: $result->{error}\n";
        print STDERR "\nTo install: $result->{install_command}\n"
            if exists $result->{install_command};
        print STDERR "\nSetup: $result->{setup_instructions}\n"
            if exists $result->{setup_instructions};
        exit 1;
    }

    my $response_time = defined $result->{response_time}
        ? $result->{response_time}
        : 'N/A';
    my $usage = ref($result->{usage}) eq 'HASH' ? $result->{usage} : {};
    my $credits = defined $usage->{credits} ? $usage->{credits} : 'N/A';

    print "Query: $result->{query}\n";
    print "Response time: ${response_time}s\n";
    print "Credits used: $credits\n\n";

    if ($result->{answer}) {
        print "=== AI ANSWER ===\n";
        print "$result->{answer}\n\n";
    }

    if (ref($result->{results}) eq 'ARRAY' && @{$result->{results}}) {
        print "=== RESULTS ===\n";
        my $index = 0;
        for my $item (@{$result->{results}}) {
            $index++;
            next unless ref($item) eq 'HASH';

            my $title = defined $item->{title} ? $item->{title} : 'No title';
            my $url = defined $item->{url} ? $item->{url} : 'N/A';
            my $score = defined $item->{score} ? $item->{score} : 'N/A';

            if (defined $item->{score} && looks_like_number($item->{score})) {
                $score = sprintf('%.3f', $item->{score});
            }

            print "\n$index. $title\n";
            print "   URL: $url\n";
            print "   Score: $score\n";

            if ($item->{content}) {
                my $content = $item->{content};
                if (length($content) > 200) {
                    $content = substr($content, 0, 200) . '...';
                }
                print "   $content\n";
            }
        }
    }

    if (ref($result->{images}) eq 'ARRAY' && @{$result->{images}}) {
        print "\n=== IMAGES (" . scalar(@{$result->{images}}) . ") ===\n";
        my $shown = 0;
        for my $image (@{$result->{images}}) {
            last if $shown >= 5;
            print "   $image\n";
            $shown++;
        }
    }
}

main() unless caller;
