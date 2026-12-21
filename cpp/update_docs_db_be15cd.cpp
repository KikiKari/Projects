// abstraction-provenance: {"artifact_sha256": "58130e59737e183943e77dfb40b73ca3ca7d8097b6f162f6011820091f473b56", "source_sha256": "be15cd76b4061ca27fcb2bd887b2f5b61a487b9a9289549a5015cc720adf6e9e", "target_language": "cpp"}
// update_docs_db.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway2:scripts/update_docs_db.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

#include <array>
#include <charconv>
#include <cmath>
#include <cstdint>
#include <filesystem>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>
#include <sqlite3.h>

namespace fs = std::filesystem;

static const fs::path WORKSPACE = "/workspace";
static const fs::path DB_PATH = WORKSPACE / "db" / "docs.db";

struct Document {
    std::string path;
    std::string content_hash;
    double last_indexed;
    std::int64_t word_count;
};

class Md5 {
public:
    Md5() : a_(0x67452301), b_(0xefcdab89), c_(0x98badcfe), d_(0x10325476), total_bytes_(0), buffered_(0) {}

    void update(const unsigned char* data, std::size_t length) {
        total_bytes_ += length;
        while (length > 0) {
            const std::size_t amount = std::min(length, buffer_.size() - buffered_);
            for (std::size_t i = 0; i < amount; ++i) {
                buffer_[buffered_ + i] = data[i];
            }
            buffered_ += amount;
            data += amount;
            length -= amount;

            if (buffered_ == buffer_.size()) {
                transform(buffer_.data());
                buffered_ = 0;
            }
        }
    }

    std::string finish() {
        const std::uint64_t bit_length = total_bytes_ * 8;
        const unsigned char marker = 0x80;
        update(&marker, 1);

        const unsigned char zero = 0;
        while (buffered_ != 56) {
            update(&zero, 1);
        }

        unsigned char length_bytes[8];
        for (int i = 0; i < 8; ++i) {
            length_bytes[i] = static_cast<unsigned char>((bit_length >> (8 * i)) & 0xff);
        }
        update(length_bytes, 8);

        std::ostringstream result;
        result << std::hex << std::setfill('0');
        const std::uint32_t words[] = {a_, b_, c_, d_};
        for (std::uint32_t word : words) {
            for (int i = 0; i < 4; ++i) {
                result << std::setw(2) << ((word >> (8 * i)) & 0xff);
            }
        }
        return result.str();
    }

private:
    static std::uint32_t rotate_left(std::uint32_t value, std::uint32_t amount) {
        return (value << amount) | (value >> (32 - amount));
    }

    void transform(const unsigned char* block) {
        static constexpr std::uint32_t shifts[64] = {
            7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22,
            5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20,
            4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23,
            6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21
        };
        static constexpr std::uint32_t constants[64] = {
            0xd76aa478, 0xe8c7b756, 0x242070db, 0xc1bdceee,
            0xf57c0faf, 0x4787c62a, 0xa8304613, 0xfd469501,
            0x698098d8, 0x8b44f7af, 0xffff5bb1, 0x895cd7be,
            0x6b901122, 0xfd987193, 0xa679438e, 0x49b40821,
            0xf61e2562, 0xc040b340, 0x265e5a51, 0xe9b6c7aa,
            0xd62f105d, 0x02441453, 0xd8a1e681, 0xe7d3fbc8,
            0x21e1cde6, 0xc33707d6, 0xf4d50d87, 0x455a14ed,
            0xa9e3e905, 0xfcefa3f8, 0x676f02d9, 0x8d2a4c8a,
            0xfffa3942, 0x8771f681, 0x6d9d6122, 0xfde5380c,
            0xa4beea44, 0x4bdecfa9, 0xf6bb4b60, 0xbebfbc70,
            0x289b7ec6, 0xeaa127fa, 0xd4ef3085, 0x04881d05,
            0xd9d4d039, 0xe6db99e5, 0x1fa27cf8, 0xc4ac5665,
            0xf4292244, 0x432aff97, 0xab9423a7, 0xfc93a039,
            0x655b59c3, 0x8f0ccc92, 0xffeff47d, 0x85845dd1,
            0x6fa87e4f, 0xfe2ce6e0, 0xa3014314, 0x4e0811a1,
            0xf7537e82, 0xbd3af235, 0x2ad7d2bb, 0xeb86d391
        };

        std::uint32_t words[16];
        for (int i = 0; i < 16; ++i) {
            words[i] = static_cast<std::uint32_t>(block[i * 4])
                     | (static_cast<std::uint32_t>(block[i * 4 + 1]) << 8)
                     | (static_cast<std::uint32_t>(block[i * 4 + 2]) << 16)
                     | (static_cast<std::uint32_t>(block[i * 4 + 3]) << 24);
        }

        std::uint32_t a = a_, b = b_, c = c_, d = d_;
        for (int i = 0; i < 64; ++i) {
            std::uint32_t f;
            int g;
            if (i < 16) {
                f = (b & c) | (~b & d);
                g = i;
            } else if (i < 32) {
                f = (d & b) | (~d & c);
                g = (5 * i + 1) % 16;
            } else if (i < 48) {
                f = b ^ c ^ d;
                g = (3 * i + 5) % 16;
            } else {
                f = c ^ (b | ~d);
                g = (7 * i) % 16;
            }
            const std::uint32_t next = d;
            d = c;
            c = b;
            b += rotate_left(a + f + constants[i] + words[g], shifts[i]);
            a = next;
        }

        a_ += a;
        b_ += b;
        c_ += c;
        d_ += d;
    }

    std::uint32_t a_, b_, c_, d_;
    std::uint64_t total_bytes_;
    std::array<unsigned char, 64> buffer_{};
    std::size_t buffered_;
};

static std::string file_hash(const fs::path& path) {
    std::ifstream file(path, std::ios::binary);
    if (!file) {
        throw std::runtime_error("Could not open file for hashing: " + path.string());
    }

    Md5 digest;
    std::array<unsigned char, 8192> buffer{};
    while (file) {
        file.read(reinterpret_cast<char*>(buffer.data()), static_cast<std::streamsize>(buffer.size()));
        const std::streamsize count = file.gcount();
        if (count > 0) {
            digest.update(buffer.data(), static_cast<std::size_t>(count));
        }
    }
    if (file.bad()) {
        throw std::runtime_error("Could not read file for hashing: " + path.string());
    }
    return digest.finish();
}

static bool is_unicode_whitespace(std::uint32_t cp) {
    return (cp >= 0x0009 && cp <= 0x000d)
        || (cp >= 0x001c && cp <= 0x0020)
        || cp == 0x0085 || cp == 0x00a0 || cp == 0x1680
        || (cp >= 0x2000 && cp <= 0x200a)
        || cp == 0x2028 || cp == 0x2029 || cp == 0x202f
        || cp == 0x205f || cp == 0x3000;
}

static std::int64_t count_words_in_utf8(const std::string& text) {
    std::int64_t count = 0;
    bool in_word = false;

    for (std::size_t i = 0; i < text.size();) {
        const unsigned char first = static_cast<unsigned char>(text[i]);
        std::uint32_t cp = 0;
        std::size_t length = 0;

        if (first <= 0x7f) {
            cp = first;
            length = 1;
        } else if (first >= 0xc2 && first <= 0xdf && i + 1 < text.size()
                   && (static_cast<unsigned char>(text[i + 1]) & 0xc0) == 0x80) {
            cp = ((first & 0x1f) << 6) | (static_cast<unsigned char>(text[i + 1]) & 0x3f);
            length = 2;
        } else if (first >= 0xe0 && first <= 0xef && i + 2 < text.size()) {
            const unsigned char b1 = static_cast<unsigned char>(text[i + 1]);
            const unsigned char b2 = static_cast<unsigned char>(text[i + 2]);
            if ((b1 & 0xc0) == 0x80 && (b2 & 0xc0) == 0x80
                && !(first == 0xe0 && b1 < 0xa0)
                && !(first == 0xed && b1 >= 0xa0)) {
                cp = ((first & 0x0f) << 12) | ((b1 & 0x3f) << 6) | (b2 & 0x3f);
                length = 3;
            }
        } else if (first >= 0xf0 && first <= 0xf4 && i + 3 < text.size()) {
            const unsigned char b1 = static_cast<unsigned char>(text[i + 1]);
            const unsigned char b2 = static_cast<unsigned char>(text[i + 2]);
            const unsigned char b3 = static_cast<unsigned char>(text[i + 3]);
            if ((b1 & 0xc0) == 0x80 && (b2 & 0xc0) == 0x80 && (b3 & 0xc0) == 0x80
                && !(first == 0xf0 && b1 < 0x90)
                && !(first == 0xf4 && b1 >= 0x90)) {
                cp = ((first & 0x07) << 18) | ((b1 & 0x3f) << 12)
                   | ((b2 & 0x3f) << 6) | (b3 & 0x3f);
                length = 4;
            }
        }

        if (length == 0) {
            // Invalid UTF-8 bytes are ignored, as with errors="ignore".
            ++i;
            continue;
        }

        if (is_unicode_whitespace(cp)) {
            in_word = false;
        } else if (!in_word) {
            ++count;
            in_word = true;
        }
        i += length;
    }

    return count;
}

static std::int64_t word_count(const fs::path& path) {
    try {
        std::ifstream file(path, std::ios::binary);
        if (!file) {
            return 0;
        }
        std::string text((std::istreambuf_iterator<char>(file)), std::istreambuf_iterator<char>());
        if (file.bad()) {
            return 0;
        }
        return count_words_in_utf8(text);
    } catch (...) {
        return 0;
    }
}

static std::vector<fs::path> iter_docs() {
    std::vector<fs::path> files;
    std::error_code error;
    fs::recursive_directory_iterator it(WORKSPACE, fs::directory_options::skip_permission_denied, error);
    const fs::recursive_directory_iterator end;

    while (it != end) {
        const fs::path current = it->path();
        const std::string name = current.filename().string();

        if (it->is_directory(error) && (name == "node_modules" || name == ".git" || name == "backups")) {
            it.disable_recursion_pending();
        }

        error.clear();
        if (current.extension() == ".md") {
            const bool symlink = fs::is_symlink(current, error);
            error.clear();
            const bool regular = fs::is_regular_file(current, error);
            error.clear();

            if (!symlink && regular) {
                const fs::path relative = fs::relative(current, WORKSPACE, error);
                if (!error) {
                    bool excluded = false;
                    for (const auto& part : relative) {
                        const std::string component = part.string();
                        if (component == "node_modules" || component == ".git" || component == "backups") {
                            excluded = true;
                            break;
                        }
                    }
                    if (!excluded) {
                        files.push_back(current);
                    }
                }
            }
        }

        it.increment(error);
        if (error) {
            error.clear();
        }
    }

    return files;
}

static std::vector<Document> build_rows() {
    const double indexed = static_cast<double>(std::time(nullptr));
    std::vector<Document> rows;
    for (const fs::path& md_file : iter_docs()) {
        std::error_code error;
        fs::path relative = fs::relative(md_file, WORKSPACE, error);
        if (error) {
            throw std::runtime_error("Could not determine relative path: " + md_file.string());
        }
        rows.push_back({
            relative.generic_string(),
            file_hash(md_file),
            indexed,
            word_count(md_file)
        });
    }
    return rows;
}

class Database {
public:
    explicit Database(const fs::path& path) {
        const int result = sqlite3_open(path.string().c_str(), &db_);
        if (result != SQLITE_OK) {
            std::string message = db_ ? sqlite3_errmsg(db_) : "Could not open database";
            if (db_) {
                sqlite3_close(db_);
                db_ = nullptr;
            }
            throw std::runtime_error(message);
        }
    }

    ~Database() {
        if (db_) {
            sqlite3_close(db_);
        }
    }

    Database(const Database&) = delete;
    Database& operator=(const Database&) = delete;

    sqlite3* get() const { return db_; }

    void execute(const char* sql) {
        char* message = nullptr;
        const int result = sqlite3_exec(db_, sql, nullptr, nullptr, &message);
        if (result != SQLITE_OK) {
            std::string error = message ? message : sqlite3_errmsg(db_);
            sqlite3_free(message);
            throw std::runtime_error(error);
        }
    }

private:
    sqlite3* db_ = nullptr;
};

static void ensure_schema(Database& conn) {
    conn.execute(
        "CREATE TABLE IF NOT EXISTS documents ("
        "path TEXT PRIMARY KEY,"
        "content_hash TEXT,"
        "last_indexed REAL,"
        "word_count INTEGER"
        ")"
    );
    conn.execute(
        "CREATE TABLE IF NOT EXISTS tags ("
        "id INTEGER PRIMARY KEY AUTOINCREMENT,"
        "path TEXT,"
        "tag TEXT"
        ")"
    );
}

static void update_database(const std::vector<Document>& rows) {
    Database conn(DB_PATH);
    ensure_schema(conn);
    conn.execute("BEGIN TRANSACTION");
    try {
        conn.execute("DELETE FROM documents");

        sqlite3_stmt* statement = nullptr;
        const char* sql = "INSERT INTO documents (path, content_hash, last_indexed, word_count) VALUES (?, ?, ?, ?)";
        if (sqlite3_prepare_v2(conn.get(), sql, -1, &statement, nullptr) != SQLITE_OK) {
            throw std::runtime_error(sqlite3_errmsg(conn.get()));
        }

        for (const Document& row : rows) {
            sqlite3_reset(statement);
            sqlite3_clear_bindings(statement);
            sqlite3_bind_text(statement, 1, row.path.c_str(), -1, SQLITE_TRANSIENT);
            sqlite3_bind_text(statement, 2, row.content_hash.c_str(), -1, SQLITE_TRANSIENT);
            sqlite3_bind_double(statement, 3, row.last_indexed);
            sqlite3_bind_int64(statement, 4, row.word_count);
            if (sqlite3_step(statement) != SQLITE_DONE) {
                const std::string message = sqlite3_errmsg(conn.get());
                sqlite3_finalize(statement);
                throw std::runtime_error(message);
            }
        }

        sqlite3_finalize(statement);
        conn.execute("COMMIT");
    } catch (...) {
        conn.execute("ROLLBACK");
        throw;
    }
}

struct Cell {
    enum class Type { Null, Integer, Float, Text, Blob };
    Type type = Type::Null;
    std::int64_t integer = 0;
    double floating = 0;
    std::string text;
};

struct TableData {
    std::vector<std::string> columns;
    std::vector<std::vector<Cell>> rows;
};

static TableData read_table(Database& conn, const std::string& table) {
    TableData data;
    const std::string sql = "SELECT * FROM " + table;
    sqlite3_stmt* statement = nullptr;
    if (sqlite3_prepare_v2(conn.get(), sql.c_str(), -1, &statement, nullptr) != SQLITE_OK) {
        throw std::runtime_error(sqlite3_errmsg(conn.get()));
    }

    const int column_count = sqlite3_column_count(statement);
    for (int i = 0; i < column_count; ++i) {
        data.columns.emplace_back(sqlite3_column_name(statement, i));
    }

    int result;
    while ((result = sqlite3_step(statement)) == SQLITE_ROW) {
        std::vector<Cell> row;
        row.reserve(column_count);
        for (int i = 0; i < column_count; ++i) {
            Cell cell;
            switch (sqlite3_column_type(statement, i)) {
                case SQLITE_INTEGER:
                    cell.type = Cell::Type::Integer;
                    cell.integer = sqlite3_column_int64(statement, i);
                    break;
                case SQLITE_FLOAT:
                    cell.type = Cell::Type::Float;
                    cell.floating = sqlite3_column_double(statement, i);
                    break;
                case SQLITE_TEXT: {
                    cell.type = Cell::Type::Text;
                    const auto* value = sqlite3_column_text(statement, i);
                    const int length = sqlite3_column_bytes(statement, i);
                    cell.text.assign(reinterpret_cast<const char*>(value), static_cast<std::size_t>(length));
                    break;
                }
                case SQLITE_BLOB: {
                    cell.type = Cell::Type::Blob;
                    const auto* value = static_cast<const char*>(sqlite3_column_blob(statement, i));
                    const int length = sqlite3_column_bytes(statement, i);
                    if (value && length > 0) {
                        cell.text.assign(value, static_cast<std::size_t>(length));
                    }
                    break;
                }
                default:
                    cell.type = Cell::Type::Null;
                    break;
            }
            row.push_back(std::move(cell));
        }
        data.rows.push_back(std::move(row));
    }

    if (result != SQLITE_DONE) {
        const std::string message = sqlite3_errmsg(conn.get());
        sqlite3_finalize(statement);
        throw std::runtime_error(message);
    }

    sqlite3_finalize(statement);
    return data;
}

static std::string integer_string(std::int64_t value) {
    return std::to_string(value);
}

static std::string float_string(double value) {
    if (std::isnan(value)) return "NaN";
    if (std::isinf(value)) return value < 0 ? "-Infinity" : "Infinity";
    char buffer[128];
    auto result = std::to_chars(buffer, buffer + sizeof(buffer), value, std::chars_format::general);
    if (result.ec == std::errc()) {
        return std::string(buffer, result.ptr);
    }
    std::ostringstream stream;
    stream << std::setprecision(17) << value;
    return stream.str();
}

static void append_hex4(std::string& output, std::uint16_t value) {
    static constexpr char digits[] = "0123456789abcdef";
    output += "\\u";
    output += digits[(value >> 12) & 0xf];
    output += digits[(value >> 8) & 0xf];
    output += digits[(value >> 4) & 0xf];
    output += digits[value & 0xf];
}

static void append_json_string(std::string& output, const std::string& value) {
    output += '"';
    for (std::size_t i = 0; i < value.size();) {
        const unsigned char first = static_cast<unsigned char>(value[i]);
        std::uint32_t cp = 0;
        std::size_t length = 0;

        if (first <= 0x7f) {
            cp = first;
            length = 1;
        } else if (first >= 0xc2 && first <= 0xdf && i + 1 < value.size()
                   && (static_cast<unsigned char>(value[i + 1]) & 0xc0) == 0x80) {
            cp = ((first & 0x1f) << 6) | (static_cast<unsigned char>(value[i + 1]) & 0x3f);
            length = 2;
        } else if (first >= 0xe0 && first <= 0xef && i + 2 < value.size()) {
            const unsigned char b1 = static_cast<unsigned char>(value[i + 1]);
            const unsigned char b2 = static_cast<unsigned char>(value[i + 2]);
            if ((b1 & 0xc0) == 0x80 && (b2 & 0xc0) == 0x80
                && !(first == 0xe0 && b1 < 0xa0) && !(first == 0xed && b1 >= 0xa0)) {
                cp = ((first & 0x0f) << 12) | ((b1 & 0x3f) << 6) | (b2 & 0x3f);
                length = 3;
            }
        } else if (first >= 0xf0 && first <= 0xf4 && i + 3 < value.size()) {
            const unsigned char b1 = static_cast<unsigned char>(value[i + 1]);
            const unsigned char b2 = static_cast<unsigned char>(value[i + 2]);
            const unsigned char b3 = static_cast<unsigned char>(value[i + 3]);
            if ((b1 & 0xc0) == 0x80 && (b2 & 0xc0) == 0x80 && (b3 & 0xc0) == 0x80
                && !(first == 0xf0 && b1 < 0x90) && !(first == 0xf4 && b1 >= 0x90)) {
                cp = ((first & 0x07) << 18) | ((b1 & 0x3f) << 12)
                   | ((b2 & 0x3f) << 6) | (b3 & 0x3f);
                length = 4;
            }
        }

        if (length == 0) {
            append_hex4(output, 0xfffd);
            ++i;
            continue;
        }

        if (cp == '"') output += "\\\"";
        else if (cp == '\\') output += "\\\\";
        else if (cp == '\b') output += "\\b";
        else if (cp == '\f') output += "\\f";
        else if (cp == '\n') output += "\\n";
        else if (cp == '\r') output += "\\r";
        else if (cp == '\t') output += "\\t";
        else if (cp < 0x20) append_hex4(output, static_cast<std::uint16_t>(cp));
        else if (cp <= 0x7f) output += static_cast<char>(cp);
        else if (cp <= 0xffff) append_hex4(output, static_cast<std::uint16_t>(cp));
        else {
            cp -= 0x10000;
            append_hex4(output, static_cast<std::uint16_t>(0xd800 + (cp >> 10)));
            append_hex4(output, static_cast<std::uint16_t>(0xdc00 + (cp & 0x3ff)));
        }
        i += length;
    }
    output += '"';
}

static std::string cell_json(const Cell& cell) {
    switch (cell.type) {
        case Cell::Type::Null: return "null";
        case Cell::Type::Integer: return integer_string(cell.integer);
        case Cell::Type::Float: return float_string(cell.floating);
        case Cell::Type::Text: {
            std::string output;
            append_json_string(output, cell.text);
            return output;
        }
        case Cell::Type::Blob: {
            std::string value = "b'";
            for (unsigned char ch : cell.text) {
                if (ch == '\\' || ch == '\'') {
                    value += '\\';
                    value += static_cast<char>(ch);
                } else if (ch >= 0x20 && ch < 0x7f) {
                    value += static_cast<char>(ch);
                } else {
                    static constexpr char hex[] = "0123456789abcdef";
                    value += "\\x";
                    value += hex[ch >> 4];
                    value += hex[ch & 0xf];
                }
            }
            value += '\'';
            std::string output;
            append_json_string(output, value);
            return output;
        }
    }
    return "null";
}

static std::string cell_csv(const Cell& cell) {
    switch (cell.type) {
        case Cell::Type::Null: return "";
        case Cell::Type::Integer: return integer_string(cell.integer);
        case Cell::Type::Float: return float_string(cell.floating);
        case Cell::Type::Text: return cell.text;
        case Cell::Type::Blob: return cell.text;
    }
    return "";
}

static std::string csv_field(const std::string& value) {
    if (value.find_first_of(",\"\r\n") == std::string::npos) {
        return value;
    }
    std::string output = "\"";
    for (char ch : value) {
        if (ch == '"') output += "\"\"";
        else output += ch;
    }
    output += '"';
    return output;
}

static void export_table(const std::string& table) {
    Database conn(DB_PATH);
    TableData data = read_table(conn, table);

    const fs::path json_path = WORKSPACE / ("db_" + table + ".json");
    const fs::path csv_path = WORKSPACE / ("db_" + table + ".csv");

    std::ofstream json_file(json_path, std::ios::binary);
    if (!json_file) {
        throw std::runtime_error("Could not write " + json_path.string());
    }

    if (data.rows.empty()) {
        json_file << "[]";
    } else {
        json_file << "[\n";
        for (std::size_t row_index = 0; row_index < data.rows.size(); ++row_index) {
            json_file << "  {\n";
            for (std::size_t column = 0; column < data.columns.size(); ++column) {
                json_file << "    ";
                std::string key;
                append_json_string(key, data.columns[column]);
                json_file << key << ": " << cell_json(data.rows[row_index][column]);
                if (column + 1 < data.columns.size()) json_file << ',';
                json_file << '\n';
            }
            json_file << "  }";
            if (row_index + 1 < data.rows.size()) json_file << ',';
            json_file << '\n';
        }
        json_file << ']';
    }
    if (!json_file) {
        throw std::runtime_error("Could not write " + json_path.string());
    }

    std::ofstream csv_file(csv_path, std::ios::binary);
    if (!csv_file) {
        throw std::runtime_error("Could not write " + csv_path.string());
    }

    if (data.rows.empty()) {
        csv_file << "\r\n";
    } else {
        for (std::size_t column = 0; column < data.columns.size(); ++column) {
            if (column) csv_file << ',';
            csv_file << csv_field(data.columns[column]);
        }
        csv_file << "\r\n";
        for (const auto& row : data.rows) {
            for (std::size_t column = 0; column < row.size(); ++column) {
                if (column) csv_file << ',';
                csv_file << csv_field(cell_csv(row[column]));
            }
            csv_file << "\r\n";
        }
    }
    if (!csv_file) {
        throw std::runtime_error("Could not write " + csv_path.string());
    }
}

static void main_program() {
    std::cout << std::string(60, '=') << '\n';
    std::cout << "DOCS.DB UPDATER\n";
    std::cout << std::string(60, '=') << '\n';

    const std::vector<Document> rows = build_rows();
    std::cout << "Gefunden: " << rows.size() << " Dokumente\n";
    update_database(rows);
    std::cout << "✅ " << rows.size() << " Dokumente in docs.db aktualisiert\n";
    export_table("documents");
    export_table("tags");
    std::cout << "✅ Exporte aktualisiert\n";
    std::cout << '\n' << std::string(60, '=') << '\n';
    std::cout << "DOCS.DB AKTUALISIERT\n";
    std::cout << std::string(60, '=') << '\n';
}

int main() {
    main_program();
    return 0;
}
