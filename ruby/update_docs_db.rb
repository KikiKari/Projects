#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "2338cc9cb1a31cce4f8f71d13331162c46714440bac1b008c30f370838ec632f", "source_sha256": "4f1a200d00a9dbd2b5a27f5f10302d5ebe3400d1f678d6b707c20e14d270c616", "target_language": "ruby"}
# update_docs_db.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway1:scripts/update_docs_db.py
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

# Scannt alle vorhandenen Dokumentationen und aktualisiert docs.db

require 'sqlite3'
require 'pathname'
require 'json'
require 'csv'
require 'time'

WORKSPACE = Pathname.new('/home/openclaw/.openclaw/workspace')
DB_PATH = WORKSPACE / 'db' / 'docs.db'

def scan_documentations
  docs = []

  # Hauptverzeichnis
  Dir.glob((WORKSPACE / '*.md').to_s).each do |md_file|
    next unless File.file?(md_file) && !File.symlink?(md_file)

    docs << {
      'name' => File.basename(md_file),
      'path' => '/',
      'category' => 'main',
      'description' => get_description(md_file),
      'type' => 'doc',
      'has_symlink' => false,
      'symlink_path' => nil,
      'last_update' => get_mtime(md_file)
    }
  end

  # WebSearch Verzeichnis
  websearch_dir = WORKSPACE / 'websearch'
  if websearch_dir.exist?
    Dir.glob((websearch_dir / '*.md').to_s).each do |md_file|
      docs << {
        'name' => File.basename(md_file),
        'path' => 'websearch/',
        'category' => 'websearch',
        'description' => get_description(md_file),
        'type' => File.basename(md_file).include?('GUIDE') ? 'guide' : 'config',
        'has_symlink' => true,
        'symlink_path' => "websearch/#{File.basename(md_file)}",
        'last_update' => get_mtime(md_file)
      }
    end
  end

  # MCP Verzeichnis
  mcp_dir = WORKSPACE / 'mcp'
  if mcp_dir.exist?
    Dir.glob((mcp_dir / '*.md').to_s).each do |md_file|
      is_symlink = File.symlink?(md_file)
      docs << {
        'name' => File.basename(md_file),
        'path' => 'mcp/',
        'category' => 'mcp',
        'description' => get_description(md_file),
        'type' => is_symlink ? 'symlink' : 'guide',
        'has_symlink' => is_symlink,
        'symlink_path' => is_symlink ? File.readlink(md_file) : nil,
        'last_update' => get_mtime(md_file)
      }
    end
  end

  # Docs-Unterverzeichnisse
  docs_dir = WORKSPACE / 'docs'
  if docs_dir.exist?
    docs_dir.each_child do |subdir|
      next unless subdir.directory?

      Dir.glob((subdir / '*.md').to_s).each do |md_file|
        docs << {
          'name' => File.basename(md_file),
          'path' => "docs/#{subdir.basename}/",
          'category' => subdir.basename.to_s,
          'description' => get_description(md_file),
          'type' => 'doc',
          'has_symlink' => false,
          'symlink_path' => nil,
          'last_update' => get_mtime(md_file)
        }
      end
    end
  end

  # Cluster, Memory, Reports, Skills
  %w[cluster memory reports skills].each do |category|
    cat_dir = WORKSPACE / category
    next unless cat_dir.exist?

    Dir.glob((cat_dir / '*.md').to_s).each do |md_file|
      docs << {
        'name' => File.basename(md_file),
        'path' => "#{category}/",
        'category' => category,
        'description' => get_description(md_file),
        'type' => 'doc',
        'has_symlink' => false,
        'symlink_path' => nil,
        'last_update' => get_mtime(md_file)
      }
    end
  end

  docs
end

def get_description(md_file)
  # Extrahiert erste Zeile als Beschreibung
  begin
    first_line = File.open(md_file, 'r', &:gets).to_s.strip
    if first_line.start_with?('#')
      first_line.sub(/\A#+/, '').strip
    else
      first_line.length > 50 ? "#{first_line[0, 50]}..." : first_line
    end
  rescue StandardError
    'Dokumentation'
  end
end

def get_mtime(md_file)
  # Gibt letzte Änderung zurück
  begin
    File.mtime(md_file).strftime('%Y-%m-%d')
  rescue StandardError
    '2026-04-18'
  end
end

def update_database(docs)
  # Aktualisiert docs.db mit allen gefundenen Dokumenten
  conn = SQLite3::Database.new(DB_PATH.to_s)

  begin
    conn.execute("DELETE FROM documents WHERE category != 'config'")

    # Füge neue ein
    inserted = 0
    docs.each do |doc|
      conn.execute(
        <<~SQL,
          INSERT INTO documents
          (name, path, category, description, type, has_symlink, symlink_path, last_update)
          VALUES (?,?,?,?,?,?,?,?)
        SQL
        [
          doc['name'],
          doc['path'],
          doc['category'],
          doc['description'],
          doc['type'],
          doc['has_symlink'] ? 1 : 0,
          doc['symlink_path'],
          doc['last_update']
        ]
      )
      inserted += 1
    end

    conn.commit
    inserted
  ensure
    conn.close
  end
end

def export_all
  # Erstellt alle Exporte
  conn = SQLite3::Database.new(DB_PATH.to_s)

  begin
    %w[documents skills symlinks].each do |table|
      result = conn.execute2("SELECT * FROM #{table}")
      columns = result.shift
      rows = result

      data = rows.map { |row| columns.zip(row).to_h }
      json_path = WORKSPACE / "db_#{table}.json"
      File.open(json_path.to_s, 'w') do |file|
        file.write(JSON.pretty_generate(data))
      end
      puts "✅ #{json_path}"

      csv_path = WORKSPACE / "db_#{table}.csv"
      CSV.open(csv_path.to_s, 'w', row_sep: "\n") do |csv|
        csv << columns
        rows.each { |row| csv << row }
      end
      puts "✅ #{csv_path}"
    end
  ensure
    conn.close
  end
end

def main
  puts '=' * 60
  puts 'DOCS.DB UPDATER'
  puts '=' * 60

  puts "\n--- Scanne Dokumentationen ---"
  docs = scan_documentations
  puts "Gefunden: #{docs.length} Dokumente"

  puts "\n--- Aktualisiere docs.db ---"
  inserted = update_database(docs)
  puts "✅ #{inserted} Dokumente in docs.db aktualisiert"

  puts "\n--- Erstelle Exporte ---"
  export_all

  puts "\n" + '=' * 60
  puts 'DOCS.DB AKTUALISIERT'
  puts '=' * 60
end

main if $PROGRAM_NAME == __FILE__
