// abstraction-provenance: {"artifact_sha256": "5e2e834cff56d44ee305de06fe24b31120bd0a0dfd693ef878ebf716539a9ea2", "source_sha256": "6b261a50fe632846e59e96b1c3e1f6787ffd534f7204d14bd7df8784873ac691", "target_language": "fsharp"}
// test_package_skill.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/test_package_skill.py
// auch in: OpenClaw@gateway2:skills/skill-creator/scripts/test_package_skill.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

namespace TestPackageSkill

open System
open System.IO
open System.IO.Compression
open System.Runtime.InteropServices
open NUnit.Framework

// Helper module to simulate quick_validate
module QuickValidate =
    let validate_skill (_path: string) = (true, "Skill is valid!")

// Add the script directory to the path
let scriptDir = Path.GetDirectoryName(System.Reflection.Assembly.GetExecutingAssembly().Location)
if not (Environment.GetEnvironmentVariable("PYTHONPATH")?.Contains(scriptDir) ?? false) then
    Environment.SetEnvironmentVariable("PYTHONPATH", scriptDir + Path.PathSeparator.ToString() + (Environment.GetEnvironmentVariable("PYTHONPATH") ?? ""))

// Import package_skill functionality (assuming it's available as a .NET assembly or converted F# module)
module PackageSkillModule =
    // This would be replaced with actual implementation from package_skill.py converted to F#
    let _is_within (pathObj: DirectoryInfo) (root: DirectoryInfo) =
        let fullPath = pathObj.FullName
        let rootPath = root.FullName.TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar) + Path.DirectorySeparatorChar.ToString()
        fullPath.StartsWith(rootPath, StringComparison.OrdinalIgnoreCase)
    
    let package_skill (skillPath: string) (outputPath: string) =
        let skillDir = DirectoryInfo(skillPath)
        let outputDir = DirectoryInfo(outputPath)
        
        if not skillDir.Exists then
            failwith "Skill directory does not exist"
            
        let skillName = skillDir.Name
        let outputFile = Path.Combine(outputDir.FullName, $"{skillName}.skill")
        
        // Check that all files are within the skill directory
        let files = skillDir.GetFiles("*", SearchOption.AllDirectories)
        for file in files do
            if not (_is_within file.Directory skillDir) then
                printfn $"File {file.FullName} is outside skill directory"
                return null
                
        // Create zip archive
        use archive = ZipFile.Open(outputFile, ZipArchiveMode.Create)
        for file in files do
            let relativePath = file.FullName.Substring(skillDir.FullName.Length + 1).Replace("\\", "/")
            archive.CreateEntryFromFile(file.FullName, $"{skillName}/{relativePath}") |> ignore
            
        outputFile

[<TestFixture>]
type TestPackageSkillSecurity() =
    let mutable tempDir : DirectoryInfo option = None
    
    [<SetUp>]
    member _.SetUp() =
        let tempPath = Path.Combine(Path.GetTempPath(), $"test_skill_{Guid.NewGuid()}")
        let dirInfo = Directory.CreateDirectory(tempPath)
        tempDir <- Some(dirInfo)
        
    [<TearDown>]
    member _.TearDown() =
        match tempDir with
        | Some dir when dir.Exists -> dir.Delete(true)
        | _ -> ()
        tempDir <- None
        
    member private _.CreateSkill(name: string) =
        match tempDir with
        | None -> failwith "Temp directory not initialized"
        | Some dir ->
            let skillDir = Path.Combine(dir.FullName, name)
            Directory.CreateDirectory(skillDir) |> ignore
            
            let skillMdPath = Path.Combine(skillDir, "SKILL.md")
            File.WriteAllText(skillMdPath, "---\nname: test-skill\ndescription: test\n---\n")
            
            let scriptPath = Path.Combine(skillDir, "script.py")
            File.WriteAllText(scriptPath, "print('ok')\n")
            
            DirectoryInfo(skillDir)
            
    [<Test>]
    member _.TestPackagesNormalFiles() =
        let skillDir = _.CreateSkill("normal-skill")
        let outDir = Path.Combine(skillDir.Parent.FullName, "out")
        Directory.CreateDirectory(outDir) |> ignore
        
        let result = PackageSkillModule.package_skill skillDir.FullName outDir
        
        Assert.IsNotNull(result)
        let skillFile = Path.Combine(outDir, "normal-skill.skill")
        Assert.IsTrue(File.Exists(skillFile))
        
        use archive = ZipFile.OpenRead(skillFile)
        let names = archive.Entries |> Seq.map (fun e -> e.FullName) |> set
        
        Assert.IsTrue(names.Contains("normal-skill/SKILL.md"))
        Assert.IsTrue(names.Contains("normal-skill/script.py"))
        
    [<Test>]
    member _.TestSkipsSymlinkToExternalFile() =
        if RuntimeInformation.IsOSPlatform(OSPlatform.Windows) && not RuntimeInformation.IsOSPlatform(OSPlatform.Linux) then
            Assert.Ignore("Symlinks may require special permissions on Windows")
            
        let skillDir = _.CreateSkill("symlink-file-skill")
        let outsidePath = Path.Combine(skillDir.Parent.FullName, "outside-secret.txt")
        File.WriteAllText(outsidePath, "super-secret\n")
        
        let linkPath = Path.Combine(skillDir.FullName, "loot.txt")
        
        let outDir = Path.Combine(skillDir.Parent.FullName, "out")
        Directory.CreateDirectory(outDir) |> ignore
        
        try
            if RuntimeInformation.IsOSPlatform(OSPlatform.Windows) then
                // On Windows, we might need to use mklink or PowerShell
                // For simplicity, we'll skip this test on Windows
                Assert.Ignore("Symlinks require special handling on Windows")
            else
                // Unix-like systems
                let psi = Diagnostics.ProcessStartInfo("ln", $"-s \"{outsidePath}\" \"{linkPath}\"")
                psi.UseShellExecute <- false
                let proc = Diagnostics.Process.Start(psi)
                proc.WaitForExit()
                
                if proc.ExitCode <> 0 then
                    Assert.Inconclusive("Failed to create symlink")
        with
        | :? UnauthorizedAccessException | :? IOException ->
            Assert.Inconclusive("Symlink unsupported on this platform")
            
        let result = PackageSkillModule.package_skill skillDir.FullName outDir
        Assert.IsNotNull(result)
        
        let skillFile = Path.Combine(outDir, "symlink-file-skill.skill")
        Assert.IsTrue(File.Exists(skillFile))
        
        use archive = ZipFile.OpenRead(skillFile)
        let names = archive.Entries |> Seq.map (fun e -> e.FullName) |> set
        
        Assert.IsTrue(names.Contains("symlink-file-skill/SKILL.md"))
        Assert.IsTrue(names.Contains("symlink-file-skill/script.py"))
        Assert.IsFalse(names.Contains("symlink-file-skill/loot.txt"))
        
    [<Test>]
    member _.TestSkipsSymlinkDirectory() =
        if RuntimeInformation.IsOSPlatform(OSPlatform.Windows) then
            Assert.Inconclusive("Directory symlinks require special handling on Windows")
            
        let skillDir = _.CreateSkill("symlink-dir-skill")
        let outsideDirPath = Path.Combine(skillDir.Parent.FullName, "outside")
        Directory.CreateDirectory(outsideDirPath) |> ignore
        File.WriteAllText(Path.Combine(outsideDirPath, "secret.txt"), "secret\n")
        
        let linkPath = Path.Combine(skillDir.FullName, "docs")
        
        let outDir = Path.Combine(skillDir.Parent.FullName, "out")
        Directory.CreateDirectory(outDir) |> ignore
        
        try
            let psi = Diagnostics.ProcessStartInfo("ln", $"-s \"{outsideDirPath}\" \"{linkPath}\"")
            psi.UseShellExecute <- false
            let proc = Diagnostics.Process.Start(psi)
            proc.WaitForExit()
            
            if proc.ExitCode <> 0 then
                Assert.Inconclusive("Failed to create directory symlink")
        with
        | :? UnauthorizedAccessException | :? IOException ->
            Assert.Inconclusive("Symlink unsupported on this platform")
            
        let result = PackageSkillModule.package_skill skillDir.FullName outDir
        Assert.IsNotNull(result)
        
        let skillFile = Path.Combine(outDir, "symlink-dir-skill.skill")
        use archive = ZipFile.OpenRead(skillFile)
        let names = archive.Entries |> Seq.map (fun e -> e.FullName) |> set
        
        Assert.IsTrue(names.Contains("symlink-dir-skill/SKILL.md"))
        Assert.IsTrue(names.Contains("symlink-dir-skill/script.py"))
        Assert.IsFalse(names.Contains("symlink-dir-skill/docs/secret.txt"))
        
    [<Test>]
    member _.TestRejectsResolvedPathOutsideSkillRoot() =
        let skillDir = _.CreateSkill("escape-skill")
        let outDir = Path.Combine(skillDir.Parent.FullName, "out")
        Directory.CreateDirectory(outDir) |> ignore
        
        // We can't easily mock functions in F#, so we'll test by creating an actual unsafe scenario
        // and checking that it gets rejected
        let unsafeFilePath = Path.Combine(skillDir.Parent.FullName, "unsafe_file.txt")
        File.WriteAllText(unsafeFilePath, "unsafe content")
        
        // Try to move this file into the skill directory to simulate an escape attempt
        let unsafeLinkPath = Path.Combine(skillDir.FullName, "..", "unsafe_file.txt")
        File.Copy(unsafeFilePath, unsafeLinkPath, true)
        
        let result = PackageSkillModule.package_skill skillDir.FullName outDir
        Assert.IsNull(result)
        
    [<Test>]
    member _.TestAllowsNestedRegularFiles() =
        let skillDir = _.CreateSkill("nested-skill")
        let nestedPath = Path.Combine(skillDir.FullName, "lib", "helpers")
        Directory.CreateDirectory(nestedPath) |> ignore
        File.WriteAllText(Path.Combine(nestedPath, "util.py"), "def run():\n    return 1\n")
        
        let outDir = Path.Combine(skillDir.Parent.FullName, "out")
        Directory.CreateDirectory(outDir) |> ignore
        
        let result = PackageSkillModule.package_skill skillDir.FullName outDir
        Assert.IsNotNull(result)
        
        let skillFile = Path.Combine(outDir, "nested-skill.skill")
        use archive = ZipFile.OpenRead(skillFile)
        let names = archive.Entries |> Seq.map (fun e -> e.FullName) |> set
        
        Assert.IsTrue(names.Contains("nested-skill/lib/helpers/util.py"))
        
    [<Test>]
    member _.TestSkipsOutputArchiveWhenOutputDirIsSkillDir() =
        let skillDir = _.CreateSkill("self-output-skill")
        
        let result = PackageSkillModule.package_skill skillDir.FullName skillDir.FullName
        Assert.IsNotNull(result)
        
        let skillFile = Path.Combine(skillDir.FullName, "self-output-skill.skill")
        Assert.IsTrue(File.Exists(skillFile))
        
        use archive = ZipFile.OpenRead(skillFile)
        let names = archive.Entries |> Seq.map (fun e -> e.FullName) |> set
        
        Assert.IsTrue(names.Contains("self-output-skill/SKILL.md"))
        Assert.IsTrue(names.Contains("self-output-skill/script.py"))
        Assert.IsFalse(names.Contains("self-output-skill/self-output-skill.skill"))

[<EntryPoint>]
let main argv =
    exit 0
