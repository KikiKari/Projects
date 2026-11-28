// abstraction-provenance: {"artifact_sha256": "85404bf2d4ef7eaba1f646cb893c85604718c9c521c6433f4513361b6aaede33", "source_sha256": "d3cdbbce0dcdb8c5bd1eb13286a0297d8783368acbf6061af1fcdc3f65ae4cf6", "target_language": "c"}
// process-pond-textures.py — portiert nach c
// Quelle: python, Onboarding@main:scripts/process-pond-textures.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <sys/stat.h>

#define STB_IMAGE_IMPLEMENTATION
#include "stb_image.h"
#define STB_IMAGE_WRITE_IMPLEMENTATION
#include "stb_image_write.h"
#define STB_IMAGE_RESIZE_IMPLEMENTATION
#include "stb_image_resize.h"

const char* BASE = "public/media/pond";
const char* OUT = "public/media/pond/processed";

void make_dir(const char* path) {
    struct stat st = {0};
    if (stat(path, &st) == -1) {
        mkdir(path, 0700);
    }
}

void key_out(const char* path, const char* out, const char* mode, float feather) {
    int width, height, channels;
    unsigned char* data = stbi_load(path, &width, &height, &channels, 3);
    if (!data) {
        fprintf(stderr, "Failed to load image: %s\n", path);
        return;
    }

    // Allocate alpha channel
    unsigned char* alpha = (unsigned char*)malloc(width * height);
    if (!alpha) {
        fprintf(stderr, "Memory allocation failed for alpha channel\n");
        stbi_image_free(data);
        return;
    }

    // Process pixel data based on mode
    for (int i = 0; i < width * height; i++) {
        unsigned char r = data[i * 3];
        unsigned char g = data[i * 3 + 1];
        unsigned char b = data[i * 3 + 2];

        if (strcmp(mode, "green") == 0) {
            // Dark-green background: low overall brightness AND green-dominant-but-dark
            float lum = (r + g + b) / 3.0f;
            // background pixels: very dark (lum < ~35) — the bg is ~(3,50,0)=17
            if (lum < 40.0f) {
                alpha[i] = 0;
            } else {
                alpha[i] = 255;
            }
        } else if (strcmp(mode, "white") == 0) {
            // White background: near-white, low saturation
            unsigned char mn = (r < g) ? ((r < b) ? r : b) : ((g < b) ? g : b);
            unsigned char mx = (r > g) ? ((r > b) ? r : b) : ((g > b) ? g : b);
            // background: bright and low chroma
            if (mn > 218 && (mx - mn) < 28) {
                alpha[i] = 0;
            } else {
                alpha[i] = 255;
            }
        } else {
            fprintf(stderr, "Unknown mode: %s\n", mode);
            free(alpha);
            stbi_image_free(data);
            return;
        }
    }

    // Apply Gaussian blur to alpha channel for feathering
    if (feather > 0.0f) {
        unsigned char* blurred_alpha = (unsigned char*)malloc(width * height);
        if (!blurred_alpha) {
            fprintf(stderr, "Memory allocation failed for blurred alpha\n");
            free(alpha);
            stbi_image_free(data);
            return;
        }

        // Simple box blur approximation for feather effect
        int radius = (int)(feather * 2);
        if (radius < 1) radius = 1;

        for (int y = 0; y < height; y++) {
            for (int x = 0; x < width; x++) {
                int sum = 0;
                int count = 0;
                for (int ky = -radius; ky <= radius; ky++) {
                    for (int kx = -radius; kx <= radius; kx++) {
                        int nx = x + kx;
                        int ny = y + ky;
                        if (nx >= 0 && nx < width && ny >= 0 && ny < height) {
                            sum += alpha[ny * width + nx];
                            count++;
                        }
                    }
                }
                blurred_alpha[y * width + x] = (unsigned char)(sum / count);
            }
        }

        memcpy(alpha, blurred_alpha, width * height);
        free(blurred_alpha);
    }

    // Create RGBA data
    unsigned char* rgba_data = (unsigned char*)malloc(width * height * 4);
    if (!rgba_data) {
        fprintf(stderr, "Memory allocation failed for RGBA data\n");
        free(alpha);
        stbi_image_free(data);
        return;
    }

    for (int i = 0; i < width * height; i++) {
        rgba_data[i * 4] = data[i * 3];
        rgba_data[i * 4 + 1] = data[i * 3 + 1];
        rgba_data[i * 4 + 2] = data[i * 3 + 2];
        rgba_data[i * 4 + 3] = alpha[i];
    }

    // Find bounding box
    int min_x = width, max_x = 0, min_y = height, max_y = 0;
    for (int y = 0; y < height; y++) {
        for (int x = 0; x < width; x++) {
            if (alpha[y * width + x] > 0) {
                if (x < min_x) min_x = x;
                if (x > max_x) max_x = x;
                if (y < min_y) min_y = y;
                if (y > max_y) max_y = y;
            }
        }
    }

    // Crop if valid bounding box found
    if (min_x <= max_x && min_y <= max_y) {
        int crop_width = max_x - min_x + 1;
        int crop_height = max_y - min_y + 1;
        unsigned char* cropped_rgba = (unsigned char*)malloc(crop_width * crop_height * 4);
        if (!cropped_rgba) {
            fprintf(stderr, "Memory allocation failed for cropped RGBA data\n");
            free(rgba_data);
            free(alpha);
            stbi_image_free(data);
            return;
        }

        for (int y = min_y; y <= max_y; y++) {
            for (int x = min_x; x <= max_x; x++) {
                int src_idx = (y * width + x) * 4;
                int dst_idx = ((y - min_y) * crop_width + (x - min_x)) * 4;
                cropped_rgba[dst_idx] = rgba_data[src_idx];
                cropped_rgba[dst_idx + 1] = rgba_data[src_idx + 1];
                cropped_rgba[dst_idx + 2] = rgba_data[src_idx + 2];
                cropped_rgba[dst_idx + 3] = rgba_data[src_idx + 3];
            }
        }

        // Save cropped image
        stbi_write_png(out, crop_width, crop_height, 4, cropped_rgba, crop_width * 4);
        printf("%s -> %s %dx%d (%s)\n", strrchr(path, '/') ? strrchr(path, '/') + 1 : path,
               strrchr(out, '/') ? strrchr(out, '/') + 1 : out,
               crop_width, crop_height, mode);

        free(cropped_rgba);
    } else {
        // Save full image if no content found
        stbi_write_png(out, width, height, 4, rgba_data, width * 4);
        printf("%s -> %s %dx%d (%s)\n", strrchr(path, '/') ? strrchr(path, '/') + 1 : path,
               strrchr(out, '/') ? strrchr(out, '/') + 1 : out,
               width, height, mode);
    }

    free(rgba_data);
    free(alpha);
    stbi_image_free(data);
}

int main() {
    make_dir(OUT);

    // Lily pads
    char path1[256], out1[256];
    snprintf(path1, sizeof(path1), "%s/blaetter/12130585.webp", BASE);
    snprintf(out1, sizeof(out1), "%s/leaf-a.png", OUT);
    key_out(path1, out1, "green", 2.0f);

    char path2[256], out2[256];
    snprintf(path2, sizeof(path2), "%s/blaetter/48178242.webp", BASE);
    snprintf(out2, sizeof(out2), "%s/leaf-b.png", OUT);
    key_out(path2, out2, "white", 2.0f);

    // Blossoms with white backgrounds -> clean cutouts (only these two key cleanly)
    char path3[256], out3[256];
    snprintf(path3, sizeof(path3), "%s/blueten/78370994.webp", BASE);
    snprintf(out3, sizeof(out3), "%s/blossom-a.png", OUT);
    key_out(path3, out3, "white", 3.0f);

    char path4[256], out4[256];
    snprintf(path4, sizeof(path4), "%s/blueten/70017289.webp", BASE);
    snprintf(out4, sizeof(out4), "%s/blossom-b.png", OUT);
    key_out(path4, out4, "white", 3.0f);

    printf("done\n");
    return 0;
}
