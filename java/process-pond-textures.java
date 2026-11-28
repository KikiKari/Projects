// abstraction-provenance: {"artifact_sha256": "d3dfd7c88c4939e8f215ffe2e5ef5feb4c894d0a4678f153d8a59294609c490a", "source_sha256": "d3cdbbce0dcdb8c5bd1eb13286a0297d8783368acbf6061af1fcdc3f65ae4cf6", "target_language": "java"}
// process-pond-textures.py — portiert nach java
// Quelle: python, Onboarding@main:scripts/process-pond-textures.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import java.awt.*;
import java.awt.image.*;
import java.io.*;
import java.nio.file.*;
import javax.imageio.*;
import java.util.Arrays;

/**
 * Chroma-key pond textures to add a clean alpha channel.
 *
 * The leaf/blossom source webps ship on solid backgrounds (dark green or white)
 * rather than transparency, so `alphaTest` clipping in three.js has nothing to
 * key on. This produces RGBA PNGs with a soft alpha mask so the R3F planes clip
 * to the real silhouette.
 */
public class ProcessPondTextures {
    private static final String BASE = "public/media/pond";
    private static final String OUT = "public/media/pond/processed";

    public static void main(String[] args) throws IOException {
        Files.createDirectories(Paths.get(OUT));

        // Lily pads
        keyOut(BASE + "/blaetter/12130585.webp", OUT + "/leaf-a.png", "green", 2.0f);
        keyOut(BASE + "/blaetter/48178242.webp", OUT + "/leaf-b.png", "white", 2.0f);

        // Blossoms with white backgrounds -> clean cutouts (only these two key cleanly)
        keyOut(BASE + "/blueten/78370994.webp", OUT + "/blossom-a.png", "white", 3.0f);
        keyOut(BASE + "/blueten/70017289.webp", OUT + "/blossom-b.png", "white", 3.0f);

        System.out.println("done");
    }

    private static void keyOut(String path, String out, String mode, float feather) throws IOException {
        BufferedImage im = ImageIO.read(new File(path));
        // Convert to RGB if necessary
        if (im.getType() != BufferedImage.TYPE_INT_RGB) {
            BufferedImage rgbImage = new BufferedImage(im.getWidth(), im.getHeight(), BufferedImage.TYPE_INT_RGB);
            Graphics2D g = rgbImage.createGraphics();
            g.drawImage(im, 0, 0, null);
            g.dispose();
            im = rgbImage;
        }

        int width = im.getWidth();
        int height = im.getHeight();
        int[] pixels = new int[width * height];
        im.getRGB(0, 0, width, height, pixels, 0, width);

        byte[] alpha = new byte[width * height];

        if (mode.equals("green")) {
            // Dark-green background: low overall brightness AND green-dominant-but-dark.
            // Foreground leaf is much brighter / lighter green.
            for (int i = 0; i < pixels.length; i++) {
                int pixel = pixels[i];
                int r = (pixel >> 16) & 0xFF;
                int g = (pixel >> 8) & 0xFF;
                int b = pixel & 0xFF;
                float lum = (r + g + b) / 3.0f;
                // background pixels: very dark (lum < ~35) — the bg is ~(3,50,0)=17
                boolean bg = lum < 40.0f;
                alpha[i] = (byte)(bg ? 0 : 255);
            }
        } else if (mode.equals("white")) {
            // White background: near-white, low saturation.
            for (int i = 0; i < pixels.length; i++) {
                int pixel = pixels[i];
                int r = (pixel >> 16) & 0xFF;
                int g = (pixel >> 8) & 0xFF;
                int b = pixel & 0xFF;
                int mn = Math.min(Math.min(r, g), b);
                int mx = Math.max(Math.max(r, g), b);
                // background: bright and low chroma
                boolean white = (mn > 218) && ((mx - mn) < 28);
                alpha[i] = (byte)(white ? 0 : 255);
            }
        } else {
            throw new IllegalArgumentException(mode);
        }

        // Create alpha image and apply Gaussian blur
        BufferedImage alphaImg = new BufferedImage(width, height, BufferedImage.TYPE_BYTE_GRAY);
        WritableRaster alphaRaster = alphaImg.getRaster();
        
        // Set alpha values to raster
        for (int y = 0; y < height; y++) {
            for (int x = 0; x < width; x++) {
                alphaRaster.setSample(x, y, 0, alpha[y * width + x] & 0xFF);
            }
        }

        // Apply Gaussian blur for feathering
        if (feather > 0) {
            alphaImg = gaussianBlur(alphaImg, feather);
        }

        // Create RGBA image
        BufferedImage rgba = new BufferedImage(width, height, BufferedImage.TYPE_INT_ARGB);
        WritableRaster rgbaRaster = rgba.getRaster();
        
        // Copy RGB from original image and add alpha channel
        for (int y = 0; y < height; y++) {
            for (int x = 0; x < width; x++) {
                int pixel = im.getRGB(x, y);
                int alphaValue = alphaImg.getRaster().getSample(x, y, 0);
                rgbaRaster.setPixel(x, y, new int[]{
                    (pixel >> 16) & 0xFF,  // Red
                    (pixel >> 8) & 0xFF,   // Green
                    pixel & 0xFF,          // Blue
                    alphaValue             // Alpha
                });
            }
        }

        // Find bounding box and crop
        Rectangle bbox = findBoundingBox(alphaImg);
        if (bbox != null) {
            rgba = rgba.getSubimage(bbox.x, bbox.y, bbox.width, bbox.height);
        }

        // Save result
        ImageIO.write(rgba, "PNG", new File(out));
        System.out.printf("%s -> %s %dx%d (%s)%n", 
            new File(path).getName(), 
            new File(out).getName(), 
            rgba.getWidth(), 
            rgba.getHeight(), 
            mode);
    }

    private static Rectangle findBoundingBox(BufferedImage alphaImg) {
        int minX = Integer.MAX_VALUE;
        int minY = Integer.MAX_VALUE;
        int maxX = Integer.MIN_VALUE;
        int maxY = Integer.MIN_VALUE;
        
        int width = alphaImg.getWidth();
        int height = alphaImg.getHeight();
        
        for (int y = 0; y < height; y++) {
            for (int x = 0; x < width; x++) {
                int alpha = alphaImg.getRaster().getSample(x, y, 0);
                if (alpha > 0) {
                    minX = Math.min(minX, x);
                    minY = Math.min(minY, y);
                    maxX = Math.max(maxX, x);
                    maxY = Math.max(maxY, y);
                }
            }
        }
        
        if (minX == Integer.MAX_VALUE) {
            return null; // No non-transparent pixels found
        }
        
        return new Rectangle(minX, minY, maxX - minX + 1, maxY - minY + 1);
    }

    private static BufferedImage gaussianBlur(BufferedImage img, float radius) {
        // Simple box blur approximation - for more accurate Gaussian blur,
        // you would typically use a proper convolution kernel
        int size = (int)(radius * 2 + 1);
        if (size % 2 == 0) size++;
        
        BufferedImage result = new BufferedImage(img.getWidth(), img.getHeight(), img.getType());
        Kernel kernel = createGaussianKernel(size, radius);
        ConvolveOp op = new ConvolveOp(kernel, ConvolveOp.EDGE_NO_OP, null);
        op.filter(img, result);
        return result;
    }

    private static Kernel createGaussianKernel(int size, float sigma) {
        int center = size / 2;
        float[] matrix = new float[size * size];
        float sigmaSquared2 = 2 * sigma * sigma;
        float sigmaPi2 = (float)(sigmaSquared2 * Math.PI);
        float sqrtSigmaPi2 = (float)Math.sqrt(sigmaPi2);
        float total = 0;

        for (int i = 0; i < size; i++) {
            for (int j = 0; j < size; j++) {
                int x = i - center;
                int y = j - center;
                float value = (float)(Math.exp(-(x*x + y*y) / sigmaSquared2) / sqrtSigmaPi2);
                matrix[j * size + i] = value;
                total += value;
            }
        }

        // Normalize
        for (int i = 0; i < matrix.length; i++) {
            matrix[i] /= total;
        }

        return new Kernel(size, size, matrix);
    }
}
