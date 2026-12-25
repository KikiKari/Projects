#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "c4e201dabfb4a162a0def9e4172fa18a789d34b2dafc673b8d72323c82d15519", "source_sha256": "fa9702cab516ee001c6aed000a02fb03a668ab1c12ea14c1aa138a197804ee10", "target_language": "ruby"}
# validate_tool_output.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway1:skills/json-utils/scripts/validate_tool_output.py
# auch in: OpenClaw@gateway2:skills/json-utils/scripts/validate_tool_output.py
# Erzeugt: 2026-12-25 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

# Validiert Tool-Outputs gegen ein Schema.
# Für OpenClaw Tool-Call-Validierung.

require 'json'
require 'optparse'
require 'pathname'

begin
  require_relative 'json_processor'
rescue LoadError
  warn "Error: json_processor not found"
  exit 1
end

# Erstellt ein dynamisches Modell aus einem JSON-Schema.
def create_dynamic_model(schema)
  properties = schema['properties'] || {}
  required = schema['required'] || []

  Class.new do
    define_singleton_method(:schema) { schema }

    properties.each_key do |field_name|
      attr_reader field_name.to_sym
    end

    define_method(:initialize) do |attributes = {}|
      properties.each_key do |field_name|
        key = field_name.to_sym
        value = attributes.key?(key) ? attributes[key] : attributes[field_name]
        instance_variable_set("@#{field_name}", value)
      end
    end

    define_method(:model_dump) do
      properties.each_key.with_object({}) do |field_name, hash|
        hash[field_name] = instance_variable_get("@#{field_name}")
      end
    end
  end
end

def main
  options = {
    file: false,
    repair: true,
    strict: false
  }

  parser = OptionParser.new do |opts|
    opts.banner = "Usage: validate_tool_output.rb [options] json_input"
    opts.on("-s", "--schema SCHEMA", "JSON schema file") { |v| options[:schema] = v }
    opts.on("-f", "--file", "Input is a file") { options[:file] = true }
    opts.on("-r", "--repair", "Repair input (default: true)") { options[:repair] = true }
    opts.on("--strict", "Strict validation") { options[:strict] = true }
    opts.on("-h", "--help", "Show this help") do
      puts opts
      exit
    end
  end

  begin
    parser.parse!
  rescue OptionParser::ParseError => e
    warn e.message
    exit 1
  end

  unless options[:schema]
    warn "Error: --schema is required"
    exit 1
  end

  json_input = ARGV[0]
  unless json_input
    warn "Error: json_input is required"
    exit 1
  end

  # Lade Schema
  begin
    schema = JSON.parse(Pathname.new(options[:schema]).read)
  rescue => e
    warn "Error loading schema: #{e}"
    exit 1
  end

  # Lade Input
  begin
    raw_input = if options[:file]
                  Pathname.new(json_input).read
                else
                  json_input
                end
  rescue => e
    warn "Error loading input: #{e}"
    exit 1
  end

  # Erstelle dynamisches Modell und validiere
  begin
    model_class = create_dynamic_model(schema)
    result = parse_and_validate(raw_input, model_class, repair: options[:repair], strict: options[:strict])
    puts JSON.pretty_generate(result.model_dump)
  rescue JSONValidationError => e
    warn "Validation error: #{e}"
    exit 1
  end
end

main if __FILE__ == $PROGRAM_NAME
