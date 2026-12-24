#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "21f25a4fe953f4953b458552f1d2ae104d0e0fb486bb8217a54992141b5dfcf1", "source_sha256": "58a64ee7578033eb123e1e7e23612089630a0f786003006c76e9030db1751ffe", "target_language": "ruby"}
# index-erFv57XC.css — portiert nach ruby
# Quelle: css, Projects@Weather-Check:Weather-Check/assets/index-erFv57XC.css
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

# Liest die CSS-Datei als Syntaxbaum ein und schreibt sie strukturiert formatiert aus.
# Aufruf: ruby generate_css.rb AUSGABEDATEI [QUELLDATEI]

Node = Struct.new(:header, :children, :terminated)
Statement = Struct.new(:text, :terminated)

class CSSParser
  def initialize(source)
    @source = source
    @index = 0
  end

  def parse
    parse_sequence(false)
  end

  private

  def parse_sequence(in_block)
    nodes = []

    while @index < @source.length
      skip_whitespace
      break if @index >= @source.length

      if @source[@index] == "}"
        @index += 1
        break if in_block
        next
      end

      start = @index
      delimiter = scan_to_delimiter

      if delimiter == "{"
        header = @source[start...@index].strip
        @index += 1
        nodes << Node.new(header, parse_sequence(true), false)
      elsif delimiter == ";"
        text = @source[start...@index].strip
        @index += 1
        nodes << Statement.new(text, true) unless text.empty?
      elsif delimiter == "}"
        text = @source[start...@index].strip
        nodes << Statement.new(text, false) unless text.empty?
        @index += 1
        break if in_block
      else
        text = @source[start...@index].strip
        nodes << Statement.new(text, false) unless text.empty?
      end
    end

    nodes
  end

  def skip_whitespace
    @index += 1 while @index < @source.length && @source[@index].match?(/\s/)
  end

  def scan_to_delimiter
    quote = nil
    escaped = false
    paren_depth = 0
    bracket_depth = 0

    while @index < @source.length
      char = @source[@index]
      following = @source[@index + 1]

      if quote
        if escaped
          escaped = false
        elsif char == "\\"
          escaped = true
        elsif char == quote
          quote = nil
        end
        @index += 1
        next
      end

      if char == "/" && following == "*"
        close = @source.index("*/", @index + 2)
        @index = close ? close + 2 : @source.length
        next
      end

      if char == "'" || char == '"'
        quote = char
      elsif char == "("
        paren_depth += 1
      elsif char == ")"
        paren_depth -= 1 if paren_depth.positive?
      elsif char == "["
        bracket_depth += 1
      elsif char == "]"
        bracket_depth -= 1 if bracket_depth.positive?
      elsif paren_depth.zero? && bracket_depth.zero? &&
            (char == "{" || char == ";" || char == "}")
        return char
      end

      @index += 1
    end

    nil
  end
end

def render(nodes, depth = 0)
  indentation = "  " * depth

  nodes.map do |node|
    if node.is_a?(Node)
      body = render(node.children, depth + 1)
      if body.empty?
        "#{indentation}#{node.header} {}"
      else
        "#{indentation}#{node.header} {\n#{body}\n#{indentation}}"
      end
    else
      suffix = node.terminated ? ";" : ""
      "#{indentation}#{node.text}#{suffix}"
    end
  end.join("\n")
end

output_path = ARGV.fetch(0) do
  abort "Verwendung: ruby generate_css.rb AUSGABEDATEI [QUELLDATEI]"
end
source_path = ARGV[1] || "index-erFv57XC.css"

source = File.read(source_path, encoding: "UTF-8")
document = render(CSSParser.new(source).parse)
File.write(output_path, document + "\n", mode: "w", encoding: "UTF-8")
