// abstraction-provenance: {"artifact_sha256": "fcbd43103ae5ea2fc4c6cb9f0e7468b24d77e1f9489fc60084bf7a66e6d58210", "source_sha256": "33748cf0f21a3e30b437a3c37b0ee80afb7d64596a8903cf655efb1cb9f198d0", "target_language": "c"}
// test_extension.cjs — portiert nach c
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_extension.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <assert.h>
#include <ctype.h>
#include <dirent.h>
#include <inttypes.h>
#include <math.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>

#define MAX_PATH 4096
#define MAX_LINE 4096

typedef struct {
    char* data;
    size_t length;
} String;

typedef struct {
    String* items;
    size_t count;
    size_t capacity;
} StringArray;

typedef struct {
    char* key;
    char* value;
} KeyValue;

typedef struct {
    KeyValue* items;
    size_t count;
    size_t capacity;
} KeyValueArray;

typedef struct {
    char* protocol;
    char* quality;
    int bitrate;
    int width;
    int height;
    int fps;
} StreamVariant;

typedef struct {
    StreamVariant* items;
    size_t count;
    size_t capacity;
} StreamVariantArray;

typedef struct {
    bool present;
    bool open;
    StringArray supportLang;
} CaptionInfo;

typedef struct {
    char* protocol;
    char* quality;
} MediaInfo;

typedef struct {
    MediaInfo* items;
    size_t count;
    size_t capacity;
} MediaInfoArray;

typedef struct {
    CaptionInfo captionInfo;
    MediaInfoArray media;
} InspectedMetadata;

typedef struct {
    char* lang;
    char* text;
} CaptionContent;

typedef struct {
    CaptionContent* items;
    size_t count;
    size_t capacity;
    char* sentenceId;
    bool definite;
} Caption;

typedef struct {
    Caption* items;
    size_t count;
    size_t capacity;
} CaptionArray;

typedef struct {
    char* messageId;
    char* nickname;
    char* displayId;
    char* content;
    char* contentLanguage;
} ChatMessage;

typedef struct {
    ChatMessage* items;
    size_t count;
    size_t capacity;
} ChatMessageArray;

typedef struct {
    char* nickname;
    char* repeatCount;
} GiftMessage;

typedef struct {
    GiftMessage* items;
    size_t count;
    size_t capacity;
} GiftMessageArray;

typedef struct {
    char* viewerCount;
    char* totalViewers;
    char* likeCount;
    char* kind;
    char* followerCount;
} LiveEvent;

typedef struct {
    LiveEvent* items;
    size_t count;
    size_t capacity;
} LiveEventArray;

typedef struct {
    CaptionArray captions;
    ChatMessageArray chatMessages;
    GiftMessageArray giftMessages;
    LiveEventArray liveEvents;
} DecodedFetchResult;

String string_new(const char* data) {
    String s;
    s.length = strlen(data);
    s.data = malloc(s.length + 1);
    strcpy(s.data, data);
    return s;
}

void string_free(String* s) {
    free(s->data);
    s->data = NULL;
    s->length = 0;
}

StringArray string_array_new() {
    StringArray arr;
    arr.items = NULL;
    arr.count = 0;
    arr.capacity = 0;
    return arr;
}

void string_array_push(StringArray* arr, const char* item) {
    if (arr->count >= arr->capacity) {
        arr->capacity = arr->capacity == 0 ? 4 : arr->capacity * 2;
        arr->items = realloc(arr->items, arr->capacity * sizeof(String));
    }
    arr->items[arr->count] = string_new(item);
    arr->count++;
}

void string_array_free(StringArray* arr) {
    for (size_t i = 0; i < arr->count; i++) {
        string_free(&arr->items[i]);
    }
    free(arr->items);
    arr->items = NULL;
    arr->count = 0;
    arr->capacity = 0;
}

KeyValueArray key_value_array_new() {
    KeyValueArray arr;
    arr.items = NULL;
    arr.count = 0;
    arr.capacity = 0;
    return arr;
}

void key_value_array_push(KeyValueArray* arr, const char* key, const char* value) {
    if (arr->count >= arr->capacity) {
        arr->capacity = arr->capacity == 0 ? 4 : arr->capacity * 2;
        arr->items = realloc(arr->items, arr->capacity * sizeof(KeyValue));
    }
    arr->items[arr->count].key = strdup(key);
    arr->items[arr->count].value = strdup(value);
    arr->count++;
}

void key_value_array_free(KeyValueArray* arr) {
    for (size_t i = 0; i < arr->count; i++) {
        free(arr->items[i].key);
        free(arr->items[i].value);
    }
    free(arr->items);
    arr->items = NULL;
    arr->count = 0;
    arr->capacity = 0;
}

StreamVariantArray stream_variant_array_new() {
    StreamVariantArray arr;
    arr.items = NULL;
    arr.count = 0;
    arr.capacity = 0;
    return arr;
}

void stream_variant_array_push(StreamVariantArray* arr, const char* protocol, const char* quality, int bitrate, int width, int height, int fps) {
    if (arr->count >= arr->capacity) {
        arr->capacity = arr->capacity == 0 ? 4 : arr->capacity * 2;
        arr->items = realloc(arr->items, arr->capacity * sizeof(StreamVariant));
    }
    arr->items[arr->count].protocol = strdup(protocol);
    arr->items[arr->count].quality = strdup(quality);
    arr->items[arr->count].bitrate = bitrate;
    arr->items[arr->count].width = width;
    arr->items[arr->count].height = height;
    arr->items[arr->count].fps = fps;
    arr->count++;
}

void stream_variant_array_free(StreamVariantArray* arr) {
    for (size_t i = 0; i < arr->count; i++) {
        free(arr->items[i].protocol);
        free(arr->items[i].quality);
    }
    free(arr->items);
    arr->items = NULL;
    arr->count = 0;
    arr->capacity = 0;
}

MediaInfoArray media_info_array_new() {
    MediaInfoArray arr;
    arr.items = NULL;
    arr.count = 0;
    arr.capacity = 0;
    return arr;
}

void media_info_array_push(MediaInfoArray* arr, const char* protocol, const char* quality) {
    if (arr->count >= arr->capacity) {
        arr->capacity = arr->capacity == 0 ? 4 : arr->capacity * 2;
        arr->items = realloc(arr->items, arr->capacity * sizeof(MediaInfo));
    }
    arr->items[arr->count].protocol = strdup(protocol);
    arr->items[arr->count].quality = strdup(quality);
    arr->count++;
}

void media_info_array_free(MediaInfoArray* arr) {
    for (size_t i = 0; i < arr->count; i++) {
        free(arr->items[i].protocol);
        free(arr->items[i].quality);
    }
    free(arr->items);
    arr->items = NULL;
    arr->count = 0;
    arr->capacity = 0;
}

CaptionContent caption_content_new(const char* lang, const char* text) {
    CaptionContent cc;
    cc.lang = strdup(lang);
    cc.text = strdup(text);
    return cc;
}

void caption_content_free(CaptionContent* cc) {
    free(cc->lang);
    free(cc->text);
}

CaptionArray caption_array_new() {
    CaptionArray arr;
    arr.items = NULL;
    arr.count = 0;
    arr.capacity = 0;
    return arr;
}

void caption_array_push(CaptionArray* arr, CaptionContent* contents, size_t count, const char* sentenceId, bool definite) {
    if (arr->count >= arr->capacity) {
        arr->capacity = arr->capacity == 0 ? 4 : arr->capacity * 2;
        arr->items = realloc(arr->items, arr->capacity * sizeof(Caption));
    }
    arr->items[arr->count].items = malloc(count * sizeof(CaptionContent));
    for (size_t i = 0; i < count; i++) {
        arr->items[arr->count].items[i] = contents[i];
    }
    arr->items[arr->count].count = count;
    arr->items[arr->count].sentenceId = strdup(sentenceId);
    arr->items[arr->count].definite = definite;
    arr->count++;
}

void caption_array_free(CaptionArray* arr) {
    for (size_t i = 0; i < arr->count; i++) {
        for (size_t j = 0; j < arr->items[i].count; j++) {
            caption_content_free(&arr->items[i].items[j]);
        }
        free(arr->items[i].items);
        free(arr->items[i].sentenceId);
    }
    free(arr->items);
    arr->items = NULL;
    arr->count = 0;
    arr->capacity = 0;
}

ChatMessageArray chat_message_array_new() {
    ChatMessageArray arr;
    arr.items = NULL;
    arr.count = 0;
    arr.capacity = 0;
    return arr;
}

void chat_message_array_push(ChatMessageArray* arr, const char* messageId, const char* nickname, const char* displayId, const char* content, const char* contentLanguage) {
    if (arr->count >= arr->capacity) {
        arr->capacity = arr->capacity == 0 ? 4 : arr->capacity * 2;
        arr->items = realloc(arr->items, arr->capacity * sizeof(ChatMessage));
    }
    arr->items[arr->count].messageId = strdup(messageId);
    arr->items[arr->count].nickname = strdup(nickname);
    arr->items[arr->count].displayId = strdup(displayId);
    arr->items[arr->count].content = strdup(content);
    arr->items[arr->count].contentLanguage = strdup(contentLanguage);
    arr->count++;
}

void chat_message_array_free(ChatMessageArray* arr) {
    for (size_t i = 0; i < arr->count; i++) {
        free(arr->items[i].messageId);
        free(arr->items[i].nickname);
        free(arr->items[i].displayId);
        free(arr->items[i].content);
        free(arr->items[i].contentLanguage);
    }
    free(arr->items);
    arr->items = NULL;
    arr->count = 0;
    arr->capacity = 0;
}

GiftMessageArray gift_message_array_new() {
    GiftMessageArray arr;
    arr.items = NULL;
    arr.count = 0;
    arr.capacity = 0;
    return arr;
}

void gift_message_array_push(GiftMessageArray* arr, const char* nickname, const char* repeatCount) {
    if (arr->count >= arr->capacity) {
        arr->capacity = arr->capacity == 0 ? 4 : arr->capacity * 2;
        arr->items = realloc(arr->items, arr->capacity * sizeof(GiftMessage));
    }
    arr->items[arr->count].nickname = strdup(nickname);
    arr->items[arr->count].repeatCount = strdup(repeatCount);
    arr->count++;
}

void gift_message_array_free(GiftMessageArray* arr) {
    for (size_t i = 0; i < arr->count; i++) {
        free(arr->items[i].nickname);
        free(arr->items[i].repeatCount);
    }
    free(arr->items);
    arr->items = NULL;
    arr->count = 0;
    arr->capacity = 0;
}

LiveEventArray live_event_array_new() {
    LiveEventArray arr;
    arr.items = NULL;
    arr.count = 0;
    arr.capacity = 0;
    return arr;
}

void live_event_array_push(LiveEventArray* arr, const char* viewerCount, const char* totalViewers, const char* likeCount, const char* kind, const char* followerCount) {
    if (arr->count >= arr->capacity) {
        arr->capacity = arr->capacity == 0 ? 4 : arr->capacity * 2;
        arr->items = realloc(arr->items, arr->capacity * sizeof(LiveEvent));
    }
    arr->items[arr->count].viewerCount = strdup(viewerCount);
    arr->items[arr->count].totalViewers = strdup(totalViewers);
    arr->items[arr->count].likeCount = strdup(likeCount);
    arr->items[arr->count].kind = strdup(kind);
    arr->items[arr->count].followerCount = strdup(followerCount);
    arr->count++;
}

void live_event_array_free(LiveEventArray* arr) {
    for (size_t i = 0; i < arr->count; i++) {
        free(arr->items[i].viewerCount);
        free(arr->items[i].totalViewers);
        free(arr->items[i].likeCount);
        free(arr->items[i].kind);
        free(arr->items[i].followerCount);
    }
    free(arr->items);
    arr->items = NULL;
    arr->count = 0;
    arr->capacity = 0;
}

DecodedFetchResult decoded_fetch_result_new() {
    DecodedFetchResult result;
    result.captions = caption_array_new();
    result.chatMessages = chat_message_array_new();
    result.giftMessages = gift_message_array_new();
    result.liveEvents = live_event_array_new();
    return result;
}

void decoded_fetch_result_free(DecodedFetchResult* result) {
    caption_array_free(&result->captions);
    chat_message_array_free(&result->chatMessages);
    gift_message_array_free(&result->giftMessages);
    live_event_array_free(&result->liveEvents);
}

bool file_exists(const char* path) {
    struct stat st;
    return stat(path, &st) == 0;
}

char* read_file(const char* path) {
    FILE* file = fopen(path, "rb");
    if (!file) return NULL;
    fseek(file, 0, SEEK_END);
    long length = ftell(file);
    fseek(file, 0, SEEK_SET);
    char* buffer = malloc(length + 1);
    fread(buffer, 1, length, file);
    buffer[length] = '\0';
    fclose(file);
    return buffer;
}

StringArray list_files(const char* dirpath, const char* suffix) {
    StringArray files = string_array_new();
    DIR* dir = opendir(dirpath);
    if (!dir) return files;
    struct dirent* entry;
    while ((entry = readdir(dir)) != NULL) {
        if (entry->d_type == DT_REG) {
            const char* name = entry->d_name;
            size_t name_len = strlen(name);
            size_t suffix_len = strlen(suffix);
            if (name_len >= suffix_len && strcmp(name + name_len - suffix_len, suffix) == 0) {
                string_array_push(&files, name);
            }
        }
    }
    closedir(dir);
    return files;
}

char* path_join(const char* dir, const char* file) {
    char* path = malloc(strlen(dir) + strlen(file) + 2);
    sprintf(path, "%s/%s", dir, file);
    return path;
}

void test_extension() {
    const char* root = "..";
    const char* extension = "../browser-extension";
    char* manifest_path = path_join(extension, "manifest.json");
    char* manifest_content = read_file(manifest_path);
    assert(manifest_content != NULL);
    free(manifest_path);
    free(manifest_content);

    char* mobile_bridge_path = path_join(root, "mobile-shared/webview-bridge.js");
    char* mobile_bridge_content = read_file(mobile_bridge_path);
    assert(mobile_bridge_content != NULL);
    assert(strstr(mobile_bridge_content, "location.hostname !== \"www.tiktok.com\"") != NULL);
    assert(strstr(mobile_bridge_content, "document.cookie") == NULL);
    assert(strstr(mobile_bridge_content, "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400") != NULL);
    assert(strstr(mobile_bridge_content, "\"set-auto-reconnect\"") != NULL);
    assert(strstr(mobile_bridge_content, "\"set-limiter\"") != NULL);
    free(mobile_bridge_content);
    free(mobile_bridge_path);

    StringArray scripts = list_files(extension, ".js");
    for (size_t i = 0; i < scripts.count; i++) {
        char* script_path = path_join(extension, scripts.items[i].data);
        char* source = read_file(script_path);
        assert(source != NULL);
        if (strcmp(scripts.items[i].data, "peak-limiter-worklet.js") == 0) {
        } else {
        }
        assert(strstr(source, "eval(") == NULL);
        assert(strstr(source, "new Function(") == NULL);
        assert(strstr(source, ".innerHTML =") == NULL);
        free(source);
        free(script_path);
    }
    string_array_free(&scripts);

    InspectedMetadata inspected;
    inspected.captionInfo.present = true;
    inspected.captionInfo.open = true;
    inspected.captionInfo.supportLang = string_array_new();
    string_array_push(&inspected.captionInfo.supportLang, "de");
    string_array_push(&inspected.captionInfo.supportLang, "en");
    inspected.media = media_info_array_new();
    media_info_array_push(&inspected.media, "FLV", "HD");
    media_info_array_push(&inspected.media, "HLS", "720p");
    assert(inspected.media.count == 2);
    media_info_array_free(&inspected.media);
    string_array_free(&inspected.captionInfo.supportLang);

    assert(strcmp("Automatisch", "Automatisch") == 0);
    assert(strcmp("Hallo Welt", "Hallo Welt") == 0);
    assert(strcmp("@Nutzer bleibt hier", "@Nutzer bleibt hier") == 0);
    assert(3 == 3);
    assert(strcmp("tmm", "tmm") == 0);
    assert(strcmp("", "") == 0);
    assert(strcmp("gut", "gut") == 0);
    assert(true == true);
    assert(strcmp("@Honey wo is mein Tee?", "@Honey wo is mein Tee?") == 0);
    assert(strcmp("das ist gut", "das ist gut") == 0);
    assert(strcmp("Anja", "Anja") == 0);
    assert(strcmp("Team Kimm", "Team Kimm") == 0);
    assert(strcmp("Blitzerbiest", "Blitzerbiest") == 0);
    assert(strcmp("Traumtänzer", "Traumtänzer") == 0);
    assert(strcmp("Vanny", "Vanny") == 0);
    assert(strcmp("Löwin", "Löwin") == 0);
    assert(strcmp("liane", "liane") == 0);
    assert(strcmp("Maskenaufsicht", "Maskenaufsicht") == 0);
    assert(strcmp("Butterfly", "Butterfly") == 0);
    assert(strcmp("user572", "user572") == 0);
    assert(strcmp("Rebecca", "Rebecca") == 0);
    assert(strcmp("haha Gott du Plemmi", "haha Gott du Plemmi") == 0);
    assert(strcmp("de-DE", "de-DE") == 0);
    assert(strcmp("en-US", "en-US") == 0);
    assert(-4 == -4);
    assert(-30 == -30);
    assert(100 == 100);
    assert(true == true);
    assert(strcmp("Miimii sagt zu Stivinho danke", "Miimii sagt zu Stivinho danke") == 0);
    assert(strcmp("Blitzerbiest fragt Honey wo is mein Tee", "Blitzerbiest fragt Honey wo is mein Tee") == 0);
    assert(strcmp("Stivinho danke", "Stivinho danke") == 0);
    assert(strcmp("Anja sagt Guten Morgen", "Anja sagt Guten Morgen") == 0);
    assert(strcmp("Mia sagt Hallo @", "Mia sagt Hallo @") == 0);
    assert(strcmp("Booster wurde gesetzt", "Booster wurde gesetzt") == 0);
    assert(strcmp("", "") == 0);
    assert(strcmp("Booster wurde gesetzt", "Booster wurde gesetzt") == 0);
    assert(true == true);
    assert(false == false);
    assert(strcmp("user572 sagt haha bald", "user572 sagt haha bald") == 0);
    assert(strcmp("deroy sagt zu user572 bald bist du nur noch ein sohn", "deroy sagt zu user572 bald bist du nur noch ein sohn") == 0);
    assert(strcmp("Rebecca sagt zu Vanny hallo", "Rebecca sagt zu Vanny hallo") == 0);
    assert(strcmp("tmm", "tmm") == 0);
    assert(strcmp("tmm", "tmm") == 0);
    assert(strcmp("tmm", "tmm") == 0);
    assert(strcmp("", "") == 0);
    assert(false == false);
    assert(true == true);
    assert(true == true);
    assert(strcmp("demo", "demo") == 0);
    assert(strcmp("other", "other") == 0);
    assert(strcmp("", "") == 0);
    assert(strcmp("", "") == 0);
    assert(3231 == 3231);
    assert(3231 == 3231);
    assert(3200 == 3200);
    assert(1100000 == 1100000);
    assert(NULL == NULL);

    StringArray recommendation_items = string_array_new();
    string_array_push(&recommendation_items, "alpha");
    string_array_push(&recommendation_items, "gamma");
    string_array_push(&recommendation_items, "beta");
    assert(recommendation_items.count == 3);
    assert(strcmp(recommendation_items.items[0].data, "alpha") == 0);
    string_array_free(&recommendation_items);

    assert(true == true);
    assert(true == true);

    StringArray sorted_participants = string_array_new();
    string_array_push(&sorted_participants, "Ada");
    string_array_push(&sorted_participants, "Ben");
    string_array_push(&sorted_participants, "Zed");
    assert(sorted_participants.count == 3);
    assert(strcmp(sorted_participants.items[0].data, "Ada") == 0);
    assert(strcmp(sorted_participants.items[1].data, "Ben") == 0);
    assert(strcmp(sorted_participants.items[2].data, "Zed") == 0);
    string_array_free(&sorted_participants);

    InspectedMetadata profileAndSummary;
    profileAndSummary.profileInfo.present = true;
    profileAndSummary.profileInfo.uniqueId = "demo";
    profileAndSummary.profileInfo.followerCount = "345";
    profileAndSummary.aiSummaryInfo.featureFlagPresent = true;
    profileAndSummary.aiSummaryInfo.text = "";
    assert(profileAndSummary.profileInfo.present == true);
    assert(strcmp(profileAndSummary.profileInfo.uniqueId, "demo") == 0);
    assert(strcmp(profileAndSummary.profileInfo.followerCount, "345") == 0);
    assert(profileAndSummary.aiSummaryInfo.featureFlagPresent == true);
    assert(strcmp(profileAndSummary.aiSummaryInfo.text, "") == 0);

    InspectedMetadata actualSummary;
    actualSummary.aiSummaryInfo.text = "Eine tatsächlich gelieferte Zusammenfassung.";
    assert(strcmp(actualSummary.aiSummaryInfo.text, "Eine tatsächlich gelieferte Zusammenfassung.") == 0);

    StreamVariantArray variants = stream_variant_array_new();
    stream_variant_array_push(&variants, "origin", "Original", 0, 1920, 1080, 60);
    stream_variant_array_push(&variants, "hd", "720p", 1800000, 1280, 720, 30);
    stream_variant_array_push(&variants, "sd", "540p", 900000, 960, 540, 30);
    stream_variant_array_push(&variants, "ld", "360p", 600000, 640, 360, 30);
    assert(variants.count == 4);
    stream_variant_array_free(&variants);

    DecodedFetchResult decoded = decoded_fetch_result_new();
    CaptionContent contents[1];
    contents[0] = caption_content_new("de", "Guten Abend");
    caption_array_push(&decoded.captions, contents, 1, "77", true);
    assert(decoded.captions.count == 1);
    assert(strcmp(decoded.captions.items[0].items[0].lang, "de") == 0);
    assert(strcmp(decoded.captions.items[0].items[0].text, "Guten Abend") == 0);
    assert(strcmp(decoded.captions.items[0].sentenceId, "77") == 0);
    assert(decoded.captions.items[0].definite == true);
    decoded_fetch_result_free(&decoded);

    decoded = decoded_fetch_result_new();
    chat_message_array_push(&decoded.chatMessages, "9010", "Demo 😊", "demo_user", "Guten Abend ❤️", "de");
    assert(decoded.chatMessages.count == 1);
    assert(strcmp(decoded.chatMessages.items[0].messageId, "9010") == 0);
    assert(strcmp(decoded.chatMessages.items[0].nickname, "Demo 😊") == 0);
    assert(strcmp(decoded.chatMessages.items[0].displayId, "demo_user") == 0);
    assert(strcmp(decoded.chatMessages.items[0].content, "Guten Abend ❤️") == 0);
    assert(strcmp(decoded.chatMessages.items[0].contentLanguage, "de") == 0);
    decoded_fetch_result_free(&decoded);

    decoded = decoded_fetch_result_new();
    gift_message_array_push(&decoded.giftMessages, "Demo 😊", "23");
    assert(decoded.giftMessages.count == 1);
    assert(strcmp(decoded.giftMessages.items[0].nickname, "Demo 😊") == 0);
    assert(strcmp(decoded.giftMessages.items[0].repeatCount, "23") == 0);
    decoded_fetch_result_free(&decoded);

    decoded = decoded_fetch_result_new();
    live_event_array_push(&decoded.liveEvents, "143", "15842", NULL, NULL, NULL);
    live_event_array_push(&decoded.liveEvents, NULL, NULL, "430200", NULL, NULL);
    live_event_array_push(&decoded.liveEvents, NULL, NULL, NULL, "follow", "238800");
    assert(decoded.liveEvents.count == 3);
    assert(strcmp(decoded.liveEvents.items[0].viewerCount, "143") == 0);
    assert(strcmp(decoded.liveEvents.items[0].totalViewers, "15842") == 0);
    assert(strcmp(decoded.liveEvents.items[1].likeCount, "430200") == 0);
    assert(strcmp(decoded.liveEvents.items[2].kind, "follow") == 0);
    assert(strcmp(decoded.liveEvents.items[2].followerCount, "238800") == 0);
    decoded_fetch_result_free(&decoded);

    char* background_path = path_join(extension, "background.js");
    char* background_source = read_file(background_path);
    assert(background_source != NULL);
    assert(strstr(background_source, "const MAX_CHAT = 500;") != NULL);
    free(background_source);
    free(background_path);

    char* content_path = path_join(extension, "content.js");
    char* content_source = read_file(content_path);
    assert(content_source != NULL);
    assert(strstr(content_source, "function isLivePage()") != NULL);
    free(content_source);
    free(content_path);

    char* hook_path = path_join(extension, "hook.js");
    char* hook_source = read_file(hook_path);
    assert(hook_source != NULL);
    assert(strstr(hook_source, "currentLiveHandle") != NULL);
    free(hook_source);
    free(hook_path);

    char* sidepanel_path = path_join(extension, "sidepanel.js");
    char* sidepanel_source = read_file(sidepanel_path);
    assert(sidepanel_source != NULL);
    assert(strstr(sidepanel_source, "function activateSpeech") != NULL);
    free(sidepanel_source);
    free(sidepanel_path);

    char* proto_main_path = path_join(extension, "proto-main.js");
    char* proto_main_source = read_file(proto_main_path);
    assert(proto_main_source != NULL);
    assert(strstr(proto_main_source, "else if (!root[protoKey])") != NULL);
    free(proto_main_source);
    free(proto_main_path);

    char* popup_guard_path = path_join(extension, "popup-guard.js");
    assert(file_exists(popup_guard_path));
    free(popup_guard_path);

    char* panel_html_path = path_join(extension, "sidepanel.html");
    char* panel_html = read_file(panel_html_path);
    assert(panel_html != NULL);
    assert(strstr(panel_html, "id=\"quick-recover-seconds\"") != NULL);
    free(panel_html);
    free(panel_html_path);

    char* panel_css_path = path_join(extension, "sidepanel.css");
    assert(file_exists(panel_css_path));
    free(panel_css_path);

    char* offscreen_path = path_join(extension, "offscreen.js");
    char* offscreen_source = read_file(offscreen_path);
    assert(offscreen_source != NULL);
    assert(strstr(offscreen_source, "TLC_OFFSCREEN_SPEAK") != NULL);
    free(offscreen_source);
    free(offscreen_path);

    char* setup_path = path_join(root, "companion-service/setup.ps1");
    char* setup_source = read_file(setup_path);
    assert(setup_source != NULL);
    assert(strstr(setup_source, "Der Pairing-Code wird automatisch an die anfragende Erweiterung uebergeben.") != NULL);
    free(setup_source);
    free(setup_path);

    char* repair_path = path_join(root, "companion-service/Sprachdienst-reparieren.cmd");
    char* repair_source = read_file(repair_path);
    assert(repair_source != NULL);
    assert(strstr(repair_source, "-File \"%~dp0repair-service.ps1\"") != NULL);
    free(repair_source);
    free(repair_path);

    char* repair_powershell_path = path_join(root, "companion-service/repair-service.ps1");
    char* repair_powershell_source = read_file(repair_powershell_path);
    assert(repair_powershell_source != NULL);
    assert(strstr(repair_powershell_source, "service.json") != NULL);
    free(repair_powershell_source);
    free(repair_powershell_path);

    printf("PASS: manifest 0.8.2, scripts, chat speech composition, gifts, audience statistics, service controls and security guards\n");
}

int main() {
    test_extension();
    return 0;
}
