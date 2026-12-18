// abstraction-provenance: {"artifact_sha256": "134ce8ca72c71a1949389eb47256cdd6ef1efcef572147085c36984701aa8a3a", "source_sha256": "caa5e1eb5eafa12d27e2f5598f79ab28ec8331bd8906b06077fb360657f28245", "target_language": "c"}
// status-overview-panel.css — portiert nach c
// Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/status-overview-panel.css
// Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stddef.h>

#define ARRAY_LEN(a) (sizeof(a) / sizeof((a)[0]))

typedef struct {
    const char *property;
    const char *value;
} Declaration;

typedef struct {
    const char *selector;
    const Declaration *decls;
    size_t decl_count;
    int blank_after;
} Rule;

static const Declaration overview_row_decls[] = {
    {"display", "grid"},
    {"grid-template-columns", "24px minmax(0,1fr) 11px 22px auto"},
    {"gap", "7px"},
    {"align-items", "center"},
    {"margin", "6px 0"}
};

static const Declaration overview_row_input_decls[] = {
    {"min-width", "0"},
    {"width", "100%"}
};

static const Declaration overview_state_decls[] = {
    {"width", "11px"},
    {"height", "11px"},
    {"border-radius", "50%"},
    {"background", "#888"}
};

static const Declaration overview_state_online_decls[] = {
    {"background", "var(--good)"},
    {"box-shadow", "0 0 0 3px color-mix(in srgb, var(--good) 15%, transparent)"}
};

static const Declaration overview_state_offline_decls[] = {
    {"background", "var(--bad)"},
    {"box-shadow", "0 0 0 3px color-mix(in srgb, var(--bad) 15%, transparent)"}
};

static const Declaration overview_state_checking_decls[] = {
    {"background", "var(--warn)"}
};

static const Declaration overview_state_error_decls[] = {
    {"background", "#e6c200"}
};

static const Declaration overview_count_decls[] = {
    {"font-size", "11px"},
    {"text-align", "center"},
    {"font-variant-numeric", "tabular-nums"}
};

static const Declaration overview_actions_decls[] = {
    {"display", "grid"},
    {"grid-template-columns", "44px repeat(2,minmax(0,1fr))"},
    {"gap", "6px"},
    {"align-items", "stretch"}
};

static const Declaration overview_actions_button_decls[] = {
    {"min-width", "0"},
    {"padding", "8px 2px"},
    {"font-size", "11px"},
    {"white-space", "nowrap"}
};

static const Declaration overview_rows_decls[] = {
    {"display", "flex"},
    {"flex-direction", "column"}
};

static const Declaration monitor_settings_label_decls[] = {
    {"display", "block"},
    {"margin", "12px 0"}
};

static const Declaration monitor_settings_option_input_decls[] = {
    {"appearance", "auto"},
    {"width", "13px"},
    {"height", "13px"},
    {"min-width", "13px"},
    {"background", "none"}
};

static const Declaration overview_link_decls[] = {
    {"padding", "8px 0"},
    {"border-bottom", "1px solid #bbb"},
    {"overflow-wrap", "anywhere"}
};

static const Declaration overview_link_p_decls[] = {
    {"margin", "4px 0"}
};

static const Declaration overview_retry_decls[] = {
    {"width", "24px"},
    {"min-width", "24px"},
    {"height", "26px"},
    {"min-height", "26px"},
    {"padding", "0"},
    {"background-image", "var(--icon-reset)"},
    {"background-size", "20px"},
    {"background-position", "center"},
    {"background-repeat", "no-repeat"}
};

static const Declaration top_setting_input_decls[] = {
    {"appearance", "auto"},
    {"-webkit-appearance", "checkbox"},
    {"width", "13px"},
    {"height", "13px"},
    {"min-width", "13px"},
    {"background", "none"}
};

static const Declaration overview_visually_hidden_decls[] = {
    {"position", "absolute"},
    {"width", "1px"},
    {"height", "1px"},
    {"padding", "0"},
    {"margin", "-1px"},
    {"overflow", "hidden"},
    {"clip", "rect(0,0,0,0)"},
    {"white-space", "nowrap"},
    {"border", "0"}
};

static const Declaration overview_row_hidden_decls[] = {
    {"display", "none"}
};

static const Rule rules[] = {
    {".overview-row", overview_row_decls, ARRAY_LEN(overview_row_decls), 0},
    {".overview-row input", overview_row_input_decls, ARRAY_LEN(overview_row_input_decls), 0},
    {".overview-state", overview_state_decls, ARRAY_LEN(overview_state_decls), 0},
    {".overview-state.online", overview_state_online_decls, ARRAY_LEN(overview_state_online_decls), 0},
    {".overview-state.offline", overview_state_offline_decls, ARRAY_LEN(overview_state_offline_decls), 0},
    {".overview-state.checking", overview_state_checking_decls, ARRAY_LEN(overview_state_checking_decls), 0},
    {".overview-state.error", overview_state_error_decls, ARRAY_LEN(overview_state_error_decls), 0},
    {".overview-count", overview_count_decls, ARRAY_LEN(overview_count_decls), 0},
    {".overview-actions", overview_actions_decls, ARRAY_LEN(overview_actions_decls), 0},
    {".overview-actions button", overview_actions_button_decls, ARRAY_LEN(overview_actions_button_decls), 1},
    {"#overview-rows", overview_rows_decls, ARRAY_LEN(overview_rows_decls), 0},
    {".monitor-settings > label:not(.option-row)", monitor_settings_label_decls, ARRAY_LEN(monitor_settings_label_decls), 0},
    {".monitor-settings .option-row input", monitor_settings_option_input_decls, ARRAY_LEN(monitor_settings_option_input_decls), 0},
    {".overview-link", overview_link_decls, ARRAY_LEN(overview_link_decls), 0},
    {".overview-link p", overview_link_p_decls, ARRAY_LEN(overview_link_p_decls), 1},
    {".overview-row .overview-retry", overview_retry_decls, ARRAY_LEN(overview_retry_decls), 1},
    {".top-setting input", top_setting_input_decls, ARRAY_LEN(top_setting_input_decls), 1},
    {".overview-visually-hidden", overview_visually_hidden_decls, ARRAY_LEN(overview_visually_hidden_decls), 0},
    {".overview-row[hidden]", overview_row_hidden_decls, ARRAY_LEN(overview_row_hidden_decls), 0}
};

static void emit_rule(FILE *out, const Rule *rule)
{
    size_t i;

    fputs(rule->selector, out);
    fputs(" { ", out);

    for (i = 0; i < rule->decl_count; ++i) {
        if (i > 0) {
            fputs("; ", out);
        }
        fputs(rule->decls[i].property, out);
        fputc(':', out);
        fputs(rule->decls[i].value, out);
    }

    fputs("; }\n", out);

    if (rule->blank_after) {
        fputc('\n', out);
    }
}

int main(int argc, char **argv)
{
    FILE *out;
    size_t i;

    if (argc != 2) {
        fprintf(stderr, "Usage: %s <output-file>\n", argv[0]);
        return 1;
    }

    out = fopen(argv[1], "w");
    if (out == NULL) {
        perror(argv[1]);
        return 1;
    }

    for (i = 0; i < ARRAY_LEN(rules); ++i) {
        emit_rule(out, &rules[i]);
    }

    if (fclose(out) != 0) {
        perror("fclose");
        return 1;
    }

    return 0;
}
