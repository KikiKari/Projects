// abstraction-provenance: {"artifact_sha256": "52f1c4a5b17730ce672c436e852ad640713604afa3f561c8d964c5381a9f301c", "source_sha256": "b3927e58f98ddf4adc441f19026148878d720c096648cfaa83a51fcf8872356a", "target_language": "java"}
// tree_indexer_v2.py — portiert nach java
// Quelle: python, OpenClaw@gateway1:scripts/tree_indexer_v2.py
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.io.Writer;
import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.nio.file.FileVisitResult;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.SimpleFileVisitor;
import java.nio.file.attribute.BasicFileAttributes;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.SQLException;
