// abstraction-provenance: {"artifact_sha256": "f987ab8ebcd74fa0df0544e2bad81e34a97ae4bd5f2858e616366036e53f8d01", "source_sha256": "c372bc97113533b0ca2400d318d3cd0e8cd55cea37f0cc563ab714990cc9efb6", "target_language": "java"}
// run_sync_agent.py — portiert nach java
// Quelle: python, OpenClaw@gateway2:scripts/run_sync_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import java.nio.file.Path;
import java.nio.file.Paths;
import java.lang.reflect.Field;

public class RunSyncAgent {
    /** Sandbox-Wrapper für sync_agent.py: mappt hartcodierte Host-Pfade auf /workspace. */
    
    public static void main(String[] args) {
        try {
            // In Java können wir nicht direkt sys.path manipulieren wie in Python.
            // Stattdessen würden wir normalerweise den Classpath bei der Ausführung setzen.
            // Für diese Übersetzung konzentrieren wir uns auf die Pfadmanipulation.
            
            Path workspace = Paths.get("/workspace");
            
            // Wir versuchen auf die Felder der sync_agent Klasse zuzugreifen
            // Dies setzt voraus, dass sync_agent als Java-Klasse vorliegt
            Class<?> syncAgentClass = Class.forName("SyncAgent");
            
            Field clawhubDirField = syncAgentClass.getField("CLAWHUB_DIR");
            clawhubDirField.set(null, workspace.resolve("skills"));
            
            Field gitDirField = syncAgentClass.getField("GIT_DIR");
            gitDirField.set(null, workspace.resolve("git").resolve("skills"));
            
            Field stateFileField = syncAgentClass.getField("STATE_FILE");
            stateFileField.set(null, workspace.resolve("db").resolve("sync_state.json"));
            
            // Aufruf der main Methode
            syncAgentClass.getMethod("main", String[].class).invoke(null, (Object) args);
            
        } catch (Exception e) {
            e.printStackTrace();
        }
    }
}
