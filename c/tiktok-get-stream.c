// abstraction-provenance: {"artifact_sha256": "21b07ee4a4a1ac42ba0342ade45654ab9bc40eabaf47e66ef3a1b600a3f7ec83", "source_sha256": "1c74aa0ec785639584af8f4d4e128e120c85d9712a7fca7650c80bfc0c1fe946", "target_language": "c"}
// tiktok-get-stream.js — portiert nach c
// Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-get-stream.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#include <errno.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static const char node_script[] =
"const { chromium } = require('playwright');\n"
"const os = require('os');\n"
"const path = require('path');\n"
"const util = require('util');\n"
"const execFilePromise = util.promisify(require('child_process').execFile);\n"
"const rawUsername = process.argv[1];\n"
"if (!rawUsername) {\n"
"  console.error('Usage: node tiktok-get-stream.js <username>');\n"
"  process.exit(1);\n"
"}\n"
"const username = rawUsername.replace(/^@+/, '');\n"
"if (!username) {\n"
"  console.error('Username must not be empty');\n"
"  process.exit(1);\n"
"}\n"
"function rejectBusyNode() {\n"
"  const limit = Number(process.env.TIKTOK_MAX_LOAD_PER_CPU);\n"
"  if (!Number.isFinite(limit) || limit <= 0) return;\n"
"  const cpuCount = Math.max(1, os.cpus().length);\n"
"  const normalizedLoad = os.loadavg()[0] / cpuCount;\n"
"  if (normalizedLoad > limit) {\n"
"    console.error('NODE_BUSY normalizedLoad=' + normalizedLoad.toFixed(2) + ' limit=' + limit);\n"
"    process.exit(75);\n"
"  }\n"
"}\n"
"rejectBusyNode();\n"
"async function verifyLiveStatus(name) {\n"
"  const checkerPath = path.join(process.argv[2], 'tiktok-check-profile.js');\n"
"  try {\n"
"    const { stdout } = await execFilePromise(process.execPath, [checkerPath, name], {\n"
"      env: process.env, timeout: 60000, maxBuffer: 1024 * 1024\n"
"    });\n"
"    const result = JSON.parse(stdout);\n"
"    return result.isLive === true;\n"
"  } catch (error) {\n"
"    const output = error.stdout || error.stderr;\n"
"    if (output) {\n"
"      try {\n"
"        const result = JSON.parse(output);\n"
"        return result.isLive === true;\n"
"      } catch (parseError) {}\n"
"    }\n"
"    return false;\n"
"  }\n"
"}\n"
"async function getStreamUrl(name) {\n"
"  if (!await verifyLiveStatus(name)) {\n"
"    console.error(JSON.stringify({\n"
"      username: name, isLive: false, error: 'User is not currently live.',\n"
"      timestamp: new Date().toISOString()\n"
"    }));\n"
"    return false;\n"
"  }\n"
"  const browser = await chromium.launch({ headless: true });\n"
"  const context = await browser.newContext({\n"
"    userAgent: 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'\n"
"  });\n"
"  const page = await context.newPage();\n"
"  const flvUrls = [];\n"
"  page.on('request', request => {\n"
"    const url = request.url();\n"
"    if (url.includes('.flv') || url.includes('pull-flv')) {\n"
"      flvUrls.push({ url, type: request.resourceType(), timestamp: new Date().toISOString() });\n"
"    }\n"
"  });\n"
"  try {\n"
"    await page.goto('https://www.tiktok.com/@' + name + '/live', { waitUntil: 'load', timeout: 60000 });\n"
"    await page.waitForTimeout(3000);\n"
"    const acceptButton = await page.$('button[data-e2e=\"cookie-banner-accept\"]');\n"
"    if (acceptButton) {\n"
"      await acceptButton.click();\n"
"      await page.waitForTimeout(1000);\n"
"    }\n"
"    await page.waitForTimeout(8000);\n"
"    await page.waitForTimeout(10000);\n"
"    const video = await page.$('video');\n"
"    if (video) {\n"
"      await video.evaluate(v => v.play()).catch(() => {});\n"
"      await page.waitForTimeout(3000);\n"
"    }\n"
"    await browser.close();\n"
"    if (flvUrls.length > 0) {\n"
"      const uniqueUrls = [...new Map(flvUrls.map(item => [item.url, item])).values()];\n"
"      const getQuality = url => {\n"
"        const suffixRanks = [\n"
"          ['_origin.', 600], ['_uhd_60.', 550], ['_uhd.', 540],\n"
"          ['_hd_60.', 500], ['_hd.', 450], ['_sd.', 350], ['_ld.', 250]\n"
"        ];\n"
"        for (const [suffix, rank] of suffixRanks) {\n"
"          if (url.includes(suffix)) return rank;\n"
"        }\n"
"        const match = url.match(/(\\d+)p/);\n"
"        return match ? parseInt(match[1]) : 0;\n"
"      };\n"
"      uniqueUrls.sort((a, b) => getQuality(b.url) - getQuality(a.url));\n"
"      console.log(JSON.stringify({\n"
"        username: name, isLive: true, streamCount: uniqueUrls.length,\n"
"        streams: uniqueUrls, vlcCommand: 'vlc \"' + uniqueUrls[0].url + '\"',\n"
"        timestamp: new Date().toISOString()\n"
"      }, null, 2));\n"
"      return true;\n"
"    }\n"
"    console.error(JSON.stringify({\n"
"      username: name, isLive: false,\n"
"      error: 'No stream URLs found - user may not be live',\n"
"      timestamp: new Date().toISOString()\n"
"    }));\n"
"    return false;\n"
"  } catch (error) {\n"
"    await browser.close();\n"
"    console.error(JSON.stringify({\n"
"      error: true, message: error.message, timestamp: new Date().toISOString()\n"
"    }));\n"
"    return false;\n"
"  }\n"
"}\n"
"getStreamUrl(username).then(success => {\n"
"  process.exit(success ? 0 : 1);\n"
"}).catch(error => {\n"
"  console.error(JSON.stringify({\n"
"    error: true, message: error.message, timestamp: new Date().toISOString()\n"
"  }));\n"
"  process.exit(1);\n"
"});\n";

static int find_program_directory(const char *argv0, char *directory, size_t size)
{
    char executable[PATH_MAX];
    ssize_t length = readlink("/proc/self/exe", executable, sizeof(executable) - 1);

    if (length < 0) {
        char resolved[PATH_MAX];
        if (!realpath(argv0, resolved)) {
            if (getcwd(directory, size) == NULL)
                return -1;
            return 0;
        }
        if (strlen(resolved) >= sizeof(executable))
            return -1;
        strcpy(executable, resolved);
    } else {
        executable[length] = '\0';
    }

    char *slash = strrchr(executable, '/');
    if (slash == NULL) {
        if (strlen(".") + 1 > size)
            return -1;
        strcpy(directory, ".");
        return 0;
    }
    if (slash == executable)
        slash[1] = '\0';
    else
        *slash = '\0';

    if (strlen(executable) + 1 > size)
        return -1;
    strcpy(directory, executable);
    return 0;
}

int main(int argc, char **argv)
{
    if (argc < 2 || argv[1][0] == '\0') {
        fprintf(stderr, "Usage: tiktok-get-stream <username>\n");
        return 1;
    }

    char directory[PATH_MAX];
    if (find_program_directory(argv[0], directory, sizeof(directory)) != 0) {
        fprintf(stderr, "Unable to determine program directory: %s\n", strerror(errno));
        return 1;
    }

    char *const node_argv[] = {
        (char *)"node",
        (char *)"-e",
        (char *)node_script,
        argv[1],
        directory,
        NULL
    };

    execvp("node", node_argv);
    fprintf(stderr, "Unable to start Node.js: %s\n", strerror(errno));
    return 127;
}
