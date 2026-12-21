// abstraction-provenance: {"artifact_sha256": "e20ee3f0853b20fb008296245d5e880be294b2ac32b6f6b493e712eb82578e34", "source_sha256": "6b7d2f5cf57c1b0b7f22fc38614434c95ac462a10906924764335939ac2e863a", "target_language": "cpp"}
// tree_indexer_v2.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway2:scripts/tree_indexer_v2.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

#include <sqlite3.h>

#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <ctime>
#include <filesystem>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <map>
#include <sstream>
#include <stdexcept>
#include <string>
#include <sys/stat.h>
#include <vector>

namespace fs = std::filesystem;

static const fs::path WORKSPACE("/workspace");

static void check_sqlite(int rc, sqlite3* db, const std::string& context) {
    if (rc != SQLITE_OK && rc != SQLITE_DONE && rc != SQLITE_ROW) {
        throw std::runtime_error(context + ": " + sqlite3_errmsg(db));
    }
}

static void execute_sql(sqlite3* db, const std::string& sql) {
    char* error = nullptr;
    int rc = sqlite3_exec(db, sql.c_str(), nullptr, nullptr, &error);
    if (rc != SQLITE_OK) {
        std::string message = error ? error : sqlite3_errmsg(db);
        sqlite3_free(error);
        throw std::runtime_error(message);
    }
}

class Statement {
public:
    Statement(sqlite3* db, const std::string& sql) : db_(db), stmt_(nullptr) {
        int rc = sqlite3_prepare_v2(db_, sql.c_str(), -1, &stmt_, nullptr);
        check_sqlite(rc, db_, "Preparing SQL statement");
    }

    ~Statement() {
        if (stmt_) sqlite3_finalize(stmt_);
    }

    Statement(const Statement&) = delete;
    Statement& operator=(const Statement&) = delete;

    sqlite3_stmt* get() const { return stmt_; }

    void bind_text(int index, const std::string& value) {
        check_sqlite(sqlite3_bind_text(stmt_, index, value.c_str(),
                                       static_cast<int>(value.size()), SQLITE_TRANSIENT),
                     db_, "Binding text");
    }

    void bind_optional_text(int index, const std::string* value) {
        if (value) bind_text(index, *value);
        else check_sqlite(sqlite3_bind_null(stmt_, index), db_, "Binding NULL");
    }

    void bind_int(int index, sqlite3_int64 value) {
        check_sqlite(sqlite3_bind_int64(stmt_, index, value), db_, "Binding integer");
    }

    void bind_double(int index, double value) {
        check_sqlite(sqlite3_bind_double(stmt_, index, value), db_, "Binding number");
    }

    void bind_null(int index) {
        check_sqlite(sqlite3_bind_null(stmt_, index), db_, "Binding NULL");
    }

    int step() {
        int rc = sqlite3_step(stmt_);
        check_sqlite(rc, db_, "Executing SQL statement");
        return rc;
    }

private:
    sqlite3* db_;
    sqlite3_stmt* stmt_;
};

static std::string md5_hex(const std::string& input) {
    static constexpr std::array<uint32_t, 64> shifts = {
        7,12,17,22,7,12,17,22,7,12,17,22,7,12,17,22,
        5,9,14,20,5,9,14,20,5,9,14,20,5,9,14,20,
        4,11,16,23,4,11,16,23,4,11,16,23,4,11,16,23,
        6,10,15,21,6,10,15,21,6,10,15,21,6,10,15,21
    };
    static constexpr std::array<uint32_t, 64> constants = {
        0xd76aa478,0xe8c7b756,0x242070db,0xc1bdceee,
        0xf57c0faf,0x4787c62a,0xa8304613,0xfd469501,
        0x698098d8,0x8b44f7af,0xffff5bb1,0x895cd7be,
        0x6b901122,0xfd987193,0xa679438e,0x49b40821,
        0xf61e2562,0xc040b340,0x265e5a51,0xe9b6c7aa,
        0xd62f105d,0x02441453,0xd8a1e681,0xe7d3fbc8,
        0x21e1cde6,0xc33707d6,0xf4d50d87,0x455a14ed,
        0xa9e3e905,0xfcefa3f8,0x676f02d9,0x8d2a4c8a,
        0xfffa3942,0x8771f681,0x6d9d6122,0xfde5380c,
        0xa4beea44,0x4bdecfa9,0xf6bb4b60,0xbebfbc70,
        0x289b7ec6,0xeaa127fa,0xd4ef3085,0x04881d05,
        0xd9d4d039,0xe6db99e5,0x1fa27cf8,0xc4ac5665,
        0xf4292244,0x432aff97,0xab9423a7,0xfc93a039,
        0x655b59c3,0x8f0ccc92,0xffeff47d,0x85845dd1,
        0x6fa87e4f,0xfe2ce6e0,0xa3014314,0x4e0811a1,
        0xf7537e82,0xbd3af235,0x2ad7d2bb,0xeb86d391
    };

    std::vector<uint8_t> message(input.begin(), input.end());
    const uint64_t bit_length = static_cast<uint64_t>(message.size()) * 8;
    message.push_back(0x80);
    while (message.size() % 64 != 56) message.push_back(0);
    for (int i = 0; i < 8; ++i) {
        message.push_back(static_cast<uint8_t>((bit_length >> (8 * i)) & 0xff));
    }

    uint32_t a0 = 0x67452301;
    uint32_t b0 = 0xefcdab89;
    uint32_t c0 = 0x98badcfe;
    uint32_t d0 = 0x10325476;

    for (size_t offset = 0; offset < message.size(); offset += 64) {
        uint32_t words[16];
        for (int i = 0; i < 16; ++i) {
            const size_t p = offset + static_cast<size_t>(i) * 4;
            words[i] = static_cast<uint32_t>(message[p]) |
                       (static_cast<uint32_t>(message[p + 1]) << 8) |
                       (static_cast<uint32_t>(message[p + 2]) << 16) |
                       (static_cast<uint32_t>(message[p + 3]) << 24);
        }

        uint32_t a = a0, b = b0, c = c0, d = d0;
        for (uint32_t i = 0; i < 64; ++i) {
            uint32_t f;
            uint32_t g;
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
            const uint32_t sum = a + f + constants[i] + words[g];
            const uint32_t rotated = (sum << shifts[i]) | (sum >> (32 - shifts[i]));
            a = d;
            d = c;
            c = b;
            b += rotated;
        }
        a0 += a;
        b0 += b;
        c0 += c;
        d0 += d;
    }

    std::ostringstream output;
    output << std::hex << std::setfill('0');
    for (uint32_t word : {a0, b0, c0, d0}) {
        for (int i = 0; i < 4; ++i) {
            output << std::setw(2) << ((word >> (8 * i)) & 0xff);
        }
    }
    return output.str();
}

static std::string iso_datetime(double timestamp) {
    const time_t whole_seconds = static_cast<time_t>(std::floor(timestamp));
    double fraction = timestamp - static_cast<double>(whole_seconds);
    int microseconds = static_cast<int>(std::floor(fraction * 1000000.0 + 0.5));
    time_t adjusted_seconds = whole_seconds;

    if (microseconds >= 1000000) {
        ++adjusted_seconds;
        microseconds -= 1000000;
    }

    std::tm tm_value{};
    localtime_r(&adjusted_seconds, &tm_value);

    std::ostringstream out;
    out << std::put_time(&tm_value, "%Y-%m-%dT%H:%M:%S");
    if (microseconds != 0) {
        out << '.' << std::setw(6) << std::setfill('0') << microseconds;
    }
    return out.str();
}

struct FileMetadata {
    sqlite3_int64 size = 0;
    double mtime = 0;
    std::string mtime_iso;
    bool has_mtime_iso = false;
};

struct Entry {
    std::string file_id;
    std::string root_path;
    std::string relative_path;
    std::string name;
    std::string type;
    int depth = 0;
    std::string parent_path;
    sqlite3_int64 size_bytes = 0;
    double mtime_timestamp = 0;
    std::string mtime_iso;
    bool has_mtime_iso = false;
};

static std::string json_escape(const std::string& value) {
    std::ostringstream out;
    for (unsigned char ch : value) {
        switch (ch) {
            case '"': out << "\\\""; break;
            case '\\': out << "\\\\"; break;
            case '\b': out << "\\b"; break;
            case '\f': out << "\\f"; break;
            case '\n': out << "\\n"; break;
            case '\r': out << "\\r"; break;
            case '\t': out << "\\t"; break;
            default:
                if (ch < 0x20) {
                    out << "\\u" << std::hex << std::setw(4) << std::setfill('0')
                        << static_cast<int>(ch) << std::dec;
                } else {
                    out << static_cast<char>(ch);
                }
        }
    }
    return out.str();
}

class TreeIndexerV2 {
public:
    TreeIndexerV2() : db_path_(WORKSPACE / "db" / "tree.db"), conn_(nullptr) {}

    ~TreeIndexerV2() {
        if (conn_) sqlite3_close(conn_);
    }

    sqlite3* connect() {
        if (conn_) {
            sqlite3_close(conn_);
            conn_ = nullptr;
        }
        int rc = sqlite3_open(db_path_.string().c_str(), &conn_);
        if (rc != SQLITE_OK) {
            std::string message = conn_ ? sqlite3_errmsg(conn_) : "Unable to open database";
            if (conn_) {
                sqlite3_close(conn_);
                conn_ = nullptr;
            }
            throw std::runtime_error(message);
        }
        return conn_;
    }

    TreeIndexerV2& init_schema_v2() {
        sqlite3* db = connect();

        execute_sql(db, R"SQL(
            CREATE TABLE IF NOT EXISTS tree_entries_v2 (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                file_id TEXT UNIQUE,
                root_path TEXT NOT NULL,
                relative_path TEXT NOT NULL,
                name TEXT NOT NULL,
                type TEXT CHECK(type IN ('file', 'directory', 'symlink')),
                depth INTEGER,
                parent_path TEXT,
                size_bytes INTEGER,
                previous_size_bytes INTEGER,
                size_change_bytes INTEGER,
                mtime_timestamp REAL,
                mtime_iso TEXT,
                first_seen_timestamp REAL,
                last_seen_timestamp REAL,
                change_type TEXT CHECK(change_type IN ('NEW', 'MODIFIED', 'MOVED', 'RENAMED', 'UNCHANGED', 'DELETED')),
                original_name TEXT,
                original_path TEXT,
                previous_path TEXT,
                content_hash TEXT,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        )SQL");

        execute_sql(db, R"SQL(
            CREATE TABLE IF NOT EXISTS file_history (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                file_id TEXT NOT NULL,
                timestamp REAL NOT NULL,
                change_type TEXT NOT NULL,
                old_path TEXT,
                new_path TEXT,
                old_size INTEGER,
                new_size INTEGER,
                FOREIGN KEY (file_id) REFERENCES tree_entries_v2(file_id)
            )
        )SQL");

        execute_sql(db, "CREATE INDEX IF NOT EXISTS idx_file_id ON tree_entries_v2(file_id)");
        execute_sql(db, "CREATE INDEX IF NOT EXISTS idx_path ON tree_entries_v2(relative_path)");
        execute_sql(db, "CREATE INDEX IF NOT EXISTS idx_mtime ON tree_entries_v2(mtime_timestamp)");
        execute_sql(db, "CREATE INDEX IF NOT EXISTS idx_change_type ON tree_entries_v2(change_type)");

        execute_sql(db, "COMMIT");
        std::cout << "✅ tree.db Schema v2 erstellt/aktualisiert\n";
        return *this;
    }

    FileMetadata get_file_metadata(const fs::path& full_path) const {
        FileMetadata metadata;
        struct stat info {};
        if (stat(full_path.c_str(), &info) == 0) {
            metadata.size = static_cast<sqlite3_int64>(info.st_size);
            metadata.mtime = static_cast<double>(info.st_mtime);
            metadata.mtime_iso = iso_datetime(metadata.mtime);
            metadata.has_mtime_iso = true;
        }
        return metadata;
    }

    std::string generate_file_id(const fs::path& relative_path) const {
        return md5_hex(relative_path.string()).substr(0, 16);
    }

    std::vector<Entry> scan_directory_detailed(const std::string& root_path, int max_depth = 8) const {
        std::vector<Entry> entries;
        const fs::path root(root_path);
        std::error_code ec;
        fs::recursive_directory_iterator iterator(root, fs::directory_options::none, ec);
        const fs::recursive_directory_iterator end;

        while (!ec && iterator != end) {
            const fs::path item = iterator->path();
            const fs::path relative = item.lexically_relative(root);
            const int depth = static_cast<int>(std::distance(relative.begin(), relative.end()));

            if (depth <= max_depth) {
                Entry entry;
                entry.file_id = generate_file_id(relative);
                entry.root_path = root_path;
                entry.relative_path = relative.string();
                entry.name = item.filename().string();
                entry.depth = depth;

                std::error_code type_error;
                if (fs::is_directory(item, type_error)) {
                    entry.type = "directory";
                } else if (fs::is_symlink(item, type_error)) {
                    entry.type = "symlink";
                } else {
                    entry.type = "file";
                }

                fs::path parent = relative.parent_path();
                entry.parent_path = (parent.empty() || parent == ".") ? "" : parent.string();

                const FileMetadata metadata = get_file_metadata(item);
                entry.size_bytes = metadata.size;
                entry.mtime_timestamp = metadata.mtime;
                entry.mtime_iso = metadata.mtime_iso;
                entry.has_mtime_iso = metadata.has_mtime_iso;
                entries.push_back(std::move(entry));
            }

            iterator.increment(ec);
            if (ec) ec.clear();
        }

        return entries;
    }

    std::map<std::string, int> update_database(const std::vector<Entry>& entries) {
        sqlite3* db = connect();
        const double now_timestamp = static_cast<double>(std::time(nullptr));
        execute_sql(db, "UPDATE tree_entries_v2 SET change_type = NULL");

        std::map<std::string, int> stats = {
            {"new", 0}, {"modified", 0}, {"unchanged", 0}, {"moved", 0}, {"deleted", 0}
        };

        for (const Entry& entry : entries) {
            bool exists = false;
            std::string old_path;
            sqlite3_int64 old_size = 0;
            double old_mtime = 0;

            {
                Statement select(db, "SELECT relative_path, size_bytes, mtime_timestamp "
                                     "FROM tree_entries_v2 WHERE file_id = ?");
                select.bind_text(1, entry.file_id);
                if (select.step() == SQLITE_ROW) {
                    exists = true;
                    const unsigned char* path_text = sqlite3_column_text(select.get(), 0);
                    if (path_text) old_path = reinterpret_cast<const char*>(path_text);
                    if (sqlite3_column_type(select.get(), 1) != SQLITE_NULL)
                        old_size = sqlite3_column_int64(select.get(), 1);
                    if (sqlite3_column_type(select.get(), 2) != SQLITE_NULL)
                        old_mtime = sqlite3_column_double(select.get(), 2);
                }
            }

            if (exists) {
                const sqlite3_int64 size_change = entry.size_bytes - old_size;
                std::string change_type;
                if (old_path != entry.relative_path) {
                    change_type = "MOVED";
                    ++stats["moved"];
                } else if (old_mtime != entry.mtime_timestamp || old_size != entry.size_bytes) {
                    change_type = "MODIFIED";
                    ++stats["modified"];
                } else {
                    change_type = "UNCHANGED";
                    ++stats["unchanged"];
                }

                {
                    Statement update(db, R"SQL(
                        UPDATE tree_entries_v2 SET
                            size_bytes = ?,
                            previous_size_bytes = ?,
                            size_change_bytes = ?,
                            mtime_timestamp = ?,
                            mtime_iso = ?,
                            last_seen_timestamp = ?,
                            change_type = ?,
                            previous_path = ?,
                            original_path = COALESCE(original_path, ?),
                            updated_at = CURRENT_TIMESTAMP
                        WHERE file_id = ?
                    )SQL");
                    update.bind_int(1, entry.size_bytes);
                    update.bind_int(2, old_size);
                    update.bind_int(3, size_change);
                    update.bind_double(4, entry.mtime_timestamp);
                    update.bind_optional_text(5, entry.has_mtime_iso ? &entry.mtime_iso : nullptr);
                    update.bind_double(6, now_timestamp);
                    update.bind_text(7, change_type);
                    update.bind_optional_text(8, change_type == "MOVED" ? &old_path : nullptr);
                    update.bind_optional_text(9, change_type == "MOVED" ? &old_path : nullptr);
                    update.bind_text(10, entry.file_id);
                    update.step();
                }

                if (change_type == "MODIFIED" || change_type == "MOVED") {
                    Statement history(db, R"SQL(
                        INSERT INTO file_history
                        (file_id, timestamp, change_type, old_path, new_path, old_size, new_size)
                        VALUES (?, ?, ?, ?, ?, ?, ?)
                    )SQL");
                    history.bind_text(1, entry.file_id);
                    history.bind_double(2, now_timestamp);
                    history.bind_text(3, change_type);
                    history.bind_text(4, old_path);
                    history.bind_text(5, entry.relative_path);
                    history.bind_int(6, old_size);
                    history.bind_int(7, entry.size_bytes);
                    history.step();
                }
            } else {
                ++stats["new"];
                Statement insert(db, R"SQL(
                    INSERT INTO tree_entries_v2
                    (file_id, root_path, relative_path, name, type, depth, parent_path,
                     size_bytes, previous_size_bytes, size_change_bytes,
                     mtime_timestamp, mtime_iso, first_seen_timestamp, last_seen_timestamp,
                     change_type, content_hash)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                )SQL");
                insert.bind_text(1, entry.file_id);
                insert.bind_text(2, entry.root_path);
                insert.bind_text(3, entry.relative_path);
                insert.bind_text(4, entry.name);
                insert.bind_text(5, entry.type);
                insert.bind_int(6, entry.depth);
                insert.bind_text(7, entry.parent_path);
                insert.bind_int(8, entry.size_bytes);
                insert.bind_int(9, entry.size_bytes);
                insert.bind_int(10, 0);
                insert.bind_double(11, entry.mtime_timestamp);
                insert.bind_optional_text(12, entry.has_mtime_iso ? &entry.mtime_iso : nullptr);
                insert.bind_double(13, now_timestamp);
                insert.bind_double(14, now_timestamp);
                insert.bind_text(15, "NEW");
                insert.bind_null(16);
                insert.step();
            }
        }

        std::vector<std::string> deleted_ids;
        {
            Statement select(db, R"SQL(
                SELECT file_id FROM tree_entries_v2
                WHERE change_type IS NULL OR last_seen_timestamp < ?
            )SQL");
            select.bind_double(1, now_timestamp - 3600);
            while (select.step() == SQLITE_ROW) {
                const unsigned char* id = sqlite3_column_text(select.get(), 0);
                deleted_ids.emplace_back(id ? reinterpret_cast<const char*>(id) : "");
            }
        }

        for (const std::string& file_id : deleted_ids) {
            Statement update(db, R"SQL(
                UPDATE tree_entries_v2
                SET change_type = 'DELETED', updated_at = CURRENT_TIMESTAMP
                WHERE file_id = ?
            )SQL");
            update.bind_text(1, file_id);
            update.step();
        }

        stats["deleted"] = static_cast<int>(deleted_ids.size());
        execute_sql(db, "COMMIT");
        return stats;
    }

    fs::path export_changes(double since_hours = 24) {
        sqlite3* db = connect();
        const double since = static_cast<double>(std::time(nullptr)) - (since_hours * 3600.0);

        Statement query(db, R"SQL(
            SELECT * FROM tree_entries_v2
            WHERE change_type IN ('NEW', 'MODIFIED', 'MOVED', 'DELETED')
            AND last_seen_timestamp > ?
            ORDER BY last_seen_timestamp DESC
        )SQL");
        query.bind_double(1, since);

        std::vector<std::string> rows;
        const int column_count = sqlite3_column_count(query.get());
        while (query.step() == SQLITE_ROW) {
            std::ostringstream object;
            object << "  {";
            for (int i = 0; i < column_count; ++i) {
                if (i) object << ',';
                object << "\n    \"" << json_escape(sqlite3_column_name(query.get(), i)) << "\": ";

                const int type = sqlite3_column_type(query.get(), i);
                if (type == SQLITE_NULL) {
                    object << "null";
                } else if (type == SQLITE_INTEGER) {
                    object << sqlite3_column_int64(query.get(), i);
                } else if (type == SQLITE_FLOAT) {
                    const double value = sqlite3_column_double(query.get(), i);
                    if (std::isfinite(value)) object << std::setprecision(15) << value;
                    else object << "null";
                } else {
                    const unsigned char* text = sqlite3_column_text(query.get(), i);
                    object << '"' << json_escape(text ? reinterpret_cast<const char*>(text) : "") << '"';
                }
            }
            object << "\n  }";
            rows.push_back(object.str());
        }

        const auto rounded_hours = static_cast<long long>(since_hours);
        const fs::path export_file =
            WORKSPACE / ("tree_changes_last_" + std::to_string(rounded_hours) + "h.json");

        std::ofstream output(export_file);
        if (!output) throw std::runtime_error("Unable to write export file: " + export_file.string());

        output << "[";
        if (!rows.empty()) output << '\n';
        for (size_t i = 0; i < rows.size(); ++i) {
            output << rows[i];
            if (i + 1 < rows.size()) output << ',';
            output << '\n';
        }
        output << "]\n";
        output.close();

        std::cout << "✅ Änderungen exportiert: " << export_file.string()
                  << " (" << rows.size() << " Einträge)\n";
        return export_file;
    }

private:
    fs::path db_path_;
    sqlite3* conn_;
};

int main() {
    try {
        std::cout << std::string(60, '=') << '\n';
        std::cout << "TREE INDEXER v2 - Erweitertes Tracking\n";
        std::cout << std::string(60, '=') << '\n';

        TreeIndexerV2 indexer;
        indexer.init_schema_v2();

        std::cout << "\n--- Scanning Workspace ---\n";
        const std::vector<Entry> entries =
            indexer.scan_directory_detailed(WORKSPACE.string(), 8);
        std::cout << "Gefunden: " << entries.size() << " Einträge\n";

        std::cout << "\n--- Aktualisiere Datenbank ---\n";
        const std::map<std::string, int> stats = indexer.update_database(entries);
        std::cout << "Statistiken:\n";
        std::cout << "  NEU:        " << stats.at("new") << '\n';
        std::cout << "  MODIFIED:   " << stats.at("modified") << '\n';
        std::cout << "  MOVED:      " << stats.at("moved") << '\n';
        std::cout << "  UNCHANGED:  " << stats.at("unchanged") << '\n';
        std::cout << "  DELETED:    " << stats.at("deleted") << '\n';

        std::cout << "\n--- Exportiere Änderungen (24h) ---\n";
        indexer.export_changes(24);

        std::cout << "\n" << std::string(60, '=') << '\n';
        std::cout << "TREE INDEXING ABGESCHLOSSEN\n";
        std::cout << std::string(60, '=') << '\n';
    } catch (const std::exception& error) {
        std::cerr << error.what() << '\n';
        return 1;
    }

    return 0;
}
