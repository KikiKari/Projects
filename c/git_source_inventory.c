// abstraction-provenance: {"artifact_sha256": "45f1c1aa7e0315b29e542c5094629f5b2acca65c271c71d9aa3a5075c370b6c5", "source_sha256": "42646f32f72b1ca4e041673cd4a65a4b6611379252e110d53df9fb001a5ba6de", "target_language": "c"}
// git_source_inventory.py — portiert nach c
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/git_source_inventory.py
// Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdbool.h>
#include <stdint.h>
#include <unistd.h>
#include <fcntl.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <pthread.h>
#include <dirent.h>
#include <regex.h>
#include <openssl/sha.h>
#include <errno.h>

#define MAX_PATH 4096
#define MAX_LINE 8192
#define MAX_THREADS 6
#define MAX_SOURCES 100
#define MAX_BRANCHES 50
#define MAX_BLOBS 1000
#define MAX_EXCLUDE 20
#define MAX_LANG 20

typedef struct {
    char repo[256];
    char branches[MAX_BRANCHES][256];
    int branch_count;
    bool all_branches;
} SourceConfig;

typedef struct {
    char name[256];
    char commit[41];
    char paths[MAX_BLOBS][MAX_PATH];
    int path_count;
} BranchInfo;

typedef struct {
    char repo[256];
    BranchInfo branches[MAX_BRANCHES];
    int branch_count;
} RepoIndex;

typedef struct {
    int version;
    char run_id[64];
    int run_attempt;
    char workflow_sha[64];
    RepoIndex repositories[MAX_SOURCES];
    int repo_count;
} Snapshot;

typedef struct {
    char blob[41];
    char repo[256];
    char commit[41];
    char path[MAX_PATH];
    char language[32];
    char origins[MAX_BRANCHES][512];
    int origin_count;
    char priority[16];
} BlobItem;

typedef struct {
    char hash[17];
    char name[256];
    char stem[256];
    char language[32];
    int bytes;
    char path[MAX_PATH];
    char origins[MAX_BRANCHES][512];
    int origin_count;
    char priority[16];
    bool css_only;
    char source_blob[41];
    char source_repo[256];
    char source_commit[41];
    char source_path[MAX_PATH];
    char source_sha256[65];
} InventoryItem;

typedef struct {
    SourceConfig sources[MAX_SOURCES];
    int source_count;
    char quellen_dir[MAX_PATH];
    char github_user[256];
    char quellsprachen[MAX_LANG][32];
    int lang_count;
    char ausschluss[MAX_EXCLUDE][256];
    int exclude_count;
    int max_bytes;
    pthread_mutex_t mutex;
} Manager;

typedef struct {
    void (*func)(void*);
    void* arg;
} Task;

typedef struct {
    Task tasks[1000];
    int head, tail, count;
    pthread_mutex_t lock;
    pthread_cond_t not_empty;
    pthread_cond_t not_full;
    bool shutdown;
    pthread_t threads[MAX_THREADS];
    int thread_count;
} ThreadPool;

void write_private(const char* path, const void* data, size_t len) {
    int fd = open(path, O_CREAT | O_EXCL | O_WRONLY, 0600);
    if (fd < 0) {
        if (errno == EEXIST) return;
        perror("open");
        exit(1);
    }
    ssize_t written = write(fd, data, len);
    if (written != (ssize_t)len) {
        perror("write");
        exit(1);
    }
    close(fd);
}

char* run_git(const char* dir, char* const argv[], const char* input, size_t in_len, size_t* out_len) {
    int in_pipe[2], out_pipe[2];
    if (pipe(in_pipe) < 0 || pipe(out_pipe) < 0) {
        perror("pipe");
        exit(1);
    }
    pid_t pid = fork();
    if (pid < 0) {
        perror("fork");
        exit(1);
    }
    if (pid == 0) {
        dup2(in_pipe[0], STDIN_FILENO);
        dup2(out_pipe[1], STDOUT_FILENO);
        close(in_pipe[1]);
        close(out_pipe[0]);
        chdir(dir);
        execvp("git", argv);
        perror("execvp git");
        _exit(127);
    }
    close(in_pipe[0]);
    close(out_pipe[1]);
    if (input && in_len) {
        write(in_pipe[1], input, in_len);
    }
    close(in_pipe[1]);
    char* buf = malloc(65536);
    size_t cap = 65536, used = 0;
    ssize_t n;
    while ((n = read(out_pipe[0], buf + used, cap - used)) > 0) {
        used += n;
        if (used == cap) {
            cap *= 2;
            buf = realloc(buf, cap);
        }
    }
    close(out_pipe[0]);
    int status;
    waitpid(pid, &status, 0);
    if (!WIFEXITED(status) || WEXITSTATUS(status) != 0) {
        free(buf);
        return NULL;
    }
    buf[used] = '\0';
    if (out_len) *out_len = used;
    return buf;
}

void* thread_worker(void* arg) {
    ThreadPool* pool = arg;
    while (true) {
        pthread_mutex_lock(&pool->lock);
        while (pool->count == 0 && !pool->shutdown) {
            pthread_cond_wait(&pool->not_empty, &pool->lock);
        }
        if (pool->shutdown && pool->count == 0) {
            pthread_mutex_unlock(&pool->lock);
            break;
        }
        Task task = pool->tasks[pool->head];
        pool->head = (pool->head + 1) % 1000;
        pool->count--;
        pthread_cond_signal(&pool->not_full);
        pthread_mutex_unlock(&pool->lock);
        task.func(task.arg);
    }
    return NULL;
}

void thread_pool_init(ThreadPool* pool, int threads) {
    pool->head = pool->tail = pool->count = 0;
    pool->shutdown = false;
    pthread_mutex_init(&pool->lock, NULL);
    pthread_cond_init(&pool->not_empty, NULL);
    pthread_cond_init(&pool->not_full, NULL);
    pool->thread_count = threads;
    for (int i = 0; i < threads; i++) {
        pthread_create(&pool->threads[i], NULL, thread_worker, pool);
    }
}

void thread_pool_submit(ThreadPool* pool, void (*func)(void*), void* arg) {
    pthread_mutex_lock(&pool->lock);
    while (pool->count == 1000 && !pool->shutdown) {
        pthread_cond_wait(&pool->not_full, &pool->lock);
    }
    if (pool->shutdown) {
        pthread_mutex_unlock(&pool->lock);
        return;
    }
    pool->tasks[pool->tail].func = func;
    pool->tasks[pool->tail].arg = arg;
    pool->tail = (pool->tail + 1) % 1000;
    pool->count++;
    pthread_cond_signal(&pool->not_empty);
    pthread_mutex_unlock(&pool->lock);
}

void thread_pool_destroy(ThreadPool* pool) {
    pthread_mutex_lock(&pool->lock);
    pool->shutdown = true;
    pthread_cond_broadcast(&pool->not_empty);
    pthread_mutex_unlock(&pool->lock);
    for (int i = 0; i < pool->thread_count; i++) {
        pthread_join(pool->threads[i], NULL);
    }
    pthread_mutex_destroy(&pool->lock);
    pthread_cond_destroy(&pool->not_empty);
    pthread_cond_destroy(&pool->not_full);
}

typedef struct {
    Manager* mgr;
    SourceConfig* src;
    RepoIndex* out;
} RepoIndexTask;

void repo_index_worker(void* arg) {
    RepoIndexTask* t = arg;
    Manager* mgr = t->mgr;
    SourceConfig* src = t->src;
    RepoIndex* out = t->out;
    char mirror[MAX_PATH];
    snprintf(mirror, sizeof(mirror), "%s/%s.git", mgr->quellen_dir, src->repo);
    char* const argv[] = {"git", "-C", mirror, "for-each-ref", "--format=%(refname:strip=2)%00%(objectname)", "refs/heads", NULL};
    size_t len;
    char* refs = run_git(mirror, argv, NULL, 0, &len);
    if (!refs) {
        fprintf(stderr, "git for-each-ref failed for %s\n", src->repo);
        free(t);
        return;
    }
    char* line = strtok(refs, "\n");
    BranchInfo selected[MAX_BRANCHES];
    int sel_count = 0;
    while (line && sel_count < MAX_BRANCHES) {
        char* commit = strchr(line, '\0');
        if (!commit) { line = strtok(NULL, "\n"); continue; }
        *commit++ = '\0';
        bool match = src->all_branches;
        for (int i = 0; i < src->branch_count && !match; i++) {
            if (strcmp(line, src->branches[i]) == 0) match = true;
        }
        if (match) {
            strncpy(selected[sel_count].name, line, sizeof(selected[sel_count].name)-1);
            strncpy(selected[sel_count].commit, commit, sizeof(selected[sel_count].commit)-1);
            selected[sel_count].path_count = 0;
            sel_count++;
        }
        line = strtok(NULL, "\n");
    }
    free(refs);
    for (int i = 0; i < sel_count; i++) {
        char* const ls_argv[] = {"git", "-C", mirror, "ls-tree", "-r", "-z", "--full-tree", selected[i].commit, NULL};
        char* tree = run_git(mirror, ls_argv, NULL, 0, &len);
        if (!tree) continue;
        char* entry = strtok(tree, "\0");
        while (entry && selected[i].path_count < MAX_BLOBS) {
            char* tab = strchr(entry, '\t');
            if (tab) {
                *tab++ = '\0';
                char* meta = entry;
                char* space = strchr(meta, ' ');
                if (space) {
                    char* kind = space + 1;
                    space = strchr(kind, ' ');
                    if (space) *space = '\0';
                    if (strcmp(kind, "blob") == 0) {
                        char* ext = strrchr(tab, '.');
                        if (ext) {
                            for (int l = 0; l < mgr->lang_count; l++) {
                                if (strcasecmp(ext, mgr->quellsprachen[l]) == 0) {
                                    strncpy(selected[i].paths[selected[i].path_count++], tab, MAX_PATH-1);
                                    break;
                                }
                            }
                        }
                    }
                }
            }
            entry = strtok(NULL, "\0");
        }
        free(tree);
    }
    pthread_mutex_lock(&mgr->mutex);
    strncpy(out->repo, src->repo, sizeof(out->repo)-1);
    out->branch_count = sel_count;
    for (int i = 0; i < sel_count; i++) {
        out->branches[i] = selected[i];
    }
    pthread_mutex_unlock(&mgr->mutex);
    free(t);
}

Snapshot snapshot(Manager* mgr, const char* run_id, int run_attempt, const char* workflow_sha) {
    Snapshot snap = {0};
    snap.version = 1;
    strncpy(snap.run_id, run_id, sizeof(snap.run_id)-1);
    snap.run_attempt = run_attempt;
    strncpy(snap.workflow_sha, workflow_sha, sizeof(snap.workflow_sha)-1);
    ThreadPool pool;
    thread_pool_init(&pool, 3);
    RepoIndexTask* tasks[MAX_SOURCES];
    for (int i = 0; i < mgr->source_count; i++) {
        tasks[i] = malloc(sizeof(RepoIndexTask));
        tasks[i]->mgr = mgr;
        tasks[i]->src = &mgr->sources[i];
        tasks[i]->out = &snap.repositories[i];
        thread_pool_submit(&pool, repo_index_worker, tasks[i]);
    }
    thread_pool_destroy(&pool);
    snap.repo_count = mgr->source_count;
    return snap;
}

typedef struct {
    Manager* mgr;
    char repo[256];
    char branch[256];
    char commit[41];
    BlobItem* blobs;
    int* count;
} ListBranchTask;

void list_branch_worker(void* arg) {
    ListBranchTask* t = arg;
    Manager* mgr = t->mgr;
    char mirror[MAX_PATH];
    snprintf(mirror, sizeof(mirror), "%s/%s.git", mgr->quellen_dir, t->repo);
    char* const argv[] = {"git", "-C", mirror, "ls-tree", "-r", "-z", "--full-tree", t->commit, NULL};
    size_t len;
    char* tree = run_git(mirror, argv, NULL, 0, &len);
    if (!tree) { free(t); return; }
    char* entry = strtok(tree, "\0");
    regex_t regex;
    regcomp(&regex, "^[0-9a-f]{40}$", REG_EXTENDED);
    while (entry && *t->count < MAX_BLOBS) {
        char* tab = strchr(entry, '\t');
        if (!tab) { entry = strtok(NULL, "\0"); continue; }
        *tab++ = '\0';
        char* meta = entry;
        char* space = strchr(meta, ' ');
        if (!space) { entry = strtok(NULL, "\0"); continue; }
        *space++ = '\0';
        char* kind = space;
        space = strchr(kind, ' ');
        if (!space) { entry = strtok(NULL, "\0"); continue; }
        *space++ = '\0';
        char* oid = space;
        if (strcmp(kind, "blob") != 0 || (strcmp(meta, "100644") != 0 && strcmp(meta, "100755") != 0)) {
            entry = strtok(NULL, "\0"); continue;
        }
        char path[MAX_PATH];
        strncpy(path, tab, sizeof(path)-1);
        for (char* p = path; *p; p++) if (*p == '\\') *p = '/';
        char* ext = strrchr(path, '.');
        const char* lang = NULL;
        if (ext) {
            for (int l = 0; l < mgr->lang_count; l++) {
                if (strcasecmp(ext, mgr->quellsprachen[l]) == 0) { lang = mgr->quellsprachen[l]; break; }
            }
        }
        if (!lang) { entry = strtok(NULL, "\0"); continue; }
        bool excluded = false;
        for (int e = 0; e < mgr->exclude_count; e++) {
            if (strstr(path, mgr->ausschluss[e])) { excluded = true; break; }
        }
        if (excluded) { entry = strtok(NULL, "\0"); continue; }
        if (regexec(&regex, oid, 0, NULL, 0) != 0) { entry = strtok(NULL, "\0"); continue; }
        BlobItem* item = &t->blobs[(*t->count)++];
        strncpy(item->blob, oid, sizeof(item->blob)-1);
        strncpy(item->repo, t->repo, sizeof(item->repo)-1);
        strncpy(item->commit, t->commit, sizeof(item->commit)-1);
        strncpy(item->path, path, sizeof(item->path)-1);
        strncpy(item->language, lang, sizeof(item->language)-1);
        item->origin_count = 0;
        snprintf(item->origins[0], sizeof(item->origins[0]), "%s@%s:%s", t->repo, t->branch, path);
        item->origin_count = 1;
        snprintf(item->priority, sizeof(item->priority), "medium");
        entry = strtok(NULL, "\0");
    }
    regfree(&regex);
    free(tree);
    free(t);
}

bool contains_credentials(const void* data, size_t len) {
    const char* s = data;
    for (size_t i = 0; i + 8 < len; i++) {
        if (strncmp(s+i, "password", 8) == 0 || strncmp(s+i, "secret", 6) == 0 || strncmp(s+i, "token", 5) == 0)
            return true;
    }
    return false;
}

void prepare_git_sources(Manager* mgr, const char* directory, const char* state_priority, const char* priority, int count,
                         const char* run_id, int run_attempt, const char* workflow_sha,
                         Snapshot* out_index, InventoryItem** out_inventory, int* out_inv_count, char** out_cursor) {
    ThreadPool pool;
    thread_pool_init(&pool, 3);
    for (int i = 0; i < mgr->source_count; i++) {
        char mirror[MAX_PATH];
        snprintf(mirror, sizeof(mirror), "%s/%s.git", mgr->quellen_dir, mgr->sources[i].repo);
        struct stat st;
        char* const argv[] = {"git", "-C", mirror, "remote", "update", "--prune", NULL};
        if (stat(mirror, &st) == 0) {
            run_git(mirror, argv, NULL, 0, NULL);
        } else {
            char url[512];
            snprintf(url, sizeof(url), "https://github.com/%s/%s.git", mgr->github_user, mgr->sources[i].repo);
            char* const clone_argv[] = {"git", "clone", "--mirror", "--filter=blob:none", url, mirror, NULL};
            run_git(".", clone_argv, NULL, 0, NULL);
        }
    }
    thread_pool_destroy(&pool);
    *out_index = snapshot(mgr, run_id, run_attempt, workflow_sha);
    BlobItem all_blobs[MAX_BLOBS];
    int blob_count = 0;
    ListBranchTask* branch_tasks[MAX_BRANCHES * MAX_SOURCES];
    int task_count = 0;
    for (int r = 0; r < out_index->repo_count; r++) {
        RepoIndex* repo = &out_index->repositories[r];
        for (int b = 0; b < repo->branch_count; b++) {
            branch_tasks[task_count] = malloc(sizeof(ListBranchTask));
            branch_tasks[task_count]->mgr = mgr;
            strncpy(branch_tasks[task_count]->repo, repo->repo, sizeof(branch_tasks[task_count]->repo)-1);
            strncpy(branch_tasks[task_count]->branch, repo->branches[b].name, sizeof(branch_tasks[task_count]->branch)-1);
            strncpy(branch_tasks[task_count]->commit, repo->branches[b].commit, sizeof(branch_tasks[task_count]->commit)-1);
            branch_tasks[task_count]->blobs = all_blobs;
            branch_tasks[task_count]->count = &blob_count;
            task_count++;
        }
    }
    thread_pool_init(&pool, 6);
    for (int i = 0; i < task_count; i++) {
        thread_pool_submit(&pool, list_branch_worker, branch_tasks[i]);
    }
    thread_pool_destroy(&pool);
    BlobItem grouped[MAX_BLOBS];
    int group_count = 0;
    for (int i = 0; i < blob_count; i++) {
        bool found = false;
        for (int g = 0; g < group_count; g++) {
            if (strcmp(grouped[g].blob, all_blobs[i].blob) == 0) {
                if (grouped[g].origin_count < MAX_BRANCHES) {
                    strncpy(grouped[g].origins[grouped[g].origin_count++], all_blobs[i].origins[0], sizeof(grouped[g].origins[0])-1);
                }
                found = true;
                break;
            }
        }
        if (!found && group_count < MAX_BLOBS) {
            grouped[group_count] = all_blobs[i];
            group_count++;
        }
    }
    int rank(const char* p) { return strcmp(p, "high") == 0 ? 0 : (strcmp(p, "medium") == 0 ? 1 : 2); }
    for (int i = 0; i < group_count - 1; i++) {
        for (int j = i + 1; j < group_count; j++) {
            int ri = rank(grouped[i].priority), rj = rank(grouped[j].priority);
            if (ri > rj || (ri == rj && strcmp(grouped[i].path, grouped[j].path) > 0)) {
                BlobItem tmp = grouped[i]; grouped[i] = grouped[j]; grouped[j] = tmp;
            }
        }
    }
    BlobItem* candidates[MAX_BLOBS];
    int cand_count = 0;
    for (int i = 0; i < group_count; i++) {
        if (strcmp(priority, "alle") == 0 || strcmp(grouped[i].priority, priority) == 0) {
            candidates[cand_count++] = &grouped[i];
        }
    }
    int start = 0;
    if (state_priority && strcmp(state_priority, priority) == 0) {
        for (int i = 0; i < cand_count; i++) {
            if (strcmp(candidates[i]->blob, state_priority) == 0) { start = i + 1; break; }
        }
    }
    BlobItem* selected[MAX_BLOBS];
    int sel_count = 0;
    for (int i = 0; i < count && sel_count < cand_count; i++) {
        int idx = (start + i) % cand_count;
        selected[sel_count++] = candidates[idx];
    }
    typedef struct { char repo[256]; BlobItem* items[MAX_BLOBS]; int count; } RepoGroup;
    RepoGroup groups[MAX_SOURCES];
    int group_num = 0;
    for (int i = 0; i < sel_count; i++) {
        bool found = false;
        for (int g = 0; g < group_num; g++) {
            if (strcmp(groups[g].repo, selected[i]->repo) == 0) {
                groups[g].items[groups[g].count++] = selected[i];
                found = true; break;
            }
        }
        if (!found && group_num < MAX_SOURCES) {
            strncpy(groups[group_num].repo, selected[i]->repo, sizeof(groups[group_num].repo)-1);
            groups[group_num].items[0] = selected[i];
            groups[group_num].count = 1;
            group_num++;
        }
    }
    typedef struct { BlobItem* item; void* data; size_t len; } LoadedBlob;
    LoadedBlob loaded[MAX_BLOBS];
    int loaded_count = 0;
    pthread_mutex_t load_mutex = PTHREAD_MUTEX_INITIALIZER;
    typedef struct { Manager* mgr; RepoGroup* group; LoadedBlob* loaded; int* loaded_count; pthread_mutex_t* mutex; } ReadBlobsTask;
    void read_blobs_worker(void* arg) {
        ReadBlobsTask* t = arg;
        Manager* mgr = t->mgr;
        RepoGroup* g = t->group;
        char mirror[MAX_PATH];
        snprintf(mirror, sizeof(mirror), "%s/%s.git", mgr->quellen_dir, g->repo);
        char request[65536];
        size_t req_len = 0;
        for (int i = 0; i < g->count; i++) {
            req_len += snprintf(request + req_len, sizeof(request) - req_len, "%s\n", g->items[i]->blob);
        }
        char* const check_argv[] = {"git", "-C", mirror, "cat-file", "--batch-check=%(objectname) %(objecttype) %(objectsize)", NULL};
        size_t out_len;
        char* check_out = run_git(mirror, check_argv, request, req_len, &out_len);
        if (!check_out) { free(t); return; }
        char* line = strtok(check_out, "\n");
        BlobItem* eligible[MAX_BLOBS];
        int elig_count = 0;
        int sizes[MAX_BLOBS];
        for (int i = 0; i < g->count && line; i++) {
            char* sp1 = strchr(line, ' ');
            if (!sp1) { line = strtok(NULL, "\n"); continue; }
            *sp1++ = '\0';
            char* sp2 = strchr(sp1, ' ');
            if (!sp2) { line = strtok(NULL, "\n"); continue; }
            *sp2++ = '\0';
            if (strcmp(line, g->items[i]->blob) == 0 && strcmp(sp1, "blob") == 0) {
                int sz = atoi(sp2);
                if (sz <= mgr->max_bytes) {
                    eligible[elig_count] = g->items[i];
                    sizes[elig_count++] = sz;
                }
            }
            line = strtok(NULL, "\n");
        }
        free(check_out);
        if (elig_count == 0) { free(t); return; }
        char want[65536];
        size_t want_len = 0;
        for (int i = 0; i < elig_count; i++) {
            want_len += snprintf(want + want_len, sizeof(want) - want_len, "%s\n", eligible[i]->blob);
        }
        char* const batch_argv[] = {"git", "-C", mirror, "cat-file", "--batch", NULL};
        char* batch_out = run_git(mirror, batch_argv, want, want_len, &out_len);
        if (!batch_out) { free(t); return; }
        char* ptr = batch_out;
        for (int i = 0; i < elig_count; i++) {
            char* nl = strchr(ptr, '\n');
            if (!nl) break;
            *nl++ = '\0';
            char* hdr = ptr;
            char* sp1 = strchr(hdr, ' ');
            if (!sp1) { ptr = nl; continue; }
            *sp1++ = '\0';
            char* sp2 = strchr(sp1, ' ');
            if (!sp2) { ptr = nl; continue; }
            *sp2++ = '\0';
            int sz = atoi(sp2);
            if (strcmp(hdr, eligible[i]->blob) == 0 && strcmp(sp1, "blob") == 0 && sz == sizes[i]) {
                void* data = malloc(sz);
                memcpy(data, nl, sz);
                nl += sz;
                if (*nl == '\n') nl++;
                pthread_mutex_lock(t->mutex);
                loaded[*t->loaded_count].item = eligible[i];
                loaded[*t->loaded_count].data = data;
                loaded[*t->loaded_count].len = sz;
                (*t->loaded_count)++;
                pthread_mutex_unlock(t->mutex);
            }
            ptr = nl;
        }
        free(batch_out);
        free(t);
    }
    thread_pool_init(&pool, 3);
    for (int i = 0; i < group_num; i++) {
        ReadBlobsTask* t = malloc(sizeof(ReadBlobsTask));
        t->mgr = mgr;
        t->group = &groups[i];
        t->loaded = loaded;
        t->loaded_count = &loaded_count;
        t->mutex = &load_mutex;
        thread_pool_submit(&pool, read_blobs_worker, t);
    }
    thread_pool_destroy(&pool);
    char source_dir[MAX_PATH];
    snprintf(source_dir, sizeof(source_dir), "%s/sources", directory);
    mkdir(source_dir, 0700);
    *out_inventory = calloc(sel_count, sizeof(InventoryItem));
    *out_inv_count = 0;
    for (int i = 0; i < sel_count; i++) {
        BlobItem* item = selected[i];
        void* raw = NULL;
        size_t raw_len = 0;
        for (int l = 0; l < loaded_count; l++) {
            if (loaded[l].item == item) { raw = loaded[l].data; raw_len = loaded[l].len; break; }
        }
        if (!raw || raw_len == 0 || contains_credentials(raw, raw_len)) continue;
        unsigned char digest[SHA256_DIGEST_LENGTH];
        SHA256(raw, raw_len, digest);
        char hex[65];
        for (int d = 0; d < SHA256_DIGEST_LENGTH; d++) sprintf(hex + d*2, "%02x", digest[d]);
        char target[MAX_PATH];
        snprintf(target, sizeof(target), "%s/%s", source_dir, hex);
        struct stat st;
        if (stat(target, &st) != 0) write_private(target, raw, raw_len);
        char* base = strrchr(item->path, '/');
        base = base ? base + 1 : item->path;
        char* dot = strrchr(base, '.');
        InventoryItem* inv = &(*out_inventory)[(*out_inv_count)++];
        strncpy(inv->hash, hex, 16);
        strncpy(inv->name, base, sizeof(inv->name)-1);
        if (dot) { strncpy(inv->stem, base, dot - base); inv->stem[dot - base] = '\0'; }
        else strncpy(inv->stem, base, sizeof(inv->stem)-1);
        strncpy(inv->language, item->language, sizeof(inv->language)-1);
        inv->bytes = raw_len;
        strncpy(inv->path, target, sizeof(inv->path)-1);
        inv->origin_count = item->origin_count;
        for (int o = 0; o < item->origin_count; o++) strncpy(inv->origins[o], item->origins[o], sizeof(inv->origins[o])-1);
        strncpy(inv->priority, item->priority, sizeof(inv->priority)-1);
        inv->css_only = false;
        strncpy(inv->source_blob, item->blob, sizeof(inv->source_blob)-1);
        strncpy(inv->source_repo, item->repo, sizeof(inv->source_repo)-1);
        strncpy(inv->source_commit, item->commit, sizeof(inv->source_commit)-1);
        strncpy(inv->source_path, item->path, sizeof(inv->source_path)-1);
        strncpy(inv->source_sha256, hex, sizeof(inv->source_sha256)-1);
    }
    if (sel_count > 0) {
        *out_cursor = strdup(selected[sel_count-1]->blob);
    } else {
        *out_cursor = NULL;
    }
    for (int i = 0; i < loaded_count; i++) free(loaded[i].data);
}
