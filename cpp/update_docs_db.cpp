// abstraction-provenance: {"artifact_sha256": "1e4dac94093d12953d3aa4d574aabb63d9708f6cc13a3ed1b2b2ada0980d33d8", "source_sha256": "4f1a200d00a9dbd2b5a27f5f10302d5ebe3400d1f678d6b707c20e14d270c616", "target_language": "cpp"}
// update_docs_db.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway1:scripts/update_docs_db.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

#include <sqlite3.h>

#include <algorithm>
#include <cmath>
#include <ctime>
#include <filesystem>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <limits>
#include <locale>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>

namespace fs = std::filesystem;

const fs::path WORKSPACE = "/home/openclaw/.openclaw/workspace";
const fs::path DB_PATH = WORKSPACE / "db" / "docs.db";

struct Document {
    std::string name;
    std::string path;
    std::string category;
    std::string description;
    std::string type;
    bool has_symlink;
    bool has_symlink_path;
    std::string symlink_path;
    std::string last_update;
};

struct SqlValue {
    int type;
    std::string text;
    sqlite3_int64 integer_value = 0;
    double real_value = 0.0;
};

std::string trim(const std::string& value) {
    std::size_t start = 0;
    while (start < value.size() &&
           std::isspace(static_cast<unsigned char>(value[start]))) {
        ++start;
    }

    std::size_t end = value.size();
    while (end > start &&
           std::isspace(static_cast<unsigned char>(value[end - 1]))) {
        --end;
    }

    return value.substr(start, end - start);
}

std::string truncate_utf8(const std::string& value, std::size_t max_chars) {
    std::size_t pos = 0;
    std::size_t chars = 0;

    while (pos < value.size() && chars < max_chars) {
        unsigned char c = static_cast<unsigned char>(value[pos]);
        std::size_t length = 1;
        if ((c & 0xE0) == 0xC0) {
            length = 2;
        } else if ((c & 0xF0) == 0xE0) {
            length = 3;
        } else if ((c & 0xF8) == 0xF0) {
            length = 4;
        }
        pos += std::min(length, value.size() - pos);
        ++chars;
    }

    return value.substr(0, pos);
}

std::string get_description(const fs::path& md_file) {
    try {
        std::ifstream input(md_file);
        if (!input) {
            return "Dokumentation";
        }

        std::string first_line;
        std::getline(input, first_line);
        first_line = trim(first_line);

        if (!first_line.empty() && first_line[0] == '#') {
            std::size_t first_non_hash = first_line.find_first_not_of('#');
            if (first_non_hash == std::string::npos) {
                return "";
            }
            return trim(first_line.substr(first_non_hash));
        }

        std::size_t char_count = 0;
        std::size_t pos = 0;
        while (pos < first_line.size() && char_count < 51) {
            unsigned char c = static_cast<unsigned char>(first_line[pos]);
            std::size_t length = 1;
            if ((c & 0xE0) == 0xC0) {
                length = 2;
            } else if ((c & 0xF0) == 0xE0) {
                length = 3;
            } else if ((c & 0xF8) == 0xF0) {
                length = 4;
            }
            pos += std::min(length, first_line.size() - pos);
            ++char_count;
        }

        if (char_count > 50) {
            return truncate_utf8(first_line, 50) + "...";
        }
        return first_line;
    } catch (...) {
        return "Dokumentation";
    }
}

std::string get_mtime(const fs::path& md_file) {
    try {
        auto file_time = fs::last_write_time(md_file);
        auto system_time = std::chrono::time_point_cast<std::chrono::system_clock::duration>(
            file_time - fs::file_time_type::clock::now() +
            std::chrono::system_clock::now());
        std::time_t timestamp = std::chrono::system_clock::to_time_t(system_time);
        std::tm local_time{};
#ifdef _WIN32
        localtime_s(&local_time, &timestamp);
#else
        localtime_r(&timestamp, &local_time);
#endif
        std::ostringstream output;
        output << std::put_time(&local_time, "%Y-%m-%d");
        return output.str();
    } catch (...) {
        return "2026-04-18";
    }
}

bool has_md_extension(const fs::path& file) {
    return file.extension() == ".md";
}

void add_document(std::vector<Document>& docs,
                  const fs::path& file,
                  const std::string& relative_path,
                  const std::string& category,
                  const std::string& type,
                  bool has_symlink,
                  bool has_symlink_path,
                  const std::string& symlink_path) {
    docs.push_back({
        file.filename().string(),
        relative_path,
        category,
        get_description(file),
        type,
        has_symlink,
        has_symlink_path,
        symlink_path,
        get_mtime(file)
    });
}

std::vector<Document> scan_documentations() {
    std::vector<Document> docs;

    // Hauptverzeichnis
    if (fs::exists(WORKSPACE)) {
        for (const auto& entry : fs::directory_iterator(WORKSPACE)) {
            const fs::path file = entry.path();
            if (has_md_extension(file) && fs::is_regular_file(file) &&
                !fs::is_symlink(file)) {
                add_document(docs, file, "/", "main", "doc", false, false, "");
            }
        }
    }

    // WebSearch Verzeichnis
    const fs::path websearch_dir = WORKSPACE / "websearch";
    if (fs::exists(websearch_dir)) {
        for (const auto& entry : fs::directory_iterator(websearch_dir)) {
            const fs::path file = entry.path();
            if (has_md_extension(file)) {
                const std::string name = file.filename().string();
                add_document(docs, file, "websearch/", "websearch",
                             name.find("GUIDE") != std::string::npos ? "guide" : "config",
                             true, true, "websearch/" + name);
            }
        }
    }

    // MCP Verzeichnis
    const fs::path mcp_dir = WORKSPACE / "mcp";
    if (fs::exists(mcp_dir)) {
        for (const auto& entry : fs::directory_iterator(mcp_dir)) {
            const fs::path file = entry.path();
            if (has_md_extension(file)) {
                const bool is_symlink = fs::is_symlink(file);
                std::string link_path;
                if (is_symlink) {
                    link_path = fs::read_symlink(file).string();
                }
                add_document(docs, file, "mcp/", "mcp",
                             is_symlink ? "symlink" : "guide",
                             is_symlink, is_symlink, link_path);
            }
        }
    }

    // Docs-Unterverzeichnisse
    const fs::path docs_dir = WORKSPACE / "docs";
    if (fs::exists(docs_dir)) {
        for (const auto& subdir : fs::directory_iterator(docs_dir)) {
            if (fs::is_directory(subdir.path())) {
                for (const auto& entry : fs::directory_iterator(subdir.path())) {
                    const fs::path file = entry.path();
                    if (has_md_extension(file)) {
                        const std::string name = subdir.path().filename().string();
                        add_document(docs, file, "docs/" + name + "/",
                                     name, "doc", false, false, "");
                    }
                }
            }
        }
    }

    // Cluster, Memory, Reports, Skills
    for (const std::string& category : {"cluster", "memory", "reports", "skills"}) {
        const fs::path category_dir = WORKSPACE / category;
        if (fs::exists(category_dir)) {
            for (const auto& entry : fs::directory_iterator(category_dir)) {
                const fs::path file = entry.path();
                if (has_md_extension(file)) {
                    add_document(docs, file, category + "/", category, "doc",
                                 false, false, "");
                }
            }
        }
    }

    return docs;
}

void check_sqlite(int result, sqlite3* db, const std::string& context) {
    if (result != SQLITE_OK) {
        throw std::runtime_error(context + ": " + sqlite3_errmsg(db));
    }
}

int update_database(const std::vector<Document>& docs) {
    sqlite3* db = nullptr;
    int result = sqlite3_open(DB_PATH.string().c_str(), &db);
    if (result != SQLITE_OK) {
        std::string message = db ? sqlite3_errmsg(db) : "Could not open database";
        if (db) {
            sqlite3_close(db);
        }
        throw std::runtime_error(message);
    }

    char* error_message = nullptr;
    result = sqlite3_exec(db, "DELETE FROM documents WHERE category != 'config'",
                          nullptr, nullptr, &error_message);
    if (result != SQLITE_OK) {
        std::string message = error_message ? error_message : sqlite3_errmsg(db);
        sqlite3_free(error_message);
        sqlite3_close(db);
        throw std::runtime_error(message);
    }

    const char* sql =
        "INSERT INTO documents "
        "(name, path, category, description, type, has_symlink, symlink_path, last_update) "
        "VALUES (?,?,?,?,?,?,?,?)";
    sqlite3_stmt* statement = nullptr;
    result = sqlite3_prepare_v2(db, sql, -1, &statement, nullptr);
    if (result != SQLITE_OK) {
        std::string message = sqlite3_errmsg(db);
        sqlite3_close(db);
        throw std::runtime_error(message);
    }

    int inserted = 0;
    for (const Document& doc : docs) {
        sqlite3_bind_text(statement, 1, doc.name.c_str(), -1, SQLITE_TRANSIENT);
        sqlite3_bind_text(statement, 2, doc.path.c_str(), -1, SQLITE_TRANSIENT);
        sqlite3_bind_text(statement, 3, doc.category.c_str(), -1, SQLITE_TRANSIENT);
        sqlite3_bind_text(statement, 4, doc.description.c_str(), -1, SQLITE_TRANSIENT);
        sqlite3_bind_text(statement, 5, doc.type.c_str(), -1, SQLITE_TRANSIENT);
        sqlite3_bind_int(statement, 6, doc.has_symlink ? 1 : 0);
        if (doc.has_symlink_path) {
            sqlite3_bind_text(statement, 7, doc.symlink_path.c_str(), -1, SQLITE_TRANSIENT);
        } else {
            sqlite3_bind_null(statement, 7);
        }
        sqlite3_bind_text(statement, 8, doc.last_update.c_str(), -1, SQLITE_TRANSIENT);

        result = sqlite3_step(statement);
        if (result != SQLITE_DONE) {
            std::string message = sqlite3_errmsg(db);
            sqlite3_finalize(statement);
            sqlite3_close(db);
            throw std::runtime_error(message);
        }
        sqlite3_reset(statement);
        sqlite3_clear_bindings(statement);
        ++inserted;
    }

    sqlite3_finalize(statement);
    result = sqlite3_exec(db, "COMMIT", nullptr, nullptr, nullptr);
    if (result != SQLITE_OK) {
        std::string message = sqlite3_errmsg(db);
        sqlite3_close(db);
        throw std::runtime_error(message);
    }
    sqlite3_close(db);
    return inserted;
}

std::string sqlite_text_value(sqlite3_stmt* statement, int column) {
    const int type = sqlite3_column_type(statement, column);
    if (type == SQLITE_NULL) {
        return "";
    }
    if (type == SQLITE_INTEGER) {
        return std::to_string(sqlite3_column_int64(statement, column));
    }
    if (type == SQLITE_FLOAT) {
        std::ostringstream output;
        output << std::setprecision(std::numeric_limits<double>::max_digits10)
               << sqlite3_column_double(statement, column);
        return output.str();
    }
    if (type == SQLITE_BLOB) {
        const auto* bytes = static_cast<const unsigned char*>(
            sqlite3_column_blob(statement, column));
        const int length = sqlite3_column_bytes(statement, column);
        std::ostringstream output;
        output << "b'";
        for (int i = 0; i < length; ++i) {
            unsigned char c = bytes[i];
            if (c == '\\' || c == '\'') {
                output << '\\' << static_cast<char>(c);
            } else if (c >= 32 && c < 127) {
                output << static_cast<char>(c);
            } else {
                output << "\\x" << std::hex << std::setw(2) << std::setfill('0')
                       << static_cast<int>(c) << std::dec;
            }
        }
        output << "'";
        return output.str();
    }

    const auto* text = reinterpret_cast<const char*>(
        sqlite3_column_text(statement, column));
    const int length = sqlite3_column_bytes(statement, column);
    return std::string(text ? text : "", length);
}

void append_unicode_escape(std::ostringstream& output, unsigned int codepoint) {
    auto append_unit = [&output](unsigned int unit) {
        output << "\\u" << std::hex << std::setw(4) << std::setfill('0')
               << std::nouppercase << unit << std::dec;
    };

    if (codepoint <= 0xFFFF) {
        append_unit(codepoint);
    } else {
        codepoint -= 0x10000;
        append_unit(0xD800 + (codepoint >> 10));
        append_unit(0xDC00 + (codepoint & 0x3FF));
    }
}

std::string json_escape(const std::string& value) {
    std::ostringstream output;
    output << '"';

    for (std::size_t i = 0; i < value.size();) {
        unsigned char c = static_cast<unsigned char>(value[i]);
        if (c == '"') {
            output << "\\\"";
            ++i;
        } else if (c == '\\') {
            output << "\\\\";
            ++i;
        } else if (c == '\b') {
            output << "\\b";
            ++i;
        } else if (c == '\f') {
            output << "\\f";
            ++i;
        } else if (c == '\n') {
            output << "\\n";
            ++i;
        } else if (c == '\r') {
            output << "\\r";
            ++i;
        } else if (c == '\t') {
            output << "\\t";
            ++i;
        } else if (c < 0x20) {
            append_unicode_escape(output, c);
            ++i;
        } else if (c < 0x80) {
            output << static_cast<char>(c);
            ++i;
        } else {
            unsigned int codepoint = 0;
            std::size_t length = 0;
            if ((c & 0xE0) == 0xC0) {
                codepoint = c & 0x1F;
                length = 2;
            } else if ((c & 0xF0) == 0xE0) {
                codepoint = c & 0x0F;
                length = 3;
            } else if ((c & 0xF8) == 0xF0) {
                codepoint = c & 0x07;
                length = 4;
            }

            bool valid = length > 0 && i + length <= value.size();
            if (valid) {
                for (std::size_t j = 1; j < length; ++j) {
                    unsigned char continuation = static_cast<unsigned char>(value[i + j]);
                    if ((continuation & 0xC0) != 0x80) {
                        valid = false;
                        break;
                    }
                    codepoint = (codepoint << 6) | (continuation & 0x3F);
                }
            }

            if (!valid) {
                append_unicode_escape(output, 0xFFFD);
                ++i;
            } else {
                append_unicode_escape(output, codepoint);
                i += length;
            }
        }
    }

    output << '"';
    return output.str();
}

void write_json_value(std::ostream& output, sqlite3_stmt* statement, int column) {
    const int type = sqlite3_column_type(statement, column);
    switch (type) {
        case SQLITE_NULL:
            output << "null";
            break;
        case SQLITE_INTEGER:
            output << sqlite3_column_int64(statement, column);
            break;
        case SQLITE_FLOAT: {
            double value = sqlite3_column_double(statement, column);
            if (std::isnan(value)) {
                output << "NaN";
            } else if (std::isinf(value)) {
                output << (value < 0 ? "-Infinity" : "Infinity");
            } else {
                output << std::setprecision(std::numeric_limits<double>::max_digits10)
                       << value;
            }
            break;
        }
        case SQLITE_BLOB:
            output << json_escape(sqlite_text_value(statement, column));
            break;
        default:
            output << json_escape(sqlite_text_value(statement, column));
            break;
    }
}

void write_csv_field(std::ostream& output, const std::string& value) {
    const bool quote = value.find_first_of(",\"\r\n") != std::string::npos;
    if (quote) {
        output << '"';
    }
    for (char c : value) {
        if (c == '"') {
            output << "\"\"";
        } else {
            output << c;
        }
    }
    if (quote) {
        output << '"';
    }
}

void export_all() {
    sqlite3* db = nullptr;
    int result = sqlite3_open(DB_PATH.string().c_str(), &db);
    if (result != SQLITE_OK) {
        std::string message = db ? sqlite3_errmsg(db) : "Could not open database";
        if (db) {
            sqlite3_close(db);
        }
        throw std::runtime_error(message);
    }

    const std::vector<std::string> tables = {"documents", "skills", "symlinks"};
    for (const std::string& table : tables) {
        const std::string sql = "SELECT * FROM " + table;
        sqlite3_stmt* statement = nullptr;
        result = sqlite3_prepare_v2(db, sql.c_str(), -1, &statement, nullptr);
        if (result != SQLITE_OK) {
            std::string message = sqlite3_errmsg(db);
            sqlite3_close(db);
            throw std::runtime_error(message);
        }

        const int column_count = sqlite3_column_count(statement);
        const fs::path json_path = WORKSPACE / ("db_" + table + ".json");
        std::ofstream json_output(json_path);
        if (!json_output) {
            sqlite3_finalize(statement);
            sqlite3_close(db);
            throw std::runtime_error("Could not write " + json_path.string());
        }

        json_output << "[";
        bool first_row = true;
        while ((result = sqlite3_step(statement)) == SQLITE_ROW) {
            if (first_row) {
                json_output << "\n";
                first_row = false;
            } else {
                json_output << ",\n";
            }

            json_output << "  {";
            for (int column = 0; column < column_count; ++column) {
                if (column > 0) {
                    json_output << ",";
                }
                json_output << "\n    "
                            << json_escape(sqlite3_column_name(statement, column))
                            << ": ";
                write_json_value(json_output, statement, column);
            }
            if (column_count > 0) {
                json_output << "\n  ";
            }
            json_output << "}";
        }
        if (result != SQLITE_DONE) {
            std::string message = sqlite3_errmsg(db);
            sqlite3_finalize(statement);
            sqlite3_close(db);
            throw std::runtime_error(message);
        }
        if (!first_row) {
            json_output << "\n";
        }
        json_output << "]\n";
        json_output.close();
        std::cout << "✅ " << json_path.string() << "\n";

        const fs::path csv_path = WORKSPACE / ("db_" + table + ".csv");
        std::ofstream csv_output(csv_path, std::ios::binary);
        if (!csv_output) {
            sqlite3_finalize(statement);
            sqlite3_close(db);
            throw std::runtime_error("Could not write " + csv_path.string());
        }

        for (int column = 0; column < column_count; ++column) {
            if (column > 0) {
                csv_output << ',';
            }
            write_csv_field(csv_output, sqlite3_column_name(statement, column));
        }
        csv_output << "\r\n";

        sqlite3_reset(statement);
        while ((result = sqlite3_step(statement)) == SQLITE_ROW) {
            for (int column = 0; column < column_count; ++column) {
                if (column > 0) {
                    csv_output << ',';
                }
                write_csv_field(csv_output, sqlite_text_value(statement, column));
            }
            csv_output << "\r\n";
        }
        if (result != SQLITE_DONE) {
            std::string message = sqlite3_errmsg(db);
            sqlite3_finalize(statement);
            sqlite3_close(db);
            throw std::runtime_error(message);
        }
        csv_output.close();
        std::cout << "✅ " << csv_path.string() << "\n";

        sqlite3_finalize(statement);
    }

    sqlite3_close(db);
}

void main_function() {
    std::cout << std::string(60, '=') << "\n";
    std::cout << "DOCS.DB UPDATER\n";
    std::cout << std::string(60, '=') << "\n";

    std::cout << "\n--- Scanne Dokumentationen ---\n";
    const std::vector<Document> docs = scan_documentations();
    std::cout << "Gefunden: " << docs.size() << " Dokumente\n";

    std::cout << "\n--- Aktualisiere docs.db ---\n";
    const int inserted = update_database(docs);
    std::cout << "✅ " << inserted << " Dokumente in docs.db aktualisiert\n";

    std::cout << "\n--- Erstelle Exporte ---\n";
    export_all();

    std::cout << "\n" << std::string(60, '=') << "\n";
    std::cout << "DOCS.DB AKTUALISIERT\n";
    std::cout << std::string(60, '=') << "\n";
}

int main() {
    main_function();
    return 0;
}
