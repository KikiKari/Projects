// abstraction-provenance: {"artifact_sha256": "d5df9ae2c169cd64d9dd7f46200cc395f0bcee5d33c8f645c24b2caaf8f37470", "source_sha256": "b3927e58f98ddf4adc441f19026148878d720c096648cfaa83a51fcf8872356a", "target_language": "cpp"}
// tree_indexer_v2.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway1:scripts/tree_indexer_v2.py
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#include <sqlite3.h>

#include <array>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <ctime>
#include <filesystem>
#include <iomanip>
#include <iostream>
#include <sstream>
#include <stdexcept>
#include <string>
#include <system_error>
#include <vector>

#include <sys/stat.h>

namespace fs = std::filesystem;

static const fs::path WORKSPACE("/home/openclaw/.openclaw/workspace");
static const fs::path DB_DIR = WORKSPACE / "db";

static void checkSqlite(int rc, sqlite3* db, const std::string& context) {
    if (rc != SQLITE_OK && rc != SQLITE_DONE && rc != SQLITE_ROW) {
        throw std::runtime_error(context + ": " + sqlite3_errmsg(db));
    }
}

class Statement {
public:
    Statement(sqlite3* db, const std::string& sql) : db_(db), stmt_(nullptr) {
        checkSqlite(sqlite3_prepare_v2(db_, sql.c_str(), -1, &stmt_, nullptr), db_, "Preparing SQL");
    }

    ~Statement() {
        if (stmt_) sqlite3_finalize(stmt_);
    }

    Statement(const Statement&) = delete;
    Statement& operator=(const Statement&) = delete;

    void bind(int index, const std::string& value) {
        checkSqlite(sqlite3_bind_text(stmt_, index, value.c_str(),
                                      static_cast<int>(value.size()), SQLITE_TRANSIENT),
                    db_, "Binding text");
    }

    void bind(int index, const char* value) {
        if (value) bind(index, std::string(value));
        else bindNull(index);
    }

    void bind(int index, std::int64_t value) {
        checkSqlite(sqlite3_bind_int64(stmt_, index, value), db_, "Binding integer");
    }

    void bind(int index, int value) {
        checkSqlite(sqlite3_bind_int(stmt_, index, value), db_, "Binding integer");
    }

    void bind(int index, double value) {
        checkSqlite(sqlite3_bind_double(stmt_, index, value), db_, "Binding real");
    }

    void bindNull(int index) {
        checkSqlite(sqlite3_bind_null(stmt_, index), db_, "Binding NULL");
    }

    bool step() {
        int rc = sqlite3_step(stmt_);
        if (rc != SQLITE_ROW && rc != SQLITE_DONE) {
            checkSqlite(rc, db_, "Executing SQL");
        }
        return rc == SQLITE_ROW;
    }

    void execute() {
        while (step()) {}
        reset();
    }

    void reset() {
        checkSqlite(sqlite3_reset(stmt_), db_, "Resetting statement");
        checkSqlite(sqlite3_clear_bindings(stmt_), db_, "Clearing bindings");
    }

    sqlite3_stmt* get() const { return stmt_; }

private:
    sqlite3* db_;
    sqlite3_stmt* stmt_;
};

static std::uint32_t rotateLeft(std::uint32_t value, unsigned int count) {
    return (value << count) | (value >> (32 - count));
}

static std::string md5Hex(const std::string& input) {
    static const std::array<std::uint32_t, 64> shifts = {
        7,12,17,22,7,12,17,22,7,12,17,22,7,12,17,22,
        5,9,14,20,5,9,14,20,5,9,14,20,5,9,14,20,
        4,11,16,23,4,11,16,23,4,11,16,23,4,11,16,23,
        6,10,15,21,6,10,15,21,6,10,15,21,6,10,15,21
    };
    static const std::array<std::uint32_t, 64> constants = {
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

    std::vector<unsigned char> message(input.begin(), input.end());
    const std::uint64_t bitLength = static_cast<std::uint64_t>(message.size()) * 8;
    message.push_back(0x80);
    while (message.size() % 64 != 56) message.push_back(0);
    for (int i = 0; i < 8; ++i) {
        message.push_back(static_cast<unsigned char>((bitLength >> (8 * i)) & 0xff));
    }

    std::uint32_t a0 = 0x67452301;
    std::uint32_t b0 = 0xefcdab89;
    std::uint32_t c0 = 0x98badcfe;
    std::uint32_t d0 = 0x10325476;

    for (std::size_t offset = 0; offset < message.size(); offset += 64) {
        std::array<std::uint32_t, 16> words{};
        for (int i = 0; i < 16; ++i) {
            const std::size_t p = offset + static_cast<std::size_t>(i) * 4;
            words[i] = static_cast<std::uint32_t>(message[p])
                     | (static_cast<std::uint32_t>(message[p + 1]) << 8)
                     | (static_cast<std::uint32_t>(message[p + 2]) << 16)
                     | (static_cast<std::uint32_t>(message[p + 3]) << 24);
        }

        std::uint32_t a = a0, b = b0, c = c0, d = d0;
        for (std::uint32_t i = 0; i < 64; ++i) {
            std::uint32_t f;
            std::uint32_t g;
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
            b = b + rotateLeft(a + f + constants[i] + words[g], shifts[i]);
            a = next;
        }

        a0 += a;
        b0 += b;
        c0 += c;
        d0 += d;
    }

    std::ostringstream out;
    out << std::hex << std::setfill('0');
    for (std::uint32_t value : {a0, b0, c0, d0}) {
        for (int i = 0; i < 4; ++i) {
            out << std::setw(2) << ((value >> (8 * i)) & 0xff);
        }
    }
    return out.str();
}

static std::string isoFromTimestamp(double timestamp) {
    std::time_t seconds = static_cast<std::time_t>(std::floor(timestamp));
    double fraction = timestamp - static_cast<double>(seconds);
    long microseconds = std::lround(fraction * 1000000.0);
    if (microseconds >= 1000000) {
        ++seconds;
        microseconds -= 1000000;
    }

    std::tm local{};
    if (!localtime_r(&seconds, &local)) return "";

    std::ostringstream out;
    out << std::put_time(&local, "%Y-%m-%dT%H:%M:%S");
    if (microseconds != 0) {
        std::ostringstream fractional;
        fractional << std::setw(6) << std::setfill('0') << microseconds;
        std::string digits = fractional.str();
        while (!digits.empty() && digits.back() == '0') digits.pop_back();
        out << "." << digits;
    }
    return out.str();
}

static std::string jsonEscape(const std::string& value) {
    std::ostringstream out;
    for (unsigned char c : value) {
        switch (c) {
            case '"': out << "\\\""; break;
            case '\\': out << "\\\\"; break;
            case '\b': out << "\\b"; break;
            case '\f': out << "\\f"; break;
            case '\n': out << "\\n"; break;
            case '\r': out << "\\r"; break;
            case '\t': out << "\\t"; break;
            default:
                if (c < 0x20) {
                    out << "\\u" << std::hex << std::setw(4) << std::setfill('0')
                        << static_cast<int>(c) << std::dec;
                } else {
                    out << static_cast<char>(c);
                }
        }
    }
    return out.str();
}

struct Entry {
    std::string file_id;
    std::string root_path;
    std::string relative_path;
    std::string name;
    std::string type;
    int depth = 0;
    std::string parent_path;
    std::int64_t size_bytes = 0;
    double mtime_timestamp = 0;
    bool has_mtime_iso = false;
    std::string mtime_iso;
};

struct Stats {
    std::int64_t added = 0;
    std::int64_t modified = 0;
    std::int64_t unchanged = 0;
    std::int64_t moved = 0;
    std::int64_t deleted = 0;
};

class TreeIndexerV2 {
public:
    TreeIndexerV2() : db_path_(DB_DIR / "tree.db"), conn_(nullptr) {}

    ~TreeIndexerV2() {
        if (conn_) sqlite3_close(conn_);
    }

    sqlite3* connect() {
        if (conn_) return conn_;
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
        const char* schema = R"SQL(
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
            );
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
            );
            CREATE INDEX IF NOT EXISTS idx_file_id ON tree_entries_v2(file_id);
            CREATE INDEX IF NOT EXISTS idx_path ON tree_entries_v2(relative_path);
            CREATE INDEX IF NOT EXISTS idx_mtime ON tree_entries_v2(mtime_timestamp);
            CREATE INDEX IF NOT EXISTS idx_change_type ON tree_entries_v2(change_type);
        )SQL";

        char* error = nullptr;
        int rc = sqlite3_exec(db, schema, nullptr, nullptr, &error);
        if (rc != SQLITE_OK) {
            std::string message = error ? error : sqlite3_errmsg(db);
            sqlite3_free(error);
            throw std::runtime_error(message);
        }
        checkSqlite(sqlite3_exec(db, "COMMIT", nullptr, nullptr, nullptr), db, "Committing schema");
        std::cout << "✅ tree.db Schema v2 erstellt/aktualisiert\n";
        return *this;
    }

    std::vector<Entry> scan_directory_detailed(const std::string& root_path, int max_depth = 8) {
        std::vector<Entry> entries;
        fs::path root(root_path);
        std::error_code ec;
        fs::recursive_directory_iterator it(root, fs::directory_options::skip_permission_denied, ec);
        fs::recursive_directory_iterator end;

        while (it != end) {
            const fs::path item = it->path();
            std::error_code rel_error;
            fs::path relative = fs::relative(item, root, rel_error);
            if (rel_error) relative = item.lexically_relative(root);

            int depth = 0;
            for (const auto& part : relative) {
                (void)part;
                ++depth;
            }

            if (depth <= max_depth) {
                Entry entry;
                entry.root_path = root_path;
                entry.relative_path = relative.generic_string();
                entry.file_id = md5Hex(entry.relative_path).substr(0, 16);
                entry.name = item.filename().string();
                entry.depth = depth;

                fs::path parent = relative.parent_path();
                entry.parent_path = (parent.empty() || parent == ".") ? "" : parent.generic_string();

                struct stat file_stat {};
                if (::stat(item.c_str(), &file_stat) == 0) {
                    entry.size_bytes = static_cast<std::int64_t>(file_stat.st_size);
                    entry.mtime_timestamp = static_cast<double>(file_stat.st_mtim.tv_sec)
                                           + static_cast<double>(file_stat.st_mtim.tv_nsec) / 1e9;
                    entry.has_mtime_iso = true;
                    entry.mtime_iso = isoFromTimestamp(entry.mtime_timestamp);
                }

                std::error_code type_error;
                if (fs::is_directory(item, type_error) && !type_error) {
                    entry.type = "directory";
                } else {
                    type_error.clear();
                    if (fs::is_symlink(item, type_error) && !type_error) {
                        entry.type = "symlink";
                    } else {
                        entry.type = "file";
                    }
                }
                entries.push_back(std::move(entry));
            }

            it.increment(ec);
            if (ec) ec.clear();
        }

        return entries;
    }

    Stats update_database(const std::vector<Entry>& entries) {
        sqlite3* db = connect();
        const double now_timestamp = currentTimestamp();

        {
            Statement clear(db, "UPDATE tree_entries_v2 SET change_type = NULL");
            clear.execute();
        }

        Stats stats;

        Statement find(db, "SELECT * FROM tree_entries_v2 WHERE file_id = ?");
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
        Statement history(db, R"SQL(
            INSERT INTO file_history
            (file_id, timestamp, change_type, old_path, new_path, old_size, new_size)
            VALUES (?, ?, ?, ?, ?, ?, ?)
        )SQL");
        Statement insert(db, R"SQL(
            INSERT INTO tree_entries_v2
            (file_id, root_path, relative_path, name, type, depth, parent_path,
             size_bytes, previous_size_bytes, size_change_bytes,
             mtime_timestamp, mtime_iso, first_seen_timestamp, last_seen_timestamp,
             change_type, content_hash)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        )SQL");

        for (const Entry& entry : entries) {
            find.bind(1, entry.file_id);
            bool exists = find.step();

            if (exists) {
                sqlite3_stmt* row = find.get();
                double old_mtime = sqlite3_column_type(row, 11) == SQLITE_NULL
                    ? 0.0 : sqlite3_column_double(row, 11);
                std::int64_t old_size = sqlite3_column_type(row, 8) == SQLITE_NULL
                    ? 0 : sqlite3_column_int64(row, 8);
                const unsigned char* old_path_text = sqlite3_column_text(row, 3);
                std::string old_path = old_path_text
                    ? reinterpret_cast<const char*>(old_path_text) : "";

                std::int64_t size_change = entry.size_bytes - old_size;
                std::string change_type;
                if (old_path != entry.relative_path) {
                    change_type = "MOVED";
                    ++stats.moved;
                } else if (old_mtime != entry.mtime_timestamp || old_size != entry.size_bytes) {
                    change_type = "MODIFIED";
                    ++stats.modified;
                } else {
                    change_type = "UNCHANGED";
                    ++stats.unchanged;
                }

                update.bind(1, entry.size_bytes);
                update.bind(2, old_size);
                update.bind(3, size_change);
                update.bind(4, entry.mtime_timestamp);
                if (entry.has_mtime_iso) update.bind(5, entry.mtime_iso);
                else update.bindNull(5);
                update.bind(6, now_timestamp);
                update.bind(7, change_type);
                if (change_type == "MOVED") update.bind(8, old_path);
                else update.bindNull(8);
                if (change_type == "MOVED") update.bind(9, old_path);
                else update.bindNull(9);
                update.bind(10, entry.file_id);
                update.execute();

                if (change_type == "MODIFIED" || change_type == "MOVED") {
                    history.bind(1, entry.file_id);
                    history.bind(2, now_timestamp);
                    history.bind(3, change_type);
                    history.bind(4, old_path);
                    history.bind(5, entry.relative_path);
                    history.bind(6, old_size);
                    history.bind(7, entry.size_bytes);
                    history.execute();
                }

                find.reset();
            } else {
                ++stats.added;
                insert.bind(1, entry.file_id);
                insert.bind(2, entry.root_path);
                insert.bind(3, entry.relative_path);
                insert.bind(4, entry.name);
                insert.bind(5, entry.type);
                insert.bind(6, entry.depth);
                insert.bind(7, entry.parent_path);
                insert.bind(8, entry.size_bytes);
                insert.bind(9, entry.size_bytes);
                insert.bind(10, static_cast<std::int64_t>(0));
                insert.bind(11, entry.mtime_timestamp);
                if (entry.has_mtime_iso) insert.bind(12, entry.mtime_iso);
                else insert.bindNull(12);
                insert.bind(13, now_timestamp);
                insert.bind(14, now_timestamp);
                insert.bind(15, "NEW");
                insert.bindNull(16);
                insert.execute();
                find.reset();
            }
        }

        Statement select_deleted(db, R"SQL(
            SELECT file_id FROM tree_entries_v2
            WHERE change_type IS NULL OR last_seen_timestamp < ?
        )SQL");
        select_deleted.bind(1, now_timestamp - 3600.0);
        std::vector<std::string> deleted_ids;
        while (select_deleted.step()) {
            const unsigned char* value = sqlite3_column_text(select_deleted.get(), 0);
            deleted_ids.emplace_back(value ? reinterpret_cast<const char*>(value) : "");
        }

        Statement mark_deleted(db, R"SQL(
            UPDATE tree_entries_v2
            SET change_type = 'DELETED', updated_at = CURRENT_TIMESTAMP
            WHERE file_id = ?
        )SQL");
        for (const std::string& id : deleted_ids) {
            mark_deleted.bind(1, id);
            mark_deleted.execute();
        }
        stats.deleted = static_cast<std::int64_t>(deleted_ids.size());

        checkSqlite(sqlite3_exec(db, "COMMIT", nullptr, nullptr, nullptr), db, "Committing updates");
        return stats;
    }

    fs::path export_changes(double since_hours = 24) {
        sqlite3* db = connect();
        const double since = currentTimestamp() - (since_hours * 3600.0);

        Statement query(db, R"SQL(
            SELECT * FROM tree_entries_v2
            WHERE change_type IN ('NEW', 'MODIFIED', 'MOVED', 'DELETED')
            AND last_seen_timestamp > ?
            ORDER BY last_seen_timestamp DESC
        )SQL");
        query.bind(1, since);

        std::vector<std::string> rows;
        const int column_count = sqlite3_column_count(query.get());
        while (query.step()) {
            std::ostringstream object;
            object << "  {\n";
            for (int i = 0; i < column_count; ++i) {
                const char* name = sqlite3_column_name(query.get(), i);
                object << "    \"" << jsonEscape(name ? name : "") << "\": ";

                switch (sqlite3_column_type(query.get(), i)) {
                    case SQLITE_INTEGER:
                        object << sqlite3_column_int64(query.get(), i);
                        break;
                    case SQLITE_FLOAT:
                        object << std::setprecision(15) << sqlite3_column_double(query.get(), i);
                        break;
                    case SQLITE_TEXT: {
                        const unsigned char* text = sqlite3_column_text(query.get(), i);
                        object << "\"" << jsonEscape(text
                            ? reinterpret_cast<const char*>(text) : "") << "\"";
                        break;
                    }
                    case SQLITE_BLOB: {
                        const void* blob = sqlite3_column_blob(query.get(), i);
                        int bytes = sqlite3_column_bytes(query.get(), i);
                        std::string value(static_cast<const char*>(blob),
                                          static_cast<std::size_t>(bytes));
                        object << "\"" << jsonEscape(value) << "\"";
                        break;
                    }
                    case SQLITE_NULL:
                    default:
                        object << "null";
                        break;
                }
                if (i + 1 < column_count) object << ",";
                object << "\n";
            }
            object << "  }";
            rows.push_back(object.str());
        }

        fs::path export_file = WORKSPACE /
            ("tree_changes_last_" + formatHours(since_hours) + "h.json");
        std::ofstream output(export_file);
        if (!output) throw std::runtime_error("Could not open export file: " + export_file.string());

        output << "[";
        if (!rows.empty()) output << "\n";
        for (std::size_t i = 0; i < rows.size(); ++i) {
            output << rows[i];
            if (i + 1 < rows.size()) output << ",";
            output << "\n";
        }
        output << "]\n";

        std::cout << "✅ Änderungen exportiert: " << export_file.string()
                  << " (" << rows.size() << " Einträge)\n";
        return export_file;
    }

private:
    static double currentTimestamp() {
        using namespace std::chrono;
        return duration<double>(system_clock::now().time_since_epoch()).count();
    }

    static std::string formatHours(double hours) {
        if (std::floor(hours) == hours) {
            return std::to_string(static_cast<long long>(hours));
        }
        std::ostringstream out;
        out << std::setprecision(15) << hours;
        return out.str();
    }

    fs::path db_path_;
    sqlite3* conn_;
};

int main() {
    try {
        std::cout << std::string(60, '=') << "\n";
        std::cout << "TREE INDEXER v2 - Erweitertes Tracking\n";
        std::cout << std::string(60, '=') << "\n";

        TreeIndexerV2 indexer;
        indexer.init_schema_v2();

        std::cout << "\n--- Scanning Workspace ---\n";
        std::vector<Entry> entries = indexer.scan_directory_detailed(
            "/home/openclaw/.openclaw/workspace/", 8);
        std::cout << "Gefunden: " << entries.size() << " Einträge\n";

        std::cout << "\n--- Aktualisiere Datenbank ---\n";
        Stats stats = indexer.update_database(entries);
        std::cout << "Statistiken:\n";
        std::cout << "  NEU:        " << stats.added << "\n";
        std::cout << "  MODIFIED:   " << stats.modified << "\n";
        std::cout << "  MOVED:      " << stats.moved << "\n";
        std::cout << "  UNCHANGED:  " << stats.unchanged << "\n";
        std::cout << "  DELETED:    " << stats.deleted << "\n";

        std::cout << "\n--- Exportiere Änderungen (24h) ---\n";
        indexer.export_changes(24);

        std::cout << "\n" << std::string(60, '=') << "\n";
        std::cout << "TREE INDEXING ABGESCHLOSSEN\n";
        std::cout << std::string(60, '=') << "\n";
        return 0;
    } catch (const std::exception& error) {
        std::cerr << error.what() << "\n";
        return 1;
    }
}
