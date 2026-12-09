#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "aa7ce58df196594e0c885764dcfae3a7665810d397981be5ebeb8782745ed530", "source_sha256": "502dcda47466a4ab74da59badbe4b12c4782ed031c43d5038f8bd8534373cd35", "target_language": "javascript"}
// model_usage.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway1:skills/model-usage/scripts/model_usage.py
// auch in: OpenClaw@gateway2:skills/model-usage/scripts/model_usage.py
// Erzeugt: 2026-12-09 durch ABSTRACTIONS_MANAGER.py

/**
 * Summarize CodexBar local cost usage by model.
 *
 * Defaults to current model (most recent daily entry), or list all models.
 */

import { createInterface } from 'node:readline';
import { createReadStream } from 'node:fs';
import { stdin, stdout, stderr } from 'node:process';
import { spawn } from 'node:child_process';
import * as path from 'node:path';
import * as url from 'node:url';

const __filename = url.fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

/**
 * Print error message to stderr
 * @param {string} msg
 */
function eprint(msg) {
    stderr.write(msg + '\n');
}

/**
 * Run codexbar cost command and return parsed JSON
 * @param {string} provider
 * @returns {Promise<Array<Object>>}
 */
async function runCodexbarCost(provider) {
    const cmd = ['codexbar', 'cost', '--format', 'json', '--provider', provider];
    return new Promise((resolve, reject) => {
        const child = spawn(cmd[0], cmd.slice(1), { stdio: ['pipe', 'pipe', 'pipe'] });
        let output = '';
        let error = '';

        child.stdout.on('data', (data) => {
            output += data.toString();
        });

        child.stderr.on('data', (data) => {
            error += data.toString();
        });

        child.on('close', (code) => {
            if (code !== 0) {
                reject(new Error(`codexbar cost failed (exit ${code}).`));
                return;
            }
            try {
                const payload = JSON.parse(output);
                if (!Array.isArray(payload)) {
                    reject(new Error('Expected codexbar cost JSON array.'));
                    return;
                }
                resolve(payload);
            } catch (e) {
                reject(new Error(`Failed to parse codexbar JSON output: ${e.message}`));
            }
        });

        child.on('error', (err) => {
            if (err.code === 'ENOENT') {
                reject(new Error('codexbar not found on PATH. Install CodexBar CLI first.'));
            } else {
                reject(err);
            }
        });
    });
}

/**
 * Load payload from file or stdin, or run codexbar cost
 * @param {string|null} inputPath
 * @param {string} provider
 * @returns {Promise<Object>}
 */
async function loadPayload(inputPath, provider) {
    let raw;
    if (inputPath) {
        if (inputPath === '-') {
            raw = await readStdin();
        } else {
            raw = await readFile(inputPath);
        }
    } else {
        return await runCodexbarCost(provider);
    }

    let data;
    try {
        data = JSON.parse(raw);
    } catch (e) {
        throw new Error(`Failed to parse JSON input: ${e.message}`);
    }

    if (Array.isArray(data)) {
        for (const entry of data) {
            if (typeof entry === 'object' && entry !== null && entry.provider === provider) {
                return entry;
            }
        }
        throw new Error(`Provider '${provider}' not found in codexbar payload.`);
    }

    if (typeof data === 'object' && data !== null) {
        return data;
    }

    throw new Error('Unsupported JSON input format.');
}

/**
 * Read entire stdin as string
 * @returns {Promise<string>}
 */
function readStdin() {
    return new Promise((resolve, reject) => {
        let data = '';
        stdin.setEncoding('utf8');
        stdin.on('data', chunk => {
            data += chunk;
        });
        stdin.on('end', () => resolve(data));
        stdin.on('error', reject);
    });
}

/**
 * Read entire file as string
 * @param {string} filePath
 * @returns {Promise<string>}
 */
function readFile(filePath) {
    return new Promise((resolve, reject) => {
        const chunks = [];
        const stream = createReadStream(filePath, { encoding: 'utf8' });
        stream.on('data', chunk => chunks.push(chunk));
        stream.on('end', () => resolve(chunks.join('')));
        stream.on('error', reject);
    });
}

/**
 * Parse daily entries from payload
 * @param {Object} payload
 * @returns {Array<Object>}
 */
function parseDailyEntries(payload) {
    const daily = payload.daily;
    if (!Array.isArray(daily)) {
        return [];
    }
    return daily.filter(entry => typeof entry === 'object' && entry !== null);
}

/**
 * Parse date string to Date object
 * @param {string} value
 * @returns {Date|null}
 */
function parseDate(value) {
    if (typeof value !== 'string') return null;
    const match = value.match(/^(\d{4})-(\d{2})-(\d{2})$/);
    if (!match) return null;
    const year = parseInt(match[1], 10);
    const month = parseInt(match[2], 10) - 1;
    const day = parseInt(match[3], 10);
    const d = new Date(year, month, day);
    if (d.getFullYear() !== year || d.getMonth() !== month || d.getDate() !== day) {
        return null;
    }
    return d;
}

/**
 * Filter entries by last N days
 * @param {Array<Object>} entries
 * @param {number|null} days
 * @returns {Array<Object>}
 */
function filterByDays(entries, days) {
    if (!days || days <= 0) return entries;
    const cutoff = new Date();
    cutoff.setDate(cutoff.getDate() - (days - 1));
    cutoff.setHours(0, 0, 0, 0);
    return entries.filter(entry => {
        const dayStr = entry.date;
        if (typeof dayStr !== 'string') return false;
        const d = parseDate(dayStr);
        if (!d) return false;
        return d >= cutoff;
    });
}

/**
 * Aggregate costs by model name
 * @param {Iterable<Object>} entries
 * @returns {Object<string, number>}
 */
function aggregateCosts(entries) {
    const totals = {};
    for (const entry of entries) {
        const breakdowns = entry.modelBreakdowns;
        if (!Array.isArray(breakdowns)) continue;
        for (const item of breakdowns) {
            if (typeof item !== 'object' || item === null) continue;
            const model = item.modelName;
            const cost = item.cost;
            if (typeof model !== 'string') continue;
            if (typeof cost !== 'number') continue;
            totals[model] = (totals[model] || 0) + cost;
        }
    }
    return totals;
}

/**
 * Pick current model from entries (most recent with cost data)
 * @param {Array<Object>} entries
 * @returns {[string|null, string|null]}
 */
function pickCurrentModel(entries) {
    if (!entries.length) return [null, null];
    const sorted = [...entries].sort((a, b) => {
        const da = a.date || '';
        const db = b.date || '';
        return da.localeCompare(db);
    });

    for (let i = sorted.length - 1; i >= 0; i--) {
        const entry = sorted[i];
        const breakdowns = entry.modelBreakdowns;
        if (Array.isArray(breakdowns) && breakdowns.length) {
            const scored = [];
            for (const item of breakdowns) {
                if (typeof item !== 'object' || item === null) continue;
                const model = item.modelName;
                const cost = item.cost;
                if (typeof model === 'string' && typeof cost === 'number') {
                    scored.push({ model, cost });
                }
            }
            if (scored.length) {
                scored.sort((a, b) => b.cost - a.cost);
                const dateStr = typeof entry.date === 'string' ? entry.date : null;
                return [scored[0].model, dateStr];
            }
        }
        const modelsUsed = entry.modelsUsed;
        if (Array.isArray(modelsUsed) && modelsUsed.length) {
            const last = modelsUsed[modelsUsed.length - 1];
            if (typeof last === 'string') {
                const dateStr = typeof entry.date === 'string' ? entry.date : null;
                return [last, dateStr];
            }
        }
    }
    return [null, null];
}

/**
 * Format USD value
 * @param {number|null} value
 * @returns {string}
 */
function usd(value) {
    if (value === null || value === undefined) return '—';
    return new Intl.NumberFormat('en-US', { style: 'currency', currency: 'USD' }).format(value);
}

/**
 * Get latest day cost for a specific model
 * @param {Array<Object>} entries
 * @param {string} model
 * @returns {[string|null, number|null]}
 */
function latestDayCost(entries, model) {
    if (!entries.length) return [null, null];
    const sorted = [...entries].sort((a, b) => {
        const da = a.date || '';
        const db = b.date || '';
        return da.localeCompare(db);
    });

    for (let i = sorted.length - 1; i >= 0; i--) {
        const entry = sorted[i];
        const breakdowns = entry.modelBreakdowns;
        if (!Array.isArray(breakdowns)) continue;
        for (const item of breakdowns) {
            if (typeof item !== 'object' || item === null) continue;
            if (item.modelName === model) {
                const cost = typeof item.cost === 'number' ? item.cost : null;
                const day = typeof entry.date === 'string' ? entry.date : null;
                return [day, cost];
            }
        }
    }
    return [null, null];
}

/**
 * Render text output for current mode
 * @param {string} provider
 * @param {string} model
 * @param {string|null} latestDate
 * @param {number|null} totalCost
 * @param {number|null} latestCost
 * @param {string|null} latestCostDate
 * @param {number} entryCount
 * @returns {string}
 */
function renderTextCurrent(provider, model, latestDate, totalCost, latestCost, latestCostDate, entryCount) {
    const lines = [
        `Provider: ${provider}`,
        `Current model: ${model}`,
    ];
    if (latestDate) {
        lines.push(`Latest model date: ${latestDate}`);
    }
    lines.push(`Total cost (rows): ${usd(totalCost)}`);
    if (latestCostDate) {
        lines.push(`Latest day cost: ${usd(latestCost)} (${latestCostDate})`);
    }
    lines.push(`Daily rows: ${entryCount}`);
    return lines.join('\n');
}

/**
 * Render text output for all mode
 * @param {string} provider
 * @param {Object<string, number>} totals
 * @returns {string}
 */
function renderTextAll(provider, totals) {
    const lines = [
        `Provider: ${provider}`,
        'Models:'
    ];
    const sorted = Object.entries(totals).sort((a, b) => b[1] - a[1]);
    for (const [model, cost] of sorted) {
        lines.push(`- ${model}: ${usd(cost)}`);
    }
    return lines.join('\n');
}

/**
 * Build JSON output for current mode
 * @param {string} provider
 * @param {string} model
 * @param {string|null} latestDate
 * @param {number|null} totalCost
 * @param {number|null} latestCost
 * @param {string|null} latestCostDate
 * @param {number} entryCount
 * @returns {Object}
 */
function buildJsonCurrent(provider, model, latestDate, totalCost, latestCost, latestCostDate, entryCount) {
    return {
        provider,
        mode: 'current',
        model,
        latestModelDate: latestDate,
        totalCostUSD: totalCost,
        latestDayCostUSD: latestCost,
        latestDayCostDate: latestCostDate,
        dailyRowCount: entryCount,
    };
}

/**
 * Build JSON output for all mode
 * @param {string} provider
 * @param {Object<string, number>} totals
 * @returns {Object}
 */
function buildJsonAll(provider, totals) {
    const sorted = Object.entries(totals).sort((a, b) => b[1] - a[1]);
    return {
        provider,
        mode: 'all',
        models: sorted.map(([model, cost]) => ({
            model,
            totalCostUSD: cost
        }))
    };
}

/**
 * Parse command line arguments
 * @returns {Object}
 */
function parseArgs() {
    const args = {};
    const argv = process.argv.slice(2);
    let i = 0;
    while (i < argv.length) {
        const arg = argv[i];
        if (arg === '--provider') {
            args.provider = argv[++i];
        } else if (arg === '--mode') {
            args.mode = argv[++i];
        } else if (arg === '--model') {
            args.model = argv[++i];
        } else if (arg === '--input') {
            args.input = argv[++i];
        } else if (arg === '--days') {
            args.days = parseInt(argv[++i], 10);
        } else if (arg === '--format') {
            args.format = argv[++i];
        } else if (arg === '--pretty') {
            args.pretty = true;
        } else {
            // Skip unknown args or handle error
        }
        i++;
    }
    return args;
}

/**
 * Main function
 * @returns {Promise<number>}
 */
async function main() {
    const args = parseArgs();

    // Defaults
    if (!args.provider) args.provider = 'codex';
    if (!args.mode) args.mode = 'current';
    if (!args.format) args.format = 'text';

    // Validate provider
    if (args.provider !== 'codex' && args.provider !== 'claude') {
        eprint('Provider must be "codex" or "claude".');
        return 1;
    }

    // Validate mode
    if (args.mode !== 'current' && args.mode !== 'all') {
        eprint('Mode must be "current" or "all".');
        return 1;
    }

    // Validate format
    if (args.format !== 'text' && args.format !== 'json') {
        eprint('Format must be "text" or "json".');
        return 1;
    }

    try {
        const payload = await loadPayload(args.input, args.provider);
        let entries = parseDailyEntries(payload);
        entries = filterByDays(entries, args.days);

        if (args.mode === 'current') {
            let model = args.model;
            let latestDate = null;

            if (!model) {
                [model, latestDate] = pickCurrentModel(entries);
            }

            if (!model) {
                eprint('No model data found in codexbar cost payload.');
                return 2;
            }

            const totals = aggregateCosts(entries);
            const totalCost = totals[model] || 0;
            const [latestCostDate, latestCost] = latestDayCost(entries, model);

            if (args.format === 'json') {
                const payloadOut = buildJsonCurrent(
                    args.provider,
                    model,
                    latestDate,
                    totalCost,
                    latestCost,
                    latestCostDate,
                    entries.length
                );
                const indent = args.pretty ? 2 : null;
                stdout.write(JSON.stringify(payloadOut, null, indent));
                stdout.write('\n');
            } else {
                stdout.write(renderTextCurrent(
                    args.provider,
                    model,
                    latestDate,
                    totalCost,
                    latestCost,
                    latestCostDate,
                    entries.length
                ));
                stdout.write('\n');
            }
            return 0;
        }

        // Mode: all
        const totals = aggregateCosts(entries);
        if (!Object.keys(totals).length) {
            eprint('No model breakdowns found in codexbar cost payload.');
            return 2;
        }

        if (args.format === 'json') {
            const payloadOut = buildJsonAll(args.provider, totals);
            const indent = args.pretty ? 2 : null;
            stdout.write(JSON.stringify(payloadOut, null, indent));
            stdout.write('\n');
        } else {
            stdout.write(renderTextAll(args.provider, totals));
            stdout.write('\n');
        }
        return 0;
    } catch (err) {
        eprint(err.message);
        return 1;
    }
}

// Run main
main().then(code => process.exit(code)).catch(err => {
    eprint(err.message);
    process.exit(1);
});
