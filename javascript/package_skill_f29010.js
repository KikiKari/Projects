#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "2507f7b8ec67f739732181d1e581f9eb7045044481506d8639b6f70934c63afa", "source_sha256": "f290101073ee6a167f46edadda164d2c88affc03c554135fe101a4e422c44c22", "target_language": "javascript"}
// package_skill.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/package_skill.py
// auch in: OpenClaw@gateway2:skills/skill-creator/scripts/package_skill.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

/**
 * Skill Packager - Creates a distributable .skill file of a skill folder
 *
 * Usage:
 *     node utils/package_skill.js <path/to/skill-folder> [output-directory]
 *
 * Example:
 *     node utils/package_skill.js skills/public/my-skill
 *     node utils/package_skill.js skills/public/my-skill ./dist
 */

const fs = require('fs');
const path = require('path');
const archiver = require('archiver');

// Assuming quickValidate is a module that can be imported
// If it's not available, you'll need to implement the validation logic here
const { validateSkill } = require('./quick_validate');

function isWithin(filePath, rootPath) {
  try {
    const relative = path.relative(rootPath, filePath);
    return !relative.startsWith('..') && !path.isAbsolute(relative);
  } catch (error) {
    return false;
  }
}

function packageSkill(skillPath, outputDir = null) {
  /**
   * Package a skill folder into a .skill file.
   *
   * @param {string} skillPath - Path to the skill folder
   * @param {string|null} outputDir - Optional output directory for the .skill file (defaults to current directory)
   * @returns {string|null} Path to the created .skill file, or null if error
   */
  
  skillPath = path.resolve(skillPath);

  // Validate skill folder exists
  if (!fs.existsSync(skillPath)) {
    console.error(`[ERROR] Skill folder not found: ${skillPath}`);
    return null;
  }

  if (!fs.statSync(skillPath).isDirectory()) {
    console.error(`[ERROR] Path is not a directory: ${skillPath}`);
    return null;
  }

  // Validate SKILL.md exists
  const skillMd = path.join(skillPath, "SKILL.md");
  if (!fs.existsSync(skillMd)) {
    console.error(`[ERROR] SKILL.md not found in ${skillPath}`);
    return null;
  }

  // Run validation before packaging
  console.log("Validating skill...");
  const validationResult = validateSkill(skillPath);
  const [valid, message] = validationResult;
  
  if (!valid) {
    console.error(`[ERROR] Validation failed: ${message}`);
    console.error("   Please fix the validation errors before packaging.");
    return null;
  }
  console.log(`[OK] ${message}\n`);

  // Determine output location
  const skillName = path.basename(skillPath);
  let outputPath;
  
  if (outputDir) {
    outputPath = path.resolve(outputDir);
    fs.mkdirSync(outputPath, { recursive: true });
  } else {
    outputPath = process.cwd();
  }

  const skillFilename = path.join(outputPath, `${skillName}.skill`);

  const EXCLUDED_DIRS = new Set([".git", ".svn", ".hg", "__pycache__", "node_modules"]);

  // Create the .skill file (zip format)
  try {
    const output = fs.createWriteStream(skillFilename);
    const archive = archiver('zip', {
      zlib: { level: 9 } // Sets the compression level
    });

    // Listen for all archive data to be written
    output.on('close', function() {
      console.log(`\n[OK] Successfully packaged skill to: ${skillFilename}`);
    });

    // Catch warnings (e.g. stat failures and other non-blocking errors)
    archive.on('warning', function(err) {
      if (err.code === 'ENOENT') {
        console.warn(`[WARN] ${err}`);
      } else {
        throw err;
      }
    });

    // Catch errors
    archive.on('error', function(err) {
      throw err;
    });

    // Pipe archive data to the file
    archive.pipe(output);

    // Walk through the skill directory
    function walkDir(currentPath) {
      const files = fs.readdirSync(currentPath);
      
      for (const file of files) {
        const filePath = path.join(currentPath, file);
        const stat = fs.statSync(filePath);
        
        // Security: never follow or package symlinks.
        if (stat.isSymbolicLink()) {
          console.warn(`[WARN] Skipping symlink: ${filePath}`);
          continue;
        }

        const relParts = path.relative(skillPath, filePath).split(path.sep);
        if (relParts.some(part => EXCLUDED_DIRS.has(part))) {
          continue;
        }

        if (stat.isFile()) {
          const resolvedFile = path.resolve(filePath);
          if (!isWithin(resolvedFile, skillPath)) {
            console.error(`[ERROR] File escapes skill root: ${filePath}`);
            return null;
          }
          
          // If output lives under skillPath, avoid writing archive into itself.
          if (resolvedFile === path.resolve(skillFilename)) {
            console.warn(`[WARN] Skipping output archive: ${filePath}`);
            continue;
          }

          // Calculate the relative path within the zip.
          const arcname = path.join(skillName, path.relative(skillPath, filePath));
          archive.file(filePath, { name: arcname });
          console.log(`  Added: ${arcname}`);
        } else if (stat.isDirectory()) {
          walkDir(filePath);
        }
      }
    }

    walkDir(skillPath);
    
    // Finalize the archive (ie we are done appending files but streams have to finish yet)
    archive.finalize();
    
    return skillFilename;

  } catch (error) {
    console.error(`[ERROR] Error creating .skill file: ${error.message}`);
    return null;
  }
}

function main() {
  const args = process.argv.slice(2);
  
  if (args.length < 1) {
    console.log("Usage: node utils/package_skill.js <path/to/skill-folder> [output-directory]");
    console.log("\nExample:");
    console.log("  node utils/package_skill.js skills/public/my-skill");
    console.log("  node utils/package_skill.js skills/public/my-skill ./dist");
    process.exit(1);
  }

  const skillPath = args[0];
  const outputDir = args[1] || null;

  console.log(`Packaging skill: ${skillPath}`);
  if (outputDir) {
    console.log(`   Output directory: ${outputDir}`);
  }
  console.log();

  const result = packageSkill(skillPath, outputDir);

  if (result) {
    process.exit(0);
  } else {
    process.exit(1);
  }
}

if (require.main === module) {
  main();
}

module.exports = { packageSkill };
