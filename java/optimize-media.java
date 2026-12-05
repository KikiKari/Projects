// abstraction-provenance: {"artifact_sha256": "fea0d8e433c3224092d3d6159625cb35e5cf8739b86f907f668dbbf13b800d74", "source_sha256": "01865e120d0e52b50fea21a5f976ac63af413e6829f861a5d31d7898bd4dbaf4", "target_language": "java"}
// optimize-media.mjs — portiert nach java
// Quelle: javascript, Onboarding@main:scripts/optimize-media.mjs
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

import javax.imageio.IIOImage;
import javax.imageio.ImageIO;
import javax.imageio.ImageWriteParam;
import javax.imageio.ImageWriter;
import javax.imageio.stream.ImageOutputStream;
import java.awt.image.BufferedImage;
import java.io.IOException;
import java.nio.file.DirectoryStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.Iterator;

public class OptimizeMedia {

    public static void main(String[] args) throws IOException {
        Path directory = Paths.get("public", "media");
        try (DirectoryStream<Path> stream = Files.newDirectoryStream(directory)) {
            for (Path source : stream) {
                String file = source.getFileName().toString();
                if (!file.endsWith(".png")) {
                    continue;
                }
                String stem = file.substring(0, file.length() - ".png".length());
                BufferedImage image = ImageIO.read(source.toFile());
                write(image, directory.resolve(stem + ".webp"), "webp", 0.84f);
                write(image, directory.resolve(stem + ".avif"), "avif", 0.58f);
            }
        }
        System.out.println("WebP- und AVIF-Derivate erzeugt.");
    }

    private static void write(BufferedImage image, Path target, String formatName, float quality) throws IOException {
        Iterator<ImageWriter> writers = ImageIO.getImageWritersByFormatName(formatName);
        if (!writers.hasNext()) {
            throw new IOException("Kein ImageIO-Writer für Format \"" + formatName + "\" gefunden.");
        }
        ImageWriter writer = writers.next();
        try (ImageOutputStream out = ImageIO.createImageOutputStream(target.toFile())) {
            writer.setOutput(out);
            ImageWriteParam param = writer.getDefaultWriteParam();
            if (param.canWriteCompressed()) {
                param.setCompressionMode(ImageWriteParam.MODE_EXPLICIT);
                param.setCompressionQuality(quality);
            }
            writer.write(null, new IIOImage(image, null, null), param);
        } finally {
            writer.dispose();
        }
    }
}
