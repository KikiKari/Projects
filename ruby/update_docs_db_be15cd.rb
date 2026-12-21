#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "f1508124bb3a6807ad435467ec317755ff729092b8e65d9db5bfa817463dcd7d", "source_sha256": "be15cd76b4061ca27fcb2bd887b2f5b61a487b9a9289549a5015cc720adf6e9e", "target_language": "ruby"}
# update_docs_db.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway2:scripts/update_docs_db.py
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

require 'csv'
require 'digest'
require 'find'
require 'json'
require 'pathname'
require 'sqlite3'

WORKSPACE = Pathname.new('/workspace')
DB_PATH = WORKSPACE / 'db' / 'docs.db'
IGNORED_PARTS = %w[node_modules .git backups].freeze


def iter_docs
  return enum_for(:iter_docs) unless block_given?

  Find.find(WORKSPACE.to_s) do |file|
    next unless file.end_with?('.md')
    next if File.symlink?(file) || !File.file?(file)

    relative_path = Pathname.new(file).relative_path_from(WORKSPACE)
    next if (relative_path.each_filename.to_a & IGNORED_PARTS).any?

    yield Pathname.new(file)
  end
end


def file_hash(path)
  digest = Digest::MD5.new
  File.open(path, 'rb') do |file|
    while (chunk = file.read(8192))
      digest.update(chunk)
    end
  end
  digest.hexdigest
end


def word_count(path)
  begin
    text = File.binread(path).force_encoding(Encoding::UTF_8).scrub
    whitespace = /[\p{Space}\u001c-\u001f]+/
    words = text.split(whitespace)
    words.length
  rescue StandardError
    0
  end
end


def build_rows
  indexed = Time.now.to_f
  rows = []

  iter_docs.each do |md_file|
    rows << {
      'path' => md_file.relative_path_from(WORKSPACE).to_s,
      'content_hash' => file_hash(md_file),
      'last_indexed' => indexed,
      'word_count' => word_count(md_file)
    }
  end

  rows
end


def ensure_schema(conn)
  conn.execute(<<~SQL)
    CREATE TABLE IF NOT EXISTS documents (
      path TEXT PRIMARY KEY,
      content_hash TEXT,
      last_indexed REAL,
      word_count INTEGER
    )
  SQL

  conn.execute(<<~SQL)
    CREATE TABLE IF NOT EXISTS tags (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      path TEXT,
      tag TEXT
    )
  SQL
end


def update_database(rows)
  conn = SQLite3::Database.new(DB_PATH.to_s)
  begin
    ensure_schema(conn)
    conn.transaction do
      conn.execute('DELETE FROM documents')
      rows.each do |row|
        conn.execute(
          'INSERT INTO documents (path, content_hash, last_indexed, word_count) VALUES (?, ?, ?, ?)',
          [row['path'], row['content_hash'], row['last_indexed'], row['word_count']]
        )
      end
    end
  ensure
    conn.close
  end
end


def export_table(table)
  conn = SQLite3::Database.new(DB_PATH.to_s)
  begin
    result = conn.execute2("SELECT * FROM #{table}")
    columns = result.shift || []
    rows = result

    data = rows.map do |row|
      columns.each_with_index.each_with_object({}) do |(column, index), hash|
        hash[column] = row[index]
      end
    end

    json_path = WORKSPACE / "db_#{table}.json"
    csv_path = WORKSPACE / "db_#{table}.csv"
    File.write(json_path, JSON.pretty_generate(data, ascii_only: true))

    CSV.open(csv_path, 'w', row_sep: "\r\n") do |writer|
      if rows.any?
        writer << columns
        rows.each { |row| writer << row }
      else
        writer << []
      end
    end
  ensure
    conn.close
  end
end


def main
  puts '=' * 60
  puts 'DOCS.DB UPDATER'
  puts '=' * 60
  rows = build_rows
  puts "Gefunden: #{rows.length} Dokumente"
  update_database(rows)
  puts "✅ #{rows.length} Dokumente in docs.db aktualisiert"
  export_table('documents')
  export_table('tags')
  puts '✅ Exporte aktualisiert'
  puts "\n" + '=' * 60
  puts 'DOCS.DB AKTUALISIERT'
  puts '=' * 60
end


main if $PROGRAM_NAME == __FILE__
