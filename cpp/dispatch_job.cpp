// abstraction-provenance: {"artifact_sha256": "b758db2c245230c01e166d3e74236b1423883ba9876744868741786dc1909441", "source_sha256": "128b137e5c7d86f81ea7fdb61718540c70e4ed38de4430ae6a23a5739962c024", "target_language": "cpp"}
// dispatch_job.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway2:skills/multi-nodes-utils/scripts/dispatch_job.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

#include <algorithm>
#include <cerrno>
#include <chrono>
#include <csignal>
#include <cstring>
#include <filesystem>
#include <fcntl.h>
#include <iostream>
#include <map>
#include <optional>
#include <string>
#include <sys/types.h>
#include <sys/wait.h>
#include <thread>
#include <unistd.h>
#include <vector>

namespace fs = std::filesystem;

struct Node {
    bool always_available;
    std::string capacity;
    int priority;
    std::string device;
};

static const std::map<std::string, Node> NODES = {
    {"node1", {true, "medium", 2, ""}},
    {"node2", {true, "medium", 3, ""}},
    {"node3", {false, "medium", 4, ""}},
    {"node5", {false, "low", 5, "Redmi Note 11S"}},
    {"node7", {true, "high", 1, ""}},
};

struct CommandResult {
    bool launched = false;
    bool timed_out = false;
    int return_code = -1;
    std::string stdout_text;
};

static std::string read_file(const std::string& path) {
    int fd = open(path.c_str(), O_RDONLY);
    if (fd < 0) {
        return "";
    }

    std::string contents;
    char buffer[4096];
    ssize_t count;
    while ((count = read(fd, buffer, sizeof(buffer))) > 0) {
        contents.append(buffer, static_cast<std::size_t>(count));
    }
    close(fd);
    return contents;
}

static CommandResult run_command(const std::vector<std::string>& args, int timeout_seconds) {
    CommandResult result;

    char output_template[] = "/tmp/dispatch_job_stdout_XXXXXX";
    int output_fd = mkstemp(output_template);
    if (output_fd < 0) {
        return result;
    }
    close(output_fd);

    char error_template[] = "/tmp/dispatch_job_stderr_XXXXXX";
    int error_fd = mkstemp(error_template);
    if (error_fd < 0) {
        unlink(output_template);
        return result;
    }
    close(error_fd);

    int exec_pipe[2];
    if (pipe(exec_pipe) != 0) {
        unlink(output_template);
        unlink(error_template);
        return result;
    }
    fcntl(exec_pipe[1], F_SETFD, FD_CLOEXEC);

    pid_t pid = fork();
    if (pid < 0) {
        close(exec_pipe[0]);
        close(exec_pipe[1]);
        unlink(output_template);
        unlink(error_template);
        return result;
    }

    if (pid == 0) {
        close(exec_pipe[0]);

        int out = open(output_template, O_WRONLY | O_TRUNC);
        int err = open(error_template, O_WRONLY | O_TRUNC);
        if (out < 0 || err < 0 || dup2(out, STDOUT_FILENO) < 0 ||
            dup2(err, STDERR_FILENO) < 0) {
            int error = errno;
            (void)write(exec_pipe[1], &error, sizeof(error));
            _exit(127);
        }
        close(out);
        close(err);

        std::vector<char*> argv;
        argv.reserve(args.size() + 1);
        for (const auto& arg : args) {
            argv.push_back(const_cast<char*>(arg.c_str()));
        }
        argv.push_back(nullptr);

        execvp(argv[0], argv.data());
        int error = errno;
        (void)write(exec_pipe[1], &error, sizeof(error));
        _exit(127);
    }

    close(exec_pipe[1]);

    int exec_error = 0;
    ssize_t exec_read;
    do {
        exec_read = read(exec_pipe[0], &exec_error, sizeof(exec_error));
    } while (exec_read < 0 && errno == EINTR);
    close(exec_pipe[0]);

    if (exec_read > 0) {
        int status;
        while (waitpid(pid, &status, 0) < 0 && errno == EINTR) {
        }
        unlink(output_template);
        unlink(error_template);
        return result;
    }
    result.launched = true;

    const auto deadline = std::chrono::steady_clock::now() +
                          std::chrono::seconds(timeout_seconds);
    int status = 0;
    while (true) {
        pid_t waited = waitpid(pid, &status, WNOHANG);
        if (waited == pid) {
            break;
        }
        if (waited < 0) {
            if (errno == EINTR) {
                continue;
            }
            result.launched = false;
            unlink(output_template);
            unlink(error_template);
            return result;
        }
        if (std::chrono::steady_clock::now() >= deadline) {
            result.timed_out = true;
            kill(pid, SIGKILL);
            while (waitpid(pid, &status, 0) < 0 && errno == EINTR) {
            }
            break;
        }
        std::this_thread::sleep_for(std::chrono::milliseconds(10));
    }

    if (!result.timed_out) {
        if (WIFEXITED(status)) {
            result.return_code = WEXITSTATUS(status);
        } else if (WIFSIGNALED(status)) {
            result.return_code = 128 + WTERMSIG(status);
        }
    }

    result.stdout_text = read_file(output_template);
    unlink(output_template);
    unlink(error_template);
    return result;
}

static std::string lowercase(std::string value) {
    std::transform(value.begin(), value.end(), value.begin(),
                   [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
    return value;
}

struct DispatchInfo {
    std::string job;
    std::string weight;
    std::string selected_node;
    std::vector<std::string> target_langs;
    std::string status;
};

class JobDispatcher {
public:
    std::string get_job_weight(const fs::path& script_path,
                               std::size_t target_langs_count = 1) const {
        if (!fs::exists(script_path)) {
            return "medium";
        }

        const auto script_size = fs::file_size(script_path);
        const auto total_work = script_size * target_langs_count;

        if (total_work > 50000) {
            return "heavy";
        } else if (total_work > 10000) {
            return "medium";
        }
        return "light";
    }

    std::string select_node(const std::string& job_weight) const {
        std::vector<std::string> preferred;

        if (job_weight == "heavy") {
            preferred = {"node7", "node2", "node1"};
        } else if (job_weight == "medium") {
            preferred = {"node2", "node1", "node7"};
        } else {
            preferred = {"node5", "node1", "node2"};
        }

        for (const auto& node_id : preferred) {
            if (check_node_available(node_id)) {
                return node_id;
            }
        }
        return "node1";
    }

    bool check_node_available(const std::string& node_id) const {
        auto it = NODES.find(node_id);
        if (it == NODES.end()) {
            return false;
        }

        const Node& node = it->second;
        if (!node.always_available) {
            if (node_id == "node5") {
                return check_mobile_online();
            }
            return false;
        }

        try {
            CommandResult result =
                run_command({"openclaw", "nodes", "status", node_id}, 3);
            return result.launched && !result.timed_out && result.return_code == 0;
        } catch (...) {
            return node.always_available;
        }
    }

    bool check_mobile_online() const {
        try {
            CommandResult result =
                run_command({"openclaw", "nodes", "status", "node5"}, 5);
            return result.launched && !result.timed_out && result.return_code == 0 &&
                   lowercase(result.stdout_text).find("online") != std::string::npos;
        } catch (...) {
            return false;
        }
    }

    DispatchInfo dispatch(const fs::path& job_script,
                          const std::optional<std::vector<std::string>>& target_langs =
                              std::nullopt) const {
        std::vector<std::string> langs =
            target_langs.value_or(std::vector<std::string>{"perl5"});
        std::string weight = get_job_weight(job_script, langs.size());
        std::string selected_node = select_node(weight);

        return {job_script.string(), weight, selected_node, langs, "dispatched"};
    }
};

static std::vector<std::string> split_commas(const std::string& value) {
    std::vector<std::string> parts;
    std::size_t start = 0;
    while (true) {
        std::size_t comma = value.find(',', start);
        if (comma == std::string::npos) {
            parts.push_back(value.substr(start));
            break;
        }
        parts.push_back(value.substr(start, comma - start));
        start = comma + 1;
    }
    return parts;
}

static std::string join(const std::vector<std::string>& values,
                        const std::string& separator) {
    std::string result;
    for (std::size_t i = 0; i < values.size(); ++i) {
        if (i != 0) {
            result += separator;
        }
        result += values[i];
    }
    return result;
}

static void print_usage(const char* program) {
    std::cerr << "usage: " << program
              << " --job JOB [--langs LANGS] [--weight {light,medium,heavy}] [--execute]\n"
              << "Dispatch job to optimal node\n";
}

int main(int argc, char* argv[]) {
    std::string job_argument;
    std::string langs_argument = "perl5";
    std::optional<std::string> forced_weight;
    bool execute = false;
    bool have_job = false;

    for (int i = 1; i < argc; ++i) {
        std::string arg = argv[i];

        if (arg == "--help" || arg == "-h") {
            print_usage(argv[0]);
            return 0;
        } else if (arg == "--execute" || arg == "-x") {
            execute = true;
        } else if (arg == "--job" || arg == "-j" ||
                   arg == "--langs" || arg == "-l" ||
                   arg == "--weight" || arg == "-w") {
            if (i + 1 >= argc) {
                std::cerr << "error: argument " << arg << ": expected one argument\n";
                print_usage(argv[0]);
                return 2;
            }

            std::string value = argv[++i];
            if (arg == "--job" || arg == "-j") {
                job_argument = value;
                have_job = true;
            } else if (arg == "--langs" || arg == "-l") {
                langs_argument = value;
            } else {
                if (value != "light" && value != "medium" && value != "heavy") {
                    std::cerr << "error: argument " << arg
                              << ": invalid choice: '" << value
                              << "' (choose from 'light', 'medium', 'heavy')\n";
                    return 2;
                }
                forced_weight = value;
            }
        } else {
            std::cerr << "error: unrecognized arguments: " << arg << '\n';
            print_usage(argv[0]);
            return 2;
        }
    }

    if (!have_job) {
        std::cerr << "error: the following arguments are required: --job/-j\n";
        print_usage(argv[0]);
        return 2;
    }

    fs::path job_path(job_argument);
    if (!fs::exists(job_path)) {
        std::cout << "❌ Job not found: " << job_path.string() << '\n';
        return 1;
    }

    JobDispatcher dispatcher;
    std::vector<std::string> target_langs = split_commas(langs_argument);

    std::string weight = forced_weight
                             ? *forced_weight
                             : dispatcher.get_job_weight(job_path, target_langs.size());
    std::string selected_node = dispatcher.select_node(weight);

    std::cout << "📦 Job Dispatch Information\n";
    std::cout << std::string(50, '=') << '\n';
    std::cout << "Job: " << job_path.string() << '\n';
    std::cout << "Size: " << fs::file_size(job_path) << " bytes\n";
    std::cout << "Target langs: " << join(target_langs, ", ") << '\n';
    std::cout << "Job weight: " << weight << '\n';
    std::cout << "Selected node: " << selected_node << '\n';
    std::cout << std::string(50, '=') << '\n';

    if (execute) {
        std::cout << "\n🚀 Executing on " << selected_node << "...\n";
        std::cout << "(Remote execution not yet implemented)\n";
    } else {
        std::cout << "\n💡 To execute: " << argv[0] << " --job " << job_argument
                  << " --execute\n";
    }

    return 0;
}
