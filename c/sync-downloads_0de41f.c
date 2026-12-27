// abstraction-provenance: {"artifact_sha256": "daaa2da186b2a500822f388b4633fce34a6c9bee365154deb109c6588a026dc6", "source_sha256": "0de41fb59da23f15310f07878119b066efde625f75df499c4b9f106a89e06976", "target_language": "c"}
// sync-downloads.py — portiert nach c
// Quelle: python, Projects@TikTok-Live-Companion:site/scripts/sync-downloads.py
// Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

typedef struct {
    uint32_t state[8];
    uint64_t bit_count;
    unsigned char buffer[64];
    size_t buffer_length;
} Sha256;

static const uint32_t sha256_k[64] = {
    0x428a2f98U, 0x71374491U, 0xb5c0fbcfU, 0xe9b5dba5U, 0x3956c25bU, 0x59f111f1U, 0x923f82a4U,
    0xab1c5ed5U, 0xd807aa98U, 0x12835b01U, 0x243185beU, 0x550c7dc3U, 0x72be5d74U, 0x80deb1feU,
    0x9bdc06a7U, 0xc19bf174U, 0xe49b69c1U, 0xefbe4786U, 0x0fc19dc6U, 0x240ca1ccU, 0x2de92c6fU,
    0x4a7484aaU, 0x5cb0a9dcU, 0x76f988daU, 0x983e5152U, 0xa831c66dU, 0xb00327c8U, 0xbf597fc7U,
    0xc6e00bf3U, 0xd5a79147U, 0x06ca6351U, 0x14292967U, 0x27b70a85U, 0x2e1b2138U, 0x4d2c6dfcU,
    0x53380d13U, 0x650a7354U, 0x766a0abbU, 0x81c2c92eU, 0x92722c85U, 0xa2bfe8a1U, 0xa81a664bU,
    0xc24b8b70U, 0xc76c51a3U, 0xd192e819U, 0xd6990624U, 0xf40e3585U, 0x106aa070U, 0x19a4c116U,
    0x1e376c08U, 0x2748774cU, 0x34b0bcb5U, 0x391c0cb3U, 0x4ed8aa4aU, 0x5b9cca4fU, 0x682e6ff3U,
    0x748f82eeU, 0x78a5636fU, 0x84c87814U, 0x8cc70208U, 0x90befffaU, 0xa4506cebU, 0xbef9a3f7U,
    0xc67178f2U
};

static uint32_t rotate_right(uint32_t value, unsigned int bits) {
    return (value >> bits) | (value << (32U - bits));
}

static void sha256_transform(Sha256 *ctx, const unsigned char block[64]) {
    uint32_t w[64];
    for (int i = 0; i < 16; ++i) {
        w[i] = ((uint32_t)block[i * 4] << 24) |
               ((uint32_t)block[i * 4 + 1] << 16) |
               ((uint32_t)block[i * 4 + 2] << 8) |
               (uint32_t)block[i * 4 + 3];
    }
    for (int i = 16; i < 64; ++i) {
        uint32_t s0 = rotate_right(w[i - 15], 7) ^ rotate_right(w[i - 15], 18) ^ (w[i - 15] >> 3);
        uint32_t s1 = rotate_right(w[i - 2], 17) ^ rotate_right(w[i - 2], 19) ^ (w[i - 2] >> 10);
        w[i] = w[i - 16] + s0 + w[i - 7] + s1;
    }

    uint32_t a = ctx->state[0], b = ctx->state[1], c = ctx->state[2], d = ctx->state[3];
    uint32_t e = ctx->state[4], f = ctx->state[5], g = ctx->state[6], h = ctx->state[7];

    for (int i = 0; i < 64; ++i) {
        uint32_t s1 = rotate_right(e, 6) ^ rotate_right(e, 11) ^ rotate_right(e, 25);
        uint32_t choice = (e & f) ^ (~e & g);
        uint32_t temp1 = h + s1 + choice + sha256_k[i] + w[i];
        uint32_t s0 = rotate_right(a, 2) ^ rotate_right(a, 13) ^ rotate_right(a, 22);
        uint32_t majority = (a & b) ^ (a & c) ^ (b & c);
        uint32_t temp2 = s0 + majority;
        h = g;
        g = f;
        f = e;
        e = d + temp1;
        d = c;
        c = b;
        b = a;
        a = temp1 + temp2;
    }

    ctx->state[0] += a;
    ctx->state[1] += b;
    ctx->state[2] += c;
    ctx->state[3] += d;
    ctx->state[4] += e;
    ctx->state[5] += f;
    ctx->state[6] += g;
    ctx->state[7] += h;
}

static void sha256_init(Sha256 *ctx) {
    static const uint32_t initial[8] = {
        0x6a09e667U, 0xbb67ae85U, 0x3c6ef372U, 0xa54ff53aU,
        0x510e527fU, 0x9b05688cU, 0x1f83d9abU, 0x5be0cd19U
    };
    memcpy(ctx->state, initial, sizeof(initial));
    ctx->bit_count = 0;
    ctx->buffer_length = 0;
}

static void sha256_update(Sha256 *ctx, const unsigned char *data, size_t length) {
    ctx->bit_count += (uint64_t)length * 8U;
    while (length > 0) {
        size_t available = sizeof(ctx->buffer) - ctx->buffer_length;
        size_t amount = length < available ? length : available;
        memcpy(ctx->buffer + ctx->buffer_length, data, amount);
        ctx->buffer_length += amount;
        data += amount;
        length -= amount;
        if (ctx->buffer_length == sizeof(ctx->buffer)) {
            sha256_transform(ctx, ctx->buffer);
            ctx->buffer_length = 0;
        }
    }
}

static void sha256_final(Sha256 *ctx, unsigned char digest[32]) {
    uint64_t original_bit_count = ctx->bit_count;
    unsigned char marker = 0x80;
    sha256_update(ctx, &marker, 1);
    unsigned char zero = 0;
    while (ctx->buffer_length != 56) {
        sha256_update(ctx, &zero, 1);
    }
    unsigned char length_bytes[8];
    for (int i = 0; i < 8; ++i) {
        length_bytes[7 - i] = (unsigned char)(original_bit_count >> (i * 8));
    }
    sha256_update(ctx, length_bytes, sizeof(length_bytes));

    for (int i = 0; i < 8; ++i) {
        digest[i * 4] = (unsigned char)(ctx->state[i] >> 24);
        digest[i * 4 + 1] = (unsigned char)(ctx->state[i] >> 16);
        digest[i * 4 + 2] = (unsigned char)(ctx->state[i] >> 8);
        digest[i * 4 + 3] = (unsigned char)ctx->state[i];
    }
}

static void fail(const char *message) {
    fprintf(stderr, "%s\n", message);
    exit(1);
}

static void fail_errno(const char *operation, const char *path) {
    fprintf(stderr, "%s %s: %s\n", operation, path, strerror(errno));
    exit(1);
}

static char *join_path(const char *left, const char *right) {
    size_t left_length = strlen(left);
    size_t right_length = strlen(right);
    int needs_slash = left_length > 0 && left[left_length - 1] != '/';
    char *result = malloc(left_length + (size_t)needs_slash + right_length + 1);
    if (!result) fail("Out of memory");
    memcpy(result, left, left_length);
    if (needs_slash) result[left_length++] = '/';
    memcpy(result + left_length, right, right_length + 1);
    return result;
}

static char *read_file(const char *path, size_t *length_out) {
    int fd = open(path, O_RDONLY);
    if (fd < 0) fail_errno("Cannot read", path);

    size_t capacity = 4096;
    size_t length = 0;
    char *data = malloc(capacity + 1);
    if (!data) fail("Out of memory");

    for (;;) {
        if (length == capacity) {
            capacity *= 2;
            char *grown = realloc(data, capacity + 1);
            if (!grown) fail("Out of memory");
            data = grown;
        }
        ssize_t count = read(fd, data + length, capacity - length);
        if (count < 0) {
            if (errno == EINTR) continue;
            fail_errno("Cannot read", path);
        }
        if (count == 0) break;
        length += (size_t)count;
    }
    close(fd);
    data[length] = '\0';
    *length_out = length;
    return data;
}

static int hex_value(char c) {
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
    if (c >= 'A' && c <= 'F') return c - 'A' + 10;
    return -1;
}

static unsigned int parse_hex4(const char *text) {
    unsigned int value = 0;
    for (int i = 0; i < 4; ++i) {
        int digit = hex_value(text[i]);
        if (digit < 0) return 0xfffd;
        value = (value << 4) | (unsigned int)digit;
    }
    return value;
}

static char *decode_json_string(const char *start, const char **end_out) {
    if (*start != '"') return NULL;
    start++;
    size_t capacity = strlen(start) + 1;
    char *result = malloc(capacity);
    if (!result) fail("Out of memory");
    size_t length = 0;

    while (*start && *start != '"') {
        unsigned char value = (unsigned char)*start++;
        if (value == '\\') {
            char escaped = *start++;
            switch (escaped) {
                case '"': value = '"'; break;
                case '\\': value = '\\'; break;
                case '/': value = '/'; break;
                case 'b': value = '\b'; break;
                case 'f': value = '\f'; break;
                case 'n': value = '\n'; break;
                case 'r': value = '\r'; break;
                case 't': value = '\t'; break;
                case 'u': {
                    unsigned int cp = parse_hex4(start);
                    start += 4;
                    if (cp < 0x80) {
                        value = (unsigned char)cp;
                    } else if (cp < 0x800) {
                        result[length++] = (char)(0xc0 | (cp >> 6));
                        value = (unsigned char)(0x80 | (cp & 0x3f));
                    } else {
                        result[length++] = (char)(0xe0 | (cp >> 12));
                        result[length++] = (char)(0x80 | ((cp >> 6) & 0x3f));
                        value = (unsigned char)(0x80 | (cp & 0x3f));
                    }
                    break;
                }
                default: value = (unsigned char)escaped; break;
            }
        }
        result[length++] = (char)value;
    }

    if (*start != '"') {
        free(result);
        return NULL;
    }
    start++;
    result[length] = '\0';
    if (end_out) *end_out = start;
    return result;
}

static char *json_string_property(const char *json, const char *property) {
    size_t key_length = strlen(property);
    const char *cursor = json;

    while ((cursor = strchr(cursor, '"')) != NULL) {
        const char *after_key;
        char *key = decode_json_string(cursor, &after_key);
        if (!key) return NULL;

        if (strcmp(key, property) == 0) {
            const char *value = after_key;
            while (*value == ' ' || *value == '\t' || *value == '\r' || *value == '\n') value++;
            if (*value == ':') {
                value++;
                while (*value == ' ' || *value == '\t' || *value == '\r' || *value == '\n') value++;
                char *decoded = decode_json_string(value, NULL);
                free(key);
                return decoded;
            }
        }
        free(key);
        cursor += key_length + 2;
        if (cursor < after_key) cursor = after_key;
    }
    return NULL;
}

static int run_command(const char *const argv[], char **output, size_t *output_length) {
    int pipe_fds[2] = {-1, -1};
    if (output && pipe(pipe_fds) < 0) return -1;

    pid_t child = fork();
    if (child < 0) {
        if (output) {
            close(pipe_fds[0]);
            close(pipe_fds[1]);
        }
        return -1;
    }

    if (child == 0) {
        if (output) {
            close(pipe_fds[0]);
            dup2(pipe_fds[1], STDOUT_FILENO);
            close(pipe_fds[1]);
        } else {
            int null_fd = open("/dev/null", O_WRONLY);
            if (null_fd >= 0) {
                dup2(null_fd, STDOUT_FILENO);
                close(null_fd);
            }
        }
        int null_err = open("/dev/null", O_WRONLY);
        if (null_err >= 0) {
            dup2(null_err, STDERR_FILENO);
            close(null_err);
        }
        execvp(argv[0], (char *const *)argv);
        _exit(127);
    }

    if (output) {
        close(pipe_fds[1]);
        size_t capacity = 4096;
        size_t length = 0;
        char *buffer = malloc(capacity + 1);
        if (!buffer) fail("Out of memory");

        for (;;) {
            if (length == capacity) {
                capacity *= 2;
                char *grown = realloc(buffer, capacity + 1);
                if (!grown) fail("Out of memory");
                buffer = grown;
            }
            ssize_t count = read(pipe_fds[0], buffer + length, capacity - length);
            if (count < 0) {
                if (errno == EINTR) continue;
                free(buffer);
                close(pipe_fds[0]);
                return -1;
            }
            if (count == 0) break;
            length += (size_t)count;
        }
        close(pipe_fds[0]);
        buffer[length] = '\0';
        *output = buffer;
        if (output_length) *output_length = length;
    }

    int status;
    while (waitpid(child, &status, 0) < 0) {
        if (errno != EINTR) return -1;
    }
    return WIFEXITED(status) ? WEXITSTATUS(status) : -1;
}

static void copy_file_with_metadata(const char *source, const char *destination) {
    int input = open(source, O_RDONLY);
    if (input < 0) fail_errno("Cannot open", source);

    struct stat st;
    if (fstat(input, &st) < 0) fail_errno("Cannot stat", source);

    int output = open(destination, O_WRONLY | O_CREAT | O_TRUNC, st.st_mode & 07777);
    if (output < 0) fail_errno("Cannot create", destination);

    unsigned char buffer[65536];
    for (;;) {
        ssize_t count = read(input, buffer, sizeof(buffer));
        if (count < 0) {
            if (errno == EINTR) continue;
            fail_errno("Cannot read", source);
        }
        if (count == 0) break;

        ssize_t offset = 0;
        while (offset < count) {
            ssize_t written = write(output, buffer + offset, (size_t)(count - offset));
            if (written < 0) {
                if (errno == EINTR) continue;
                fail_errno("Cannot write", destination);
            }
            offset += written;
        }
    }

    if (fchmod(output, st.st_mode & 07777) < 0) fail_errno("Cannot set permissions on", destination);
    struct timespec times[2] = {st.st_atim, st.st_mtim};
    if (futimens(output, times) < 0) fail_errno("Cannot set timestamps on", destination);
    close(input);
    if (close(output) < 0) fail_errno("Cannot close", destination);
}

static void sha256_file(const char *path, unsigned char digest[32]) {
    int fd = open(path, O_RDONLY);
    if (fd < 0) fail_errno("Cannot read", path);

    Sha256 ctx;
    sha256_init(&ctx);
    unsigned char buffer[65536];
    for (;;) {
        ssize_t count = read(fd, buffer, sizeof(buffer));
        if (count < 0) {
            if (errno == EINTR) continue;
            fail_errno("Cannot read", path);
        }
        if (count == 0) break;
        sha256_update(&ctx, buffer, (size_t)count);
    }
    close(fd);
    sha256_final(&ctx, digest);
}

static char *get_executable_path(const char *argv0) {
    char buffer[PATH_MAX + 1];
    ssize_t length = readlink("/proc/self/exe", buffer, PATH_MAX);
    if (length >= 0) {
        buffer[length] = '\0';
        return strdup(buffer);
    }

    char *resolved = realpath(argv0, NULL);
    if (resolved) return resolved;

    if (argv0[0] == '/') return strdup(argv0);
    if (getcwd(buffer, sizeof(buffer))) return join_path(buffer, argv0);
    return strdup(argv0);
}

static char *parent_directory(char *path) {
    char *slash = strrchr(path, '/');
    if (!slash) return strdup(".");
    if (slash == path) return strdup("/");
    *slash = '\0';
    return strdup(path);
}

int main(int argc, char **argv) {
    const char *from_dir_arg = NULL;
    for (int i = 1; i < argc; ++i) {
        if (strcmp(argv[i], "--from-dir") == 0) {
            if (i + 1 >= argc) fail("argument --from-dir: expected one argument");
            if (from_dir_arg) fail("argument --from-dir: specified more than once");
            from_dir_arg = argv[++i];
        } else {
            fprintf(stderr, "unrecognized argument: %s\n", argv[i]);
            return 2;
        }
    }
    if (!from_dir_arg) fail("the following arguments are required: --from-dir");

    char *from_dir = realpath(from_dir_arg, NULL);
    if (!from_dir) fail_errno("Cannot resolve", from_dir_arg);

    char *executable_path = get_executable_path(argv[0]);
    char *script_directory = parent_directory(executable_path);
    char *site = parent_directory(script_directory);
    char *site_parent = parent_directory(site);

    char *manifest_path = join_path(site_parent, "plugin-source/browser-extension/manifest.json");
    size_t manifest_length;
    char *manifest_json = read_file(manifest_path, &manifest_length);
    (void)manifest_length;
    char *version = json_string_property(manifest_json, "version");
    if (!version) fail("Manifest does not contain a string version");

    const char *kinds[] = {"extension", "plugin", "service", "android", "ios"};
    const char *suffixes[] = {"", "", "", "-source", "-source"};
    char *names[6];
    size_t name_count = 5;

    for (size_t i = 0; i < 5; ++i) {
        size_t needed = strlen("tiktok-live-companion--.zip") +
                        strlen(kinds[i]) + strlen(version) + strlen(suffixes[i]) + 1;
        names[i] = malloc(needed);
        if (!names[i]) fail("Out of memory");
        snprintf(names[i], needed, "tiktok-live-companion-%s-%s%s.zip",
                 kinds[i], version, suffixes[i]);
    }

    size_t apk_needed = strlen("tiktok-live-companion-android-.apk") + strlen(version) + 1;
    char *apk_name = malloc(apk_needed);
    if (!apk_name) fail("Out of memory");
    snprintf(apk_name, apk_needed, "tiktok-live-companion-android-%s.apk", version);

    char *apk_path = join_path(from_dir, apk_name);
    struct stat apk_stat;
    if (stat(apk_path, &apk_stat) == 0 && S_ISREG(apk_stat.st_mode)) {
        names[name_count++] = apk_name;
    }

    for (size_t i = 0; i < name_count; ++i) {
        char *zip_path = join_path(from_dir, names[i]);
        const char *test_args[] = {"unzip", "-tq", zip_path, NULL};
        int test_status = run_command(test_args, NULL, NULL);
        if (test_status != 0) {
            char message[1024];
            snprintf(message, sizeof(message), "Corrupt ZIP: %s", names[i]);
            fail(message);
        }

        if (strstr(names[i], "extension") != NULL) {
            const char *manifest_args[] = {"unzip", "-p", zip_path, "manifest.json", NULL};
            char *archive_manifest = NULL;
            size_t archive_manifest_length = 0;
            int read_status = run_command(manifest_args, &archive_manifest, &archive_manifest_length);
            if (read_status != 0) {
                char message[1024];
                snprintf(message, sizeof(message), "Cannot read manifest.json from %s", names[i]);
                fail(message);
            }
            (void)archive_manifest_length;
            char *archive_version = json_string_property(archive_manifest, "version");
            if (!archive_version || strcmp(archive_version, version) != 0) {
                fail("Manifest version mismatch");
            }
            free(archive_version);
            free(archive_manifest);
        }
        free(zip_path);
    }

    char *downloads_directory = join_path(site, "public/downloads");
    for (size_t i = 0; i < name_count; ++i) {
        char *source = join_path(from_dir, names[i]);
        char *destination = join_path(downloads_directory, names[i]);
        copy_file_with_metadata(source, destination);
        free(source);
        free(destination);
    }

    size_t hashes_capacity = 1;
    for (size_t i = 0; i < name_count; ++i) hashes_capacity += 66 + strlen(names[i]);
    char *hashes = malloc(hashes_capacity);
    if (!hashes) fail("Out of memory");
    size_t hashes_length = 0;
    static const char hex[] = "0123456789abcdef";

    for (size_t i = 0; i < name_count; ++i) {
        char *download_path = join_path(downloads_directory, names[i]);
        unsigned char digest[32];
        sha256_file(download_path, digest);
        free(download_path);

        for (int j = 0; j < 32; ++j) {
            hashes[hashes_length++] = hex[digest[j] >> 4];
            hashes[hashes_length++] = hex[digest[j] & 0x0f];
        }
        hashes[hashes_length++] = ' ';
        hashes[hashes_length++] = ' ';
        size_t name_length = strlen(names[i]);
        memcpy(hashes + hashes_length, names[i], name_length);
        hashes_length += name_length;
        hashes[hashes_length++] = '\n';
    }
    hashes[hashes_length] = '\0';

    size_t checksum_name_length = strlen("tiktok-live-companion--SHA256.txt") + strlen(version) + 1;
    char *checksum_name = malloc(checksum_name_length);
    if (!checksum_name) fail("Out of memory");
    snprintf(checksum_name, checksum_name_length, "tiktok-live-companion-%s-SHA256.txt", version);
    char *checksum_path = join_path(downloads_directory, checksum_name);
    FILE *checksum_file = fopen(checksum_path, "w");
    if (!checksum_file) fail_errno("Cannot write", checksum_path);
    if (fwrite(hashes, 1, hashes_length, checksum_file) != hashes_length || fclose(checksum_file) != 0) {
        fail_errno("Cannot write", checksum_path);
    }

    char *typescript_path = join_path(site, "src/download-checksums.ts");
    FILE *typescript_file = fopen(typescript_path, "w");
    if (!typescript_file) fail_errno("Cannot write", typescript_path);
    const char *prefix = "// Generated by site/scripts/sync-downloads.py; do not edit by hand.\n"
                         "export const downloadChecksums = \"";
    if (fwrite(prefix, 1, strlen(prefix), typescript_file) != strlen(prefix)) {
        fail_errno("Cannot write", typescript_path);
    }
    for (size_t i = 0; i < hashes_length; ++i) {
        if (hashes[i] == '\n') {
            if (fwrite("\\n", 1, 2, typescript_file) != 2) fail_errno("Cannot write", typescript_path);
        } else if (fputc((unsigned char)hashes[i], typescript_file) == EOF) {
            fail_errno("Cannot write", typescript_path);
        }
    }
    if (fwrite("\";\n", 1, 3, typescript_file) != 3 || fclose(typescript_file) != 0) {
        fail_errno("Cannot write", typescript_path);
    }

    fwrite(hashes, 1, hashes_length, stdout);

    return 0;
}
