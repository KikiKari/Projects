// abstraction-provenance: {"artifact_sha256": "8cf08a917abe67a658e511835908a533da36056e0a261583191c6bc1c9f3fc6b", "source_sha256": "608898d3550bce910de6fb0858418c63a5929290a52ba93e7f19f6be370b8c25", "target_language": "cpp"}
// tree_indexer.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway1:scripts/tree_indexer.py
// auch in: OpenClaw@gateway2:scripts/tree_indexer.py
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#include <sqlite3.h>

#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>

#include <algorithm>
#include <chrono>
#include <cctype>
#include <cerrno>
#include <filesystem>
#include <iostream>
#include <optional>
#include <stdexcept>
#include <string>
#include <tuple>
#include <vector>

namespace fs = std::filesystem;

static const fs::path WORKSPACE = "/home/openclaw/.openclaw/workspace";
static const fs::path DB_DIR = WORKSPACE / "db";

struct Entry {
    std::string name;
    std::string type;
    int depth;
    std::string line;
};

static std::string trim(const std::string& value) {
    const auto first = std::find_if_not(value.begin(), value.end(), [](unsigned char c) {
        return std::isspace(c);
    });
    const auto last = std::find_if_not(value.rbegin(), value.rend(), [](unsigned char c) {
        return std::isspace(c);
    }).base();

    if (first >= last) {
        return {};
    }
    return std::string(first, last);
}

static std::size_t countOccurrences(const std::string& value, const std::string& needle) {
    std::size_t count = 0;
    std::size_t position = 0;
    while ((position = value.find(needle, position)) != std::string::npos) {
        ++count;
        position += needle.size();
    }
    return count;
}

static void checkSqlite(int result, sqlite3* db) {
    if (result != SQLITE_OK && result != SQLITE_DONE && result != SQLITE_ROW) {
        throw std::runtime_error(db ? sqlite3_errmsg(db) : "SQLite error");
    }
}

static void bindText(sqlite3_stmt* statement, int index, const std::string& value, sqlite3* db) {
    checkSqlite(sqlite3_bind_text(statement, index, value.c_str(),
                                  static_cast<int>(value.size()), SQLITE_TRANSIENT), db);
}

static std::string columnValue(sqlite3_stmt* statement, int column) {
    const unsigned char* value = sqlite3_column_text(statement, column);
    if (!value) {
        return {};
    }
    return reinterpret_cast<const char*>(value);
}

static void writeCsvField(std::ostream& output, const std::string& value) {
    const bool quote = value.find_first_of(",\"\r\n") != std::string::npos;
    if (!quote) {
        output << value;
        return;
    }

    output << '"';
    for (char c : value) {
        if (c == '"') {
            output << "\"\"";
        } else {
            output << c;
        }
    }
    output << '"';
}

class TreeIndexer {
public:
    TreeIndexer() : db_path_(DB_DIR / "tree.db"), conn_(nullptr) {}

    ~TreeIndexer() {
        if (conn_) {
            sqlite3_close(conn_);
        }
    }

    sqlite3* connect() {
        if (conn_) {
            sqlite3_close(conn_);
            conn_ = nullptr;
        }

        const int result = sqlite3_open(db_path_.string().c_str(), &conn_);
        if (result != SQLITE_OK) {
            const std::string message = conn_ ? sqlite3_errmsg(conn_) : "Unable to open database";
            if (conn_) {
                sqlite3_close(conn_);
                conn_ = nullptr;
            }
            throw std::runtime_error(message);
        }
        return conn_;
    }

    std::optional<std::string> run_tree(const std::string& root_path, int max_depth) {
        try {
            int pipe_fds[2];
            if (pipe(pipe_fds) == -1) {
                throw std::runtime_error(std::string("pipe failed: ") + std::strerror(errno));
            }

            const pid_t pid = fork();
            if (pid == -1) {
                const int saved_errno = errno;
                close(pipe_fds[0]);
                close(pipe_fds[1]);
                throw std::runtime_error(std::string("fork failed: ") + std::strerror(saved_errno));
            }

            if (pid == 0) {
                close(pipe_fds[0]);
                if (dup2(pipe_fds[1], STDOUT_FILENO) == -1) {
                    _exit(127);
                }
                close(pipe_fds[1]);

                const int null_fd = open("/dev/null", O_WRONLY);
                if (null_fd != -1) {
                    dup2(null_fd, STDERR_FILENO);
                    close(null_fd);
                }

                const std::string depth = std::to_string(max_depth);
                char* const argv[] = {
                    const_cast<char*>("tree"),
                    const_cast<char*>("-a"),
                    const_cast<char*>("-L"),
                    const_cast<char*>(depth.c_str()),
                    const_cast<char*>(root_path.c_str()),
                    nullptr
                };
                execvp("tree", argv);
                _exit(127);
            }

            close(pipe_fds[1]);
            const int flags = fcntl(pipe_fds[0], F_GETFL, 0);
            if (flags != -1) {
                fcntl(pipe_fds[0], F_SETFL, flags | O_NONBLOCK);
            }

            std::string output;
            const auto deadline = std::chrono::steady_clock::now() + std::chrono::seconds(30);
            bool child_finished = false;
            bool pipe_finished = false;
            int status = 0;

            while (!child_finished || !pipe_finished) {
                const auto now = std::chrono::steady_clock::now();
                if (now >= deadline && !child_finished) {
                    kill(pid, SIGKILL);
                    waitpid(pid, &status, 0);
                    close(pipe_fds[0]);
                    throw std::runtime_error("Command timed out after 30 seconds");
                }

                int timeout_ms = 100;
                if (!child_finished) {
                    const auto remaining =
                        std::chrono::duration_cast<std::chrono::milliseconds>(deadline - now).count();
                    timeout_ms = static_cast<int>(std::max<long long>(0, std::min<long long>(100, remaining)));
                }

                struct pollfd descriptor;
                descriptor.fd = pipe_fds[0];
                descriptor.events = POLLIN | POLLHUP;
                descriptor.revents = 0;
                poll(&descriptor, 1, timeout_ms);

                char buffer[8192];
                while (!pipe_finished) {
                    const ssize_t bytes = read(pipe_fds[0], buffer, sizeof(buffer));
                    if (bytes > 0) {
                        output.append(buffer, static_cast<std::size_t>(bytes));
                    } else if (bytes == 0) {
                        pipe_finished = true;
                    } else if (errno == EAGAIN || errno == EWOULDBLOCK) {
                        break;
                    } else if (errno == EINTR) {
                        continue;
                    } else {
                        pipe_finished = true;
                    }
                }

                if (!child_finished) {
                    const pid_t wait_result = waitpid(pid, &status, WNOHANG);
                    if (wait_result == pid) {
                        child_finished = true;
                    } else if (wait_result == -1 && errno != EINTR) {
                        child_finished = true;
                    }
                }
            }

            close(pipe_fds[0]);
            return output;
        } catch (const std::exception& error) {
            std::cout << "❌ Fehler bei tree " << root_path << ": " << error.what() << '\n';
            return std::nullopt;
        }
    }

    std::vector<Entry> parse_tree_output(const std::string& tree_output, const std::string&) {
        std::vector<Entry> entries;
        const std::string stripped = trim(tree_output);
        std::size_t start = 0;

        while (start <= stripped.size()) {
            const std::size_t end = stripped.find('\n', start);
            const std::string line = stripped.substr(
                start, end == std::string::npos ? std::string::npos : end - start);

            std::size_t position = 0;
            while (position < line.size()) {
                if (line.compare(position, std::string("│").size(), "│") == 0) {
                    position += std::string("│").size();
                } else if (line[position] == ' ') {
                    ++position;
                } else {
                    break;
                }
            }

            bool matched = false;
            if (line.compare(position, std::string("├── ").size(), "├── ") == 0) {
                position += std::string("├── ").size();
                matched = true;
            } else if (line.compare(position, std::string("└── ").size(), "└── ") == 0) {
                position += std::string("└── ").size();
                matched = true;
            }

            if (matched && position < line.size()) {
                std::string name = trim(line.substr(position));
                int depth = static_cast<int>(
                    countOccurrences(line, "│") + countOccurrences(line, "    "));

                std::string type;
                if (!name.empty() && name.back() == '/') {
                    type = "directory";
                    name.pop_back();
                } else if (name.find(" -> ") != std::string::npos) {
                    type = "symlink";
                    name = name.substr(0, name.find(" -> "));
                } else {
                    type = "file";
                }

                entries.push_back({name, type, depth, line});
            }

            if (end == std::string::npos) {
                break;
            }
            start = end + 1;
        }

        return entries;
    }

    std::optional<long long> save_to_db(const std::string& root_path, int max_depth,
                                        const std::vector<Entry>& entries) {
        sqlite3* db = connect();
        sqlite3_stmt* statement = nullptr;

        int total_files = 0;
        int total_dirs = 0;
        int total_symlinks = 0;
        for (const auto& entry : entries) {
            if (entry.type == "file") {
                ++total_files;
            } else if (entry.type == "directory") {
                ++total_dirs;
            } else if (entry.type == "symlink") {
                ++total_symlinks;
            }
        }

        const char* scan_sql =
            "INSERT INTO tree_scans "
            "(root_path, max_depth, total_files, total_dirs, total_symlinks) "
            "VALUES (?,?,?,?,?)";
        checkSqlite(sqlite3_prepare_v2(db, scan_sql, -1, &statement, nullptr), db);

        bindText(statement, 1, root_path, db);
        checkSqlite(sqlite3_bind_int(statement, 2, max_depth), db);
        checkSqlite(sqlite3_bind_int(statement, 3, total_files), db);
        checkSqlite(sqlite3_bind_int(statement, 4, total_dirs), db);
        checkSqlite(sqlite3_bind_int(statement, 5, total_symlinks), db);
        checkSqlite(sqlite3_step(statement), db);
        sqlite3_finalize(statement);
        statement = nullptr;

        const long long scan_id = sqlite3_last_insert_rowid(db);

        const char* entry_sql =
            "INSERT INTO tree_entries "
            "(root_path, relative_path, name, type, depth, parent_path, size) "
            "VALUES (?,?,?,?,?,?,0)";
        checkSqlite(sqlite3_prepare_v2(db, entry_sql, -1, &statement, nullptr), db);

        for (const auto& entry : entries) {
            bindText(statement, 1, root_path, db);
            bindText(statement, 2, entry.name, db);
            bindText(statement, 3, entry.name, db);
            bindText(statement, 4, entry.type, db);
            checkSqlite(sqlite3_bind_int(statement, 5, entry.depth), db);
            bindText(statement, 6, root_path, db);
            checkSqlite(sqlite3_step(statement), db);
            checkSqlite(sqlite3_reset(statement), db);
            checkSqlite(sqlite3_clear_bindings(statement), db);
        }

        sqlite3_finalize(statement);
        checkSqlite(sqlite3_exec(db, "COMMIT", nullptr, nullptr, nullptr), db);

        std::cout << "✅ " << entries.size() << " Einträge gespeichert für " << root_path << '\n';
        return scan_id;
    }

    std::optional<long long> index_directory(const std::string& root_path, int max_depth) {
        std::cout << "\n--- Indexiere: " << root_path << " (Depth: " << max_depth << ") ---\n";
        const auto tree_output = run_tree(root_path, max_depth);

        if (tree_output && !tree_output->empty()) {
            const auto entries = parse_tree_output(*tree_output, root_path);
            if (!entries.empty()) {
                return save_to_db(root_path, max_depth, entries);
            }
        }
        return std::nullopt;
    }

    std::optional<fs::path> export_csv() {
        sqlite3* db = connect();
        sqlite3_stmt* statement = nullptr;
        checkSqlite(sqlite3_prepare_v2(
                        db, "SELECT * FROM tree_entries ORDER BY root_path, depth, name",
                        -1, &statement, nullptr),
                    db);

        std::vector<std::vector<std::string>> rows;
        std::vector<std::string> columns;
        const int column_count = sqlite3_column_count(statement);
        for (int column = 0; column < column_count; ++column) {
            columns.emplace_back(sqlite3_column_name(statement, column));
        }

        int result;
        while ((result = sqlite3_step(statement)) == SQLITE_ROW) {
            std::vector<std::string> row;
            for (int column = 0; column < column_count; ++column) {
                row.push_back(columnValue(statement, column));
            }
            rows.push_back(std::move(row));
        }
        checkSqlite(result, db);
        sqlite3_finalize(statement);

        if (rows.empty()) {
            std::cout << "⚠️ Keine Tree-Daten vorhanden\n";
            return std::nullopt;
        }

        const fs::path csv_path = WORKSPACE / "export_tree_all.csv";
        std::ofstream output(csv_path, std::ios::out | std::ios::trunc);
        for (std::size_t i = 0; i < columns.size(); ++i) {
            if (i) output << ',';
            writeCsvField(output, columns[i]);
        }
        output << '\n';

        for (const auto& row : rows) {
            for (std::size_t i = 0; i < row.size(); ++i) {
                if (i) output << ',';
                writeCsvField(output, row[i]);
            }
            output << '\n';
        }

        std::cout << "✅ Tree CSV exportiert: " << csv_path.string()
                  << " (" << rows.size() << " Einträge)\n";
        return csv_path;
    }

    std::vector<std::tuple<std::string, fs::path, std::size_t>> export_by_root() {
        sqlite3* db = connect();
        sqlite3_stmt* statement = nullptr;
        checkSqlite(sqlite3_prepare_v2(
                        db, "SELECT DISTINCT root_path FROM tree_entries",
                        -1, &statement, nullptr),
                    db);

        std::vector<std::string> roots;
        int result;
        while ((result = sqlite3_step(statement)) == SQLITE_ROW) {
            roots.push_back(columnValue(statement, 0));
        }
        checkSqlite(result, db);
        sqlite3_finalize(statement);

        std::vector<std::tuple<std::string, fs::path, std::size_t>> exports;
        for (const auto& root_path : roots) {
            std::string safe_name = root_path;
            std::replace(safe_name.begin(), safe_name.end(), '/', '_');
            safe_name.erase(std::remove(safe_name.begin(), safe_name.end(), '.'), safe_name.end());
            const fs::path csv_path = WORKSPACE / ("export_tree" + safe_name + ".csv");

            checkSqlite(sqlite3_prepare_v2(
                            db,
                            "SELECT * FROM tree_entries WHERE root_path = ? ORDER BY depth, name",
                            -1, &statement, nullptr),
                        db);
            bindText(statement, 1, root_path, db);

            std::vector<std::vector<std::string>> rows;
            std::vector<std::string> columns;
            const int column_count = sqlite3_column_count(statement);
            for (int column = 0; column < column_count; ++column) {
                columns.emplace_back(sqlite3_column_name(statement, column));
            }

            while ((result = sqlite3_step(statement)) == SQLITE_ROW) {
                std::vector<std::string> row;
                for (int column = 0; column < column_count; ++column) {
                    row.push_back(columnValue(statement, column));
                }
                rows.push_back(std::move(row));
            }
            checkSqlite(result, db);
            sqlite3_finalize(statement);
            statement = nullptr;

            std::ofstream output(csv_path, std::ios::out | std::ios::trunc);
            for (std::size_t i = 0; i < columns.size(); ++i) {
                if (i) output << ',';
                writeCsvField(output, columns[i]);
            }
            output << '\n';

            for (const auto& row : rows) {
                for (std::size_t i = 0; i < row.size(); ++i) {
                    if (i) output << ',';
                    writeCsvField(output, row[i]);
                }
                output << '\n';
            }

            exports.emplace_back(root_path, csv_path, rows.size());
            std::cout << "✅ Export " << root_path << ": " << csv_path.string()
                      << " (" << rows.size() << " Einträge)\n";
        }

        return exports;
    }

private:
    fs::path db_path_;
    sqlite3* conn_;
};

int main() {
    std::cout << std::string(60, '=') << '\n';
    std::cout << "TREE INDEXER\n";
    std::cout << std::string(60, '=') << '\n';

    TreeIndexer indexer;

    // 1. /home/openclaw/ mit depth 3
    indexer.index_directory("/home/openclaw/", 3);

    // 2. Workspace mit depth 6
    indexer.index_directory("/home/openclaw/.openclaw/workspace/", 6);

    // Exporte erstellen
    std::cout << "\n--- Exporte ---\n";
    indexer.export_csv();
    indexer.export_by_root();

    std::cout << "\n" << std::string(60, '=') << '\n';
    std::cout << "TREE INDEXIERUNG ABGESCHLOSSEN\n";
    std::cout << std::string(60, '=') << '\n';

    return 0;
}
