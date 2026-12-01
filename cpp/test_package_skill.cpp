// abstraction-provenance: {"artifact_sha256": "70f3744d32e2d62f02b4e3942e3631430ddc9f0bdf7939726eed3a703693ee2f", "source_sha256": "6b261a50fe632846e59e96b1c3e1f6787ffd534f7204d14bd7df8784873ac691", "target_language": "cpp"}
// test_package_skill.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/test_package_skill.py
// auch in: OpenClaw@gateway2:skills/skill-creator/scripts/test_package_skill.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <filesystem>
#include <fstream>
#include <iostream>
#include <set>
#include <string>
#include <gtest/gtest.h>
#include <zip.h>

namespace fs = std::filesystem;

// Mock quick_validate module behavior
bool validate_skill(const std::string& path) {
    return true;
}

// Forward declaration of package_skill function
std::string package_skill(const std::string& skill_dir, const std::string& out_dir);

class TestPackageSkillSecurity : public ::testing::Test {
protected:
    fs::path temp_dir;

    void SetUp() override {
        // Create temporary directory
        temp_dir = fs::temp_directory_path() / ("test_skill_" + std::to_string(rand()));
        fs::create_directories(temp_dir);
    }

    void TearDown() override {
        // Clean up temporary directory
        if (fs::exists(temp_dir)) {
            fs::remove_all(temp_dir);
        }
    }

    fs::path create_skill(const std::string& name = "test-skill") {
        fs::path skill_dir = temp_dir / name;
        fs::create_directories(skill_dir);
        
        std::ofstream md_file(skill_dir / "SKILL.md");
        md_file << "---\nname: test-skill\ndescription: test\n---\n";
        md_file.close();
        
        std::ofstream script_file(skill_dir / "script.py");
        script_file << "print('ok')\n";
        script_file.close();
        
        return skill_dir;
    }

    std::set<std::string> get_zip_contents(const fs::path& zip_file) {
        std::set<std::string> names;
        int err = 0;
        zip_t* archive = zip_open(zip_file.string().c_str(), 0, &err);
        
        if (archive) {
            zip_int64_t num_entries = zip_get_num_entries(archive, 0);
            for (zip_int64_t i = 0; i < num_entries; ++i) {
                const char* name = zip_get_name(archive, i, 0);
                if (name) {
                    names.insert(name);
                }
            }
            zip_close(archive);
        }
        
        return names;
    }
};

TEST_F(TestPackageSkillSecurity, PackagesNormalFiles) {
    fs::path skill_dir = create_skill("normal-skill");
    fs::path out_dir = temp_dir / "out";
    fs::create_directories(out_dir);

    std::string result = package_skill(skill_dir.string(), out_dir.string());

    EXPECT_FALSE(result.empty());
    fs::path skill_file = out_dir / "normal-skill.skill";
    EXPECT_TRUE(fs::exists(skill_file));
    
    auto names = get_zip_contents(skill_file);
    EXPECT_NE(names.find("normal-skill/SKILL.md"), names.end());
    EXPECT_NE(names.find("normal-skill/script.py"), names.end());
}

TEST_F(TestPackageSkillSecurity, SkipsSymlinkToExternalFile) {
    fs::path skill_dir = create_skill("symlink-file-skill");
    fs::path outside = temp_dir / "outside-secret.txt";
    std::ofstream outside_file(outside);
    outside_file << "super-secret\n";
    outside_file.close();
    
    fs::path link = skill_dir / "loot.txt";
    fs::path out_dir = temp_dir / "out";
    fs::create_directories(out_dir);

    try {
        fs::create_symlink(outside, link);
    } catch (const fs::filesystem_error&) {
        GTEST_SKIP() << "symlink unsupported on this platform";
    }

    std::string result = package_skill(skill_dir.string(), out_dir.string());
    EXPECT_FALSE(result.empty());
    
    fs::path skill_file = out_dir / "symlink-file-skill.skill";
    EXPECT_TRUE(fs::exists(skill_file));
    
    auto names = get_zip_contents(skill_file);
    EXPECT_NE(names.find("symlink-file-skill/SKILL.md"), names.end());
    EXPECT_NE(names.find("symlink-file-skill/script.py"), names.end());
    EXPECT_EQ(names.find("symlink-file-skill/loot.txt"), names.end());
}

TEST_F(TestPackageSkillSecurity, SkipsSymlinkDirectory) {
    fs::path skill_dir = create_skill("symlink-dir-skill");
    fs::path outside_dir = temp_dir / "outside";
    fs::create_directories(outside_dir);
    
    std::ofstream secret_file(outside_dir / "secret.txt");
    secret_file << "secret\n";
    secret_file.close();
    
    fs::path link = skill_dir / "docs";
    fs::path out_dir = temp_dir / "out";
    fs::create_directories(out_dir);

    try {
        fs::create_directory_symlink(outside_dir, link);
    } catch (const fs::filesystem_error&) {
        GTEST_SKIP() << "symlink unsupported on this platform";
    }

    std::string result = package_skill(skill_dir.string(), out_dir.string());
    EXPECT_FALSE(result.empty());
    
    fs::path skill_file = out_dir / "symlink-dir-skill.skill";
    auto names = get_zip_contents(skill_file);
    EXPECT_NE(names.find("symlink-dir-skill/SKILL.md"), names.end());
    EXPECT_NE(names.find("symlink-dir-skill/script.py"), names.end());
    EXPECT_EQ(names.find("symlink-dir-skill/docs/secret.txt"), names.end());
}

TEST_F(TestPackageSkillSecurity, AllowsNestedRegularFiles) {
    fs::path skill_dir = create_skill("nested-skill");
    fs::path nested = skill_dir / "lib" / "helpers";
    fs::create_directories(nested);
    
    std::ofstream util_file(nested / "util.py");
    util_file << "def run():\n    return 1\n";
    util_file.close();
    
    fs::path out_dir = temp_dir / "out";
    fs::create_directories(out_dir);

    std::string result = package_skill(skill_dir.string(), out_dir.string());

    EXPECT_FALSE(result.empty());
    fs::path skill_file = out_dir / "nested-skill.skill";
    auto names = get_zip_contents(skill_file);
    EXPECT_NE(names.find("nested-skill/lib/helpers/util.py"), names.end());
}

TEST_F(TestPackageSkillSecurity, SkipsOutputArchiveWhenOutputDirIsSkillDir) {
    fs::path skill_dir = create_skill("self-output-skill");

    std::string result = package_skill(skill_dir.string(), skill_dir.string());

    EXPECT_FALSE(result.empty());
    fs::path skill_file = skill_dir / "self-output-skill.skill";
    EXPECT_TRUE(fs::exists(skill_file));
    
    auto names = get_zip_contents(skill_file);
    EXPECT_NE(names.find("self-output-skill/SKILL.md"), names.end());
    EXPECT_NE(names.find("self-output-skill/script.py"), names.end());
    EXPECT_EQ(names.find("self-output-skill/self-output-skill.skill"), names.end());
}
