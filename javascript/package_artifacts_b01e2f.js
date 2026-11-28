#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "9d103732cceb5be58c157ef49399b542daf673a1d4a81bb716ed266166346831", "source_sha256": "b01e2f07edfb8ddf536da2b96f6dbfe6fbd2dc368e850cf39570a33b70b84102", "target_language": "javascript"}
// package_artifacts.py — portiert nach javascript
// Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/package_artifacts.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const yargs = require('yargs');
const { hideBin } = require('yargs/helpers');
const archiver = require('archiver');

const ROOT = path.resolve(__dirname);
const PROJECT_ROOT = path.resolve(ROOT, '..');
const EXCLUDED_PARTS = new Set(['__pycache__', '.gradle', '.kotlin', '.cxx', 'build', 'DerivedData', 'xcuserdata', 'Pods']);

function addTree(archive, source, prefix = '') {
    const files = getAllFiles(source);
    files.sort();
    
    for (const filePath of files) {
        const relativePath = path.relative(source, filePath);
        const parts = relativePath.split(path.sep);
        
        if (EXCLUDED_PARTS.has(parts[0]) || 
            path.extname(filePath) === '.pyc' || 
            path.extname(filePath) === '.aar') {
            continue;
        }
        
        const archivePath = prefix ? path.posix.join(prefix, relativePath) : relativePath;
        
        const stat = fs.statSync(filePath);
        const mode = path.basename(filePath) === 'gradlew' ? 0o100755 : 0o100644;
        
        archive.file(filePath, {
            name: archivePath,
            mode: mode,
            date: new Date('1980-01-01T00:00:00.000Z')
        });
    }
}

function getAllFiles(dir) {
    let results = [];
    const list = fs.readdirSync(dir);
    
    list.forEach(file => {
        file = path.resolve(dir, file);
        const stat = fs.statSync(file);
        if (stat && stat.isDirectory()) {
            results = results.concat(getAllFiles(file));
        } else {
            results.push(file);
        }
    });
    
    return results;
}

function copyDir(src, dest) {
    fs.mkdirSync(dest, { recursive: true });
    const entries = fs.readdirSync(src, { withFileTypes: true });
    
    for (const entry of entries) {
        const srcPath = path.join(src, entry.name);
        const destPath = path.join(dest, entry.name);
        
        if (entry.isDirectory()) {
            copyDir(srcPath, destPath);
        } else {
            fs.copyFileSync(srcPath, destPath);
        }
    }
}

function rimraf(dir) {
    if (!fs.existsSync(dir)) return;
    
    const entries = fs.readdirSync(dir, { withFileTypes: true });
    for (const entry of entries) {
        const fullPath = path.join(dir, entry.name);
        if (entry.isDirectory()) {
            rimraf(fullPath);
        } else {
            fs.unlinkSync(fullPath);
        }
    }
    fs.rmdirSync(dir);
}

async function createZip(zipPath, callback) {
    return new Promise((resolve, reject) => {
        const output = fs.createWriteStream(zipPath);
        const archive = archiver('zip', {
            zlib: { level: 9 }
        });
        
        output.on('close', () => resolve());
        archive.on('error', err => reject(err));
        
        archive.pipe(output);
        callback(archive);
        archive.finalize();
    });
}

async function main() {
    const argv = yargs(hideBin(process.argv))
        .usage('Usage: $0 [options]')
        .option('output-dir', {
            describe: 'Output directory',
            type: 'string',
            demandOption: true
        })
        .option('android-apk', {
            describe: 'Optional verified mockDebug or shazamDebug APK',
            type: 'string'
        })
        .option('android-source', {
            describe: 'Verified Android source root',
            type: 'string',
            default: path.join(PROJECT_ROOT, 'mobile', 'android')
        })
        .option('ios-source', {
            describe: 'Verified iOS source root',
            type: 'string',
            default: path.join(PROJECT_ROOT, 'mobile', 'ios')
        })
        .option('native-shared-source', {
            describe: 'Shared native audio source root',
            type: 'string',
            default: path.join(PROJECT_ROOT, 'mobile', 'shared')
        })
        .help()
        .argv;

    const outputDir = path.resolve(argv.outputDir);
    fs.mkdirSync(outputDir, { recursive: true });

    const manifestPath = path.join(ROOT, 'browser-extension', 'manifest.json');
    const manifest = JSON.parse(fs.readFileSync(manifestPath, 'utf8'));
    const version = manifest.version;

    const extensionZip = path.join(outputDir, `tiktok-live-companion-extension-${version}.zip`);
    const pluginZip = path.join(outputDir, `tiktok-live-companion-plugin-${version}.zip`);
    const serviceZip = path.join(outputDir, `tiktok-live-companion-service-${version}.zip`);
    const iosSourceZip = path.join(outputDir, `tiktok-live-companion-ios-${version}-source.zip`);
    const androidSourceZip = path.join(outputDir, `tiktok-live-companion-android-${version}-source.zip`);
    const androidApk = path.join(outputDir, `tiktok-live-companion-android-${version}.apk`);
    const extensionDir = path.join(outputDir, `tiktok-live-companion-extension-${version}`);
    const checksumFile = path.join(outputDir, `tiktok-live-companion-${version}-SHA256.txt`);

    const resolvedExtensionDir = path.resolve(extensionDir);
    if (path.dirname(resolvedExtensionDir) !== outputDir) {
        throw new Error("Refusing to package outside the requested output directory");
    }

    if (fs.existsSync(extensionDir)) {
        rimraf(extensionDir);
    }

    copyDir(path.join(ROOT, 'browser-extension'), extensionDir);
    copyDir(path.join(ROOT, 'companion-service'), path.join(extensionDir, 'companion-service'));

    const batchContent = '@echo off\r\ncall "%~dp0companion-service\\Sprachdienst-reparieren.cmd"\r\n';
    fs.writeFileSync(path.join(extensionDir, 'Sprachdienst-reparieren.cmd'), batchContent);

    const packageJson = {
        name: 'tiktok-live-companion-extension-package',
        private: true,
        version: version,
        scripts: {
            setup: 'npm --prefix companion-service run setup --',
            start: 'npm --prefix companion-service start',
            test: 'npm --prefix companion-service test'
        }
    };
    fs.writeFileSync(path.join(extensionDir, 'package.json'), JSON.stringify(packageJson, null, 2) + '\n');

    await createZip(extensionZip, async (archive) => {
        addTree(archive, extensionDir);
    });

    await createZip(pluginZip, async (archive) => {
        addTree(archive, ROOT, 'tiktok-live-companion');
    });

    await createZip(serviceZip, async (archive) => {
        addTree(archive, path.join(ROOT, 'companion-service'));
    });

    const iosSource = path.resolve(argv.iosSource);
    const androidSource = path.resolve(argv.androidSource);

    if (!fs.existsSync(iosSource) || !fs.statSync(iosSource).isDirectory() ||
        !fs.existsSync(androidSource) || !fs.statSync(androidSource).isDirectory()) {
        throw new Error("--ios-source and --android-source must point to existing source directories");
    }

    const nativeShared = path.resolve(argv.nativeSharedSource);
    const limiterHeader = path.join(nativeShared, 'native', 'tlc_peak_limiter.h');
    if (!fs.existsSync(limiterHeader) || !fs.statSync(limiterHeader).isFile()) {
        throw new Error("Shared native limiter source is required for both mobile source packages");
    }

    await createZip(iosSourceZip, async (archive) => {
        addTree(archive, iosSource, 'TikTokLiveCompanion-iOS');
        addTree(archive, nativeShared, 'shared');
    });

    await createZip(androidSourceZip, async (archive) => {
        addTree(archive, androidSource, 'TikTokLiveCompanion-Android');
        addTree(archive, nativeShared, 'shared');
    });

    if (argv.androidApk) {
        const sourceApk = path.resolve(argv.androidApk);
        if (!fs.existsSync(sourceApk) || path.extname(sourceApk).toLowerCase() !== '.apk') {
            throw new Error("--android-apk must point to an existing APK");
        }
        if (path.resolve(sourceApk) !== path.resolve(androidApk)) {
            fs.copyFileSync(sourceApk, androidApk);
        }
    }

    const artifacts = [extensionZip, pluginZip, serviceZip, iosSourceZip, androidSourceZip];
    if (fs.existsSync(androidApk)) {
        artifacts.push(androidApk);
    }

    const checksums = [];
    for (const artifact of artifacts) {
        const data = fs.readFileSync(artifact);
        const hash = crypto.createHash('sha256').update(data).digest('hex');
        checksums.push(`${hash}  ${path.basename(artifact)}`);
    }
    fs.writeFileSync(checksumFile, checksums.join('\n') + '\n');

    const result = {
        extension_dir: resolvedExtensionDir,
        extension_zip: path.resolve(extensionZip),
        plugin_zip: path.resolve(pluginZip),
        service_zip: path.resolve(serviceZip),
        ios_source_zip: path.resolve(iosSourceZip),
        android_source_zip: path.resolve(androidSourceZip),
        android_apk: fs.existsSync(androidApk) ? path.resolve(androidApk) : null,
        checksum_file: path.resolve(checksumFile),
        version: version
    };

    console.log(JSON.stringify(result, null, null));
}

main().catch(err => {
    console.error(err);
    process.exit(1);
});
