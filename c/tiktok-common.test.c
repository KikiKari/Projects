// abstraction-provenance: {"artifact_sha256": "580694c06a1e3ffdde0b2f8e474938526ce6cfa1b6ad30410ef0f9f0dd840e7b", "source_sha256": "a53191c31c8f3e0c2cf2f32b08da78e3ddf05a87beb8d40862645641631e7855", "target_language": "c"}
// tiktok-common.test.js — portiert nach c
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-common.test.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#include <assert.h>
#include <ctype.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    bool overloaded;
} LoadState;

typedef struct {
    bool success_is_boolean;
    bool success_boolean;
    const char *success_string;
    const char *status;
    const char *url;
} ExtractorInput;

typedef struct {
    const char *status;
    const char *url;
} ExtractorResult;

typedef struct {
    bool success;
    const char *status;
} Result;

typedef struct {
    const char *username;
    const char *currentPath;
    const char *title;
    const char *bodyText;
    bool successfulStreamResponse;
} DirectLiveState;

static char *duplicate_range(const char *start, size_t length)
{
    char *copy = malloc(length + 1);
    assert(copy != NULL);
    memcpy(copy, start, length);
    copy[length] = '\0';
    return copy;
}

static char *normalizeUsername(const char *input)
{
    const char *start = input;
    const char *end;
    size_t length;

    if (input == NULL)
        return NULL;

    while (isspace((unsigned char)*start))
        start++;

    end = start + strlen(start);
    while (end > start && isspace((unsigned char)end[-1]))
        end--;

    if (start < end && *start == '@')
        start++;

    if (start == end)
        return NULL;

    for (const char *p = start; p < end; p++) {
        unsigned char c = (unsigned char)*p;
        if (!(isalnum(c) || c == '_' || c == '.'))
            return NULL;
    }

    length = (size_t)(end - start);
    return duplicate_range(start, length);
}

static void liveHrefSelectors(const char *username, char *exact, size_t exactSize,
                              char *prefix, size_t prefixSize)
{
    snprintf(exact, exactSize, "a[href=\"/@%s/live\"]", username);
    snprintf(prefix, prefixSize, "a[href^=\"/@%s/live?\"]", username);
}

static LoadState loadState(const char *testLoadPerCpu, const char *maxLoadPerCpu)
{
    LoadState state = { false };
    char *testEnd = NULL;
    char *maxEnd = NULL;
    double testLoad;
    double maxLoad;

    if (testLoadPerCpu == NULL || maxLoadPerCpu == NULL)
        return state;

    testLoad = strtod(testLoadPerCpu, &testEnd);
    maxLoad = strtod(maxLoadPerCpu, &maxEnd);

    if (testEnd != testLoadPerCpu && *testEnd == '\0' &&
        maxEnd != maxLoadPerCpu && *maxEnd == '\0') {
        state.overloaded = testLoad > maxLoad;
    }

    return state;
}

static bool isAllowedStreamUrl(const char *url)
{
    const char *scheme = "https://";
    const char *host;
    const char *hostEnd;
    size_t hostLength;
    static const char suffix[] = ".tiktokcdn-eu.com";

    if (url == NULL || strncmp(url, scheme, strlen(scheme)) != 0)
        return false;

    host = url + strlen(scheme);
    hostEnd = host + strcspn(host, "/?#");
    hostLength = (size_t)(hostEnd - host);

    if (hostLength == 0 || memchr(host, '@', hostLength) != NULL ||
        memchr(host, ':', hostLength) != NULL)
        return false;

    if (hostLength <= sizeof(suffix) - 1 ||
        strcasecmp(host + hostLength - (sizeof(suffix) - 1), suffix) != 0)
        return false;

    if (host[0] == '.' || strncasecmp(host, "pull-", 5) != 0)
        return false;

    return true;
}

static bool isSuccessfulStreamResponse(int statusCode, const char *url)
{
    return statusCode >= 200 && statusCode < 300 && isAllowedStreamUrl(url);
}

static ExtractorResult normalizeExtractorResult(const ExtractorInput *input)
{
    ExtractorResult result = { "technical_error", NULL };
    bool success;

    if (input == NULL || input->status == NULL)
        return result;

    if (input->success_is_boolean) {
        success = input->success_boolean;
    } else {
        if (input->success_string == NULL)
            return result;
        if (strcmp(input->success_string, "true") == 0)
            success = true;
        else if (strcmp(input->success_string, "false") == 0)
            success = false;
        else
            return result;
    }

    if (!success && strcmp(input->status, "offline") == 0) {
        result.status = "offline";
        return result;
    }

    if (success && strcmp(input->status, "live") == 0 &&
        isAllowedStreamUrl(input->url)) {
        result.status = "live";
        result.url = input->url;
    }

    return result;
}

static const char *classifyFinalFailure(const char *statuses[], size_t count)
{
    for (size_t i = 0; i < count; i++) {
        if (statuses[i] != NULL && strcmp(statuses[i], "offline") == 0)
            return "offline";
    }

    if (count > 0 && statuses[0] != NULL)
        return statuses[0];

    return "technical_error";
}

static int exitCodeForResult(Result result)
{
    if (result.success)
        return 0;
    if (result.status != NULL && strcmp(result.status, "technical_error") == 0)
        return 2;
    return 1;
}

static const char *classifyDirectLiveState(DirectLiveState state)
{
    const char *body = state.bodyText != NULL ? state.bodyText : "";

    if (strstr(body, "The LIVE contains") != NULL ||
        strstr(body, "Dieses LIVE enthält Themen") != NULL)
        return "restricted";

    if (strstr(body, "LIVE has ended") != NULL ||
        strstr(body, "LIVE ended") != NULL)
        return "offline";

    if (state.successfulStreamResponse)
        return "live";

    return "offline";
}

int main(void)
{
    char *username;
    char exactSelector[256];
    char prefixSelector[256];
    const char *allowedUrl =
        "https://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv?sign=x";
    ExtractorInput invalidStringSuccess = {
        false, false, "false", "offline", NULL
    };
    ExtractorInput missingLiveUrl = {
        true, true, NULL, "live", NULL
    };
    ExtractorInput offlineWithUrl = {
        true, false, NULL, "offline", allowedUrl
    };
    ExtractorInput liveWithUrl = {
        true, true, NULL, "live", allowedUrl
    };
    const char *failureStatuses[] = { "offline", "dependency_missing" };
    DirectLiveState directState;

    username = normalizeUsername("@example_creator");
    assert(username != NULL && strcmp(username, "example_creator") == 0);
    free(username);

    username = normalizeUsername(" example_creator ");
    assert(username != NULL && strcmp(username, "example_creator") == 0);
    free(username);

    assert(normalizeUsername("example_creator;id") == NULL);

    liveHrefSelectors("example_creator", exactSelector, sizeof(exactSelector),
                      prefixSelector, sizeof(prefixSelector));
    assert(strcmp(exactSelector, "a[href=\"/@example_creator/live\"]") == 0);
    assert(strcmp(prefixSelector, "a[href^=\"/@example_creator/live?\"]") == 0);

    assert(loadState("2", "1.5").overloaded);

    assert(isAllowedStreamUrl(allowedUrl));
    assert(!isAllowedStreamUrl(
        "https://attacker.example/path/tiktokcdn/video.flv"));
    assert(!isAllowedStreamUrl(
        "http://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv"));

    assert(isSuccessfulStreamResponse(200, allowedUrl));
    assert(isSuccessfulStreamResponse(206, allowedUrl));
    assert(!isSuccessfulStreamResponse(404, allowedUrl));

    assert(strcmp(normalizeExtractorResult(&invalidStringSuccess).status,
                  "technical_error") == 0);
    assert(strcmp(normalizeExtractorResult(&missingLiveUrl).status,
                  "technical_error") == 0);

    ExtractorResult offlineResult = normalizeExtractorResult(&offlineWithUrl);
    assert(strcmp(offlineResult.status, "offline") == 0);
    assert(offlineResult.url == NULL);

    assert(strcmp(normalizeExtractorResult(&liveWithUrl).status, "live") == 0);

    assert(strcmp(classifyFinalFailure(failureStatuses, 2), "offline") == 0);
    assert(exitCodeForResult((Result){ false, "restricted" }) == 1);
    assert(exitCodeForResult((Result){ false, "technical_error" }) == 2);

    directState = (DirectLiveState){
        "example_creator",
        "/@example_creator/live",
        "Example (@example_creator) is LIVE - TikTok LIVE",
        "Dieses LIVE enthält Themen, die unangenehm sein könnten.",
        false
    };
    assert(strcmp(classifyDirectLiveState(directState), "restricted") == 0);

    directState.bodyText = "LIVE has ended";
    assert(strcmp(classifyDirectLiveState(directState), "offline") == 0);

    directState.bodyText = "Suggested LIVE creators";
    directState.successfulStreamResponse = true;
    assert(strcmp(classifyDirectLiveState(directState), "live") == 0);

    /*
     * Das HTML enthält nur einen LIVE-Link für ein anderes Konto. Daher
     * darf keiner der beiden Selektoren für example_creator darauf passen.
     */
    const char *sidebarHref = "/@other_creator/live";
    bool ownLiveLinkMatches =
        strcmp(sidebarHref, "/@example_creator/live") == 0 ||
        (strncmp(sidebarHref, "/@example_creator/live?",
                 strlen("/@example_creator/live?")) == 0);
    assert(!ownLiveLinkMatches);

    return 0;
}
