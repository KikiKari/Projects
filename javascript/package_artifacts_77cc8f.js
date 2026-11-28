#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "427c0b255c8b2712aa89d643cbb33fb5dc284804e657bf07e258f10cbe837e0a", "source_sha256": "77cc8fde29a4ad93f3c7c8d4466355db433ebed63eb31238663e5f9318d6debd", "target_language": "javascript"}
// package_artifacts.py — portiert nach javascript
// Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/package_artifacts.py
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/package_artifacts.py
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/package_artifacts.py
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/package_artifacts.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import { createHash } from 'crypto';
import { readFileSync, writeFileSync, mkdirSync, copyFileSync, rmSync, existsSync } from 'fs';
import { createWriteStream, readdirSync, statSync } from 'fs';
import { join, resolve, dirname, basename, relative, posix } from 'path';
import { fileURLToPath } from 'url';
import yargs from 'yargs';
import { hideBin } from 'yargs/helpers';
import archiver from 'archiver';

const __filename = fileURLToPath(import.meta.url);
const __dirname = dirname(__filename);

const ROOT = resolve(__dirname, '..', '..');
const PROJECT_ROOT = resolve(ROOT, '..');
const EXCLUDED_PARTS = new Set(["__pycache__", ".gradle", ".kotlin", ".cxx", "build", "DerivedData", "xcuserdata", "Pods"]);

function isExcluded(pathParts) {
    return EXCLUDED_PARTS.has(basename(pathParts[0])) || 
           pathParts.some(part => EXCLUDED_PARTS.has(part));
}

function addTree(archive, source, prefix = "") {
    const walkDir = (dir, basePath = "") => {
        const items = readdirSync(dir);
        for (const item of items) {
            const fullPath = join(dir, item);
            const stats = statSync(fullPath);
            const relativePath = join(basePath, item);
            const pathParts = relativePath.split('/');

            if (stats.isDirectory()) {
                if (!isExcluded([item, ...pathParts])) {
                    walkDir(fullPath, relativePath);
                }
            } else {
                const ext = fullPath.substring(fullPath.lastIndexOf('.'));
                if (ext === '.pyc' || ext === '.aar') continue;
                if (isExcluded(pathParts)) continue;

                const archivePath = posix.join(prefix, relativePath);
                const fileData = readFileSync(fullPath);
                
                const entry = {
                    name: archivePath,
                    date: new Date(1980, 0, 1),
                    mode: item === 'gradlew' ? 0o100755 : 0o100644
                };
                
                archive.append(fileData, entry);
            }
        }
    };

    walkDir(source);
}

async function main() {
    const argv = yargs(hideBin(process.argv))
        .usage('Usage: $0 [options]')
        .describe('output-dir', 'Output directory')
        .demandOption('output-dir')
        .string('output-dir')
        .describe('android-apk', 'Optional verified mockDebug or shazamDebug APK')
        .string('android-apk')
        .describe('android-source', 'Verified Android source root')
        .default('android-source', join(PROJECT_ROOT, 'mobile', 'android'))
        .string('android-source')
        .describe('ios-source', 'Verified iOS source root')
        .default('ios-source', join(PROJECT_ROOT, 'mobile', 'ios'))
        .string('ios-source')
        .describe('native-shared-source', 'Shared native audio source root')
        .default('native-shared-source', join(PROJECT_ROOT, 'mobile', 'shared'))
        .string('native-shared-source')
        .help()
        .argv;

    const outputDir = resolve(argv.outputDir);
    mkdirSync(outputDir, { recursive: true });

    const manifest = JSON.parse(readFileSync(join(ROOT, 'browser-extension', 'manifest.json'), 'utf8'));
    const version = manifest.version;
    const extensionZip = join(outputDir, `tiktok-live-companion-extension-${version}.zip`);
    const pluginZip = join(outputDir, `tiktok-live-companion-plugin-${version}.zip`);
    const serviceZip = join(outputDir, `tiktok-live-companion-service-${version}.zip`);
    const iosSourceZip = join(outputDir, `tiktok-live-companion-ios-${version}-source.zip`);
    const androidSourceZip = join(outputDir, `tiktok-live-companion-android-${version}-source.zip`);
    const androidApk = join(outputDir, `tiktok-live-companion-android-${version}.apk`);
    const extensionDir = join(outputDir, `tiktok-live-companion-extension-${version}`);
    const checksumFile = join(outputDir, `tiktok-live-companion-${version}-SHA256.txt`);

    const resolvedExtensionDir = resolve(extensionDir);
    if (dirname(resolvedExtensionDir) !== outputDir) {
        throw new Error("Refusing to package outside the requested output directory");
    }
    
    if (existsSync(extensionDir)) {
        rmSync(extensionDir, { recursive: true });
    }

    // Copy browser-extension
    const copyDir = (src, dest) => {
        mkdirSync(dest, { recursive: true });
        const items = readdirSync(src);
        for (const item of items) {
            const srcPath = join(src, item);
            const destPath = join(dest, item);
            const stats = statSync(srcPath);
            if (stats.isDirectory()) {
                if (!EXCLUDED_PARTS.has(item)) {
                    copyDir(srcPath, destPath);
                }
            } else {
                copyFileSync(srcPath, destPath);
            }
        }
    };

    copyDir(join(ROOT, 'browser-extension'), extensionDir);
    copyDir(join(ROOT, 'companion-service'), join(extensionDir, 'companion-service'));

    writeFileSync(
        join(extensionDir, 'Sprachdienst-reparieren.cmd'),
        '@echo off\r\ncall "%~dp0companion-service\\Sprachdienst-reparieren.cmd"\r\n',
        'utf-8'
    );

    writeFileSync(
        join(extensionDir, 'package.json'),
        JSON.stringify({
            name: 'tiktok-live-companion-extension-package',
            private: true,
            version: version,
            scripts: {
                setup: 'npm --prefix companion-service run setup --',
                start: 'npm --prefix companion-service start',
                test: 'npm --prefix companion-service test'
            }
        }, null, 2) + '\n',
        'utf-8'
    );

    // Create extension zip
    await new Promise((resolve, reject) => {
        const output = createWriteStream(extensionZip);
        const archive = archiver('zip', { zlib: { level: 9 } });
        
        output.on('close', resolve);
        archive.on('error', reject);
        
        archive.pipe(output);
        addTree(archive, extensionDir);
        archive.finalize();
    });

    // Create plugin zip
    await new Promise((resolve, reject) => {
        const output = createWriteStream(pluginZip);
        const archive = archiver('zip', { zlib: { level: 9 } });
        
        output.on('close', resolve);
        archive.on('error', reject);
        
        archive.pipe(output);
        addTree(archive, ROOT, 'tiktok-live-companion');
        archive.finalize();
    });

    // Create service zip
    await new Promise((resolve, reject) => {
        const output = createWriteStream(serviceZip);
        const archive = archiver('zip', { zlib: { level: 9 } });
        
        output.on('close', resolve);
        archive.on('error', reject);
        
        archive.pipe(output);
        addTree(archive, join(ROOT, 'companion-service'));
        archive.finalize();
    });

    const iosSource = resolve(argv.iosSource);
    const androidSource = resolve(argv.androidSource);
    
    if (!statSync(iosSource)?.isDirectory() || !statSync(androidSource)?.isDirectory()) {
        throw new Error("--ios-source and --android-source must point to existing source directories");
    }
    
    const nativeShared = resolve(argv.nativeSharedSource);
    if (!statSync(join(nativeShared, 'native', 'tlc_peak_limiter.h'))?.isFile()) {
        throw new Error("Shared native limiter source is required for both mobile source packages");
    }

    // Create iOS source zip
    await new Promise((resolve, reject) => {
        const output = createWriteStream(iosSourceZip);
        const archive = archiver('zip', { zlib: { level: 9 } });
        
        output.on('close', resolve);
        archive.on('error', reject);
        
        archive.pipe(output);
        addTree(archive, iosSource, 'TikTokLiveCompanion-iOS');
        addTree(archive, nativeShared, 'shared');
        archive.finalize();
    });

    // Create Android source zip
    await new Promise((resolve, reject) => {
        const output = createWriteStream(androidSourceZip);
        const archive = archiver('zip', { zlib: { level: 9 } });
        
        output.on('close', resolve);
        archive.on('error', reject);
        
        archive.pipe(output);
        addTree(archive, androidSource, 'TikTokLiveCompanion-Android');
        addTree(archive, nativeShared, 'shared');
        archive.finalize();
    });

    if (argv.androidApk) {
        const sourceApk = resolve(argv.androidApk);
        if (!statSync(sourceApk)?.isFile() || !sourceApk.toLowerCase().endsWith('.apk')) {
            throw new Error("--android-apk must point to an existing APK");
        }
        if (resolve(sourceApk) !== resolve(androidApk)) {
            copyFileSync(sourceApk, androidApk);
        }
    }

    const artifacts = [extensionZip, pluginZip, serviceZip, iosSourceZip, androidSourceZip];
    if (existsSync(androidApk)) {
        artifacts.push(androidApk);
    }

    const checksums = [];
    for (const artifact of artifacts) {
        const data = readFileSync(artifact);
        const digest = createHash('sha256').update(data).digest('hex');
        checksums.push(`${digest}  ${basename(artifact)}`);
    }
    writeFileSync(checksumFile, checksums.join('\n') + '\n', 'utf-8');

    console.log(JSON.stringify({
        extension_dir: resolvedExtensionDir,
        extension_zip: resolve(extensionZip),
        plugin_zip: resolve(pluginZip),
        service_zip: resolve(serviceZip),
        ios_source_zip: resolve(iosSourceZip),
        android_source_zip: resolve(androidSourceZip),
        android_apk: existsSync(androidApk) ? resolve(androidApk) : null,
        checksum_file: resolve(checksumFile),
        version: version
    }, null, 2));
}

main().catch(err => {
    console.error(err);
    process.exit(1);
});
