// abstraction-provenance: {"artifact_sha256": "9219cdceac619cbb005756be98229010f7ccacc751c88fe4cfb16fb68249bd48", "source_sha256": "d3cdbbce0dcdb8c5bd1eb13286a0297d8783368acbf6061af1fcdc3f65ae4cf6", "target_language": "cpp"}
// process-pond-textures.py — portiert nach cpp
// Quelle: python, Onboarding@main:scripts/process-pond-textures.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <string>
#include <filesystem>
#include <stdexcept>
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <vector>
#include <limits>

#define STB_IMAGE_IMPLEMENTATION
#define STB_IMAGE_WRITE_IMPLEMENTATION
#define STB_IMAGE_RESIZE_IMPLEMENTATION

#include "stb_image.h"
#include "stb_image_write.h"
#include "stb_image_resize.h"

namespace fs = std::filesystem;

const std::string BASE = "public/media/pond";
const std::string OUT = "public/media/pond/processed";

struct Image {
    int width, height, channels;
    std::vector<uint8_t> data;
    
    Image() : width(0), height(0), channels(0) {}
    
    Image(int w, int h, int c) : width(w), height(h), channels(c) {
        data.resize(width * height * channels);
    }
};

Image load_image(const std::string& path) {
    Image img;
    unsigned char* data = stbi_load(path.c_str(), &img.width, &img.height, &img.channels, 0);
    if (!data) {
        throw std::runtime_error("Failed to load image: " + path);
    }
    
    img.data.assign(data, data + img.width * img.height * img.channels);
    stbi_image_free(data);
    return img;
}

void save_image(const std::string& path, const Image& img) {
    if (!stbi_write_png(path.c_str(), img.width, img.height, img.channels, img.data.data(), img.width * img.channels)) {
        throw std::runtime_error("Failed to save image: " + path);
    }
}

std::vector<float> gaussian_blur(const std::vector<uint8_t>& input, int width, int height, float sigma) {
    // Simple Gaussian blur implementation
    int kernel_size = static_cast<int>(sigma * 2 * 2 + 1);
    if (kernel_size % 2 == 0) kernel_size++;
    
    std::vector<float> kernel(kernel_size);
    float sum = 0.0f;
    int half_size = kernel_size / 2;
    
    for (int i = 0; i < kernel_size; i++) {
        float x = i - half_size;
        kernel[i] = std::exp(-(x*x) / (2 * sigma * sigma));
        sum += kernel[i];
    }
    
    for (int i = 0; i < kernel_size; i++) {
        kernel[i] /= sum;
    }
    
    std::vector<float> output(width * height, 0.0f);
    std::vector<float> temp(width * height, 0.0f);
    
    // Horizontal pass
    for (int y = 0; y < height; y++) {
        for (int x = 0; x < width; x++) {
            float value = 0.0f;
            for (int k = 0; k < kernel_size; k++) {
                int px = x + k - half_size;
                px = std::max(0, std::min(width - 1, px));
                value += input[y * width + px] * kernel[k];
            }
            temp[y * width + x] = value;
        }
    }
    
    // Vertical pass
    for (int y = 0; y < height; y++) {
        for (int x = 0; x < width; x++) {
            float value = 0.0f;
            for (int k = 0; k < kernel_size; k++) {
                int py = y + k - half_size;
                py = std::max(0, std::min(height - 1, py));
                value += temp[py * width + x] * kernel[k];
            }
            output[y * width + x] = value;
        }
    }
    
    return output;
}

std::tuple<int, int, int, int> get_bbox(const std::vector<uint8_t>& alpha, int width, int height) {
    int min_x = width, max_x = -1, min_y = height, max_y = -1;
    
    for (int y = 0; y < height; y++) {
        for (int x = 0; x < width; x++) {
            if (alpha[y * width + x] > 0) {
                min_x = std::min(min_x, x);
                max_x = std::max(max_x, x);
                min_y = std::min(min_y, y);
                max_y = std::max(max_y, y);
            }
        }
    }
    
    if (min_x > max_x) {
        return std::make_tuple(0, 0, 0, 0); // No content
    }
    
    return std::make_tuple(min_x, min_y, max_x, max_y);
}

void key_out(const std::string& path, const std::string& out, const std::string& mode, float feather = 2.0f) {
    Image img = load_image(path);
    
    if (img.channels < 3) {
        throw std::runtime_error("Image must have at least 3 channels");
    }
    
    std::vector<uint8_t> alpha(img.width * img.height);
    
    if (mode == "green") {
        // Dark-green background: low overall brightness AND green-dominant-but-dark.
        // Foreground leaf is much brighter / lighter green.
        for (int i = 0; i < img.width * img.height; i++) {
            float r = img.data[i * img.channels + 0];
            float g = img.data[i * img.channels + 1];
            float b = img.data[i * img.channels + 2];
            
            float lum = (r + g + b) / 3.0f;
            // background pixels: very dark (lum < ~35) — the bg is ~(3,50,0)=17
            bool bg = lum < 40.0f;
            alpha[i] = bg ? 0 : 255;
        }
    } else if (mode == "white") {
        // White background: near-white, low saturation.
        for (int i = 0; i < img.width * img.height; i++) {
            float r = img.data[i * img.channels + 0];
            float g = img.data[i * img.channels + 1];
            float b = img.data[i * img.channels + 2];
            
            float mn = std::min({r, g, b});
            float mx = std::max({r, g, b});
            
            // background: bright and low chroma
            bool white = (mn > 218.0f) && ((mx - mn) < 28.0f);
            alpha[i] = white ? 0 : 255;
        }
    } else {
        throw std::invalid_argument("Invalid mode: " + mode);
    }
    
    // Feather the mask edges to avoid hard aliasing.
    std::vector<float> blurred_alpha = gaussian_blur(alpha, img.width, img.height, feather);
    
    // Convert back to uint8_t
    for (size_t i = 0; i < blurred_alpha.size(); i++) {
        alpha[i] = static_cast<uint8_t>(std::round(std::clamp(blurred_alpha[i], 0.0f, 255.0f)));
    }
    
    // Create RGBA image
    Image rgba_img(img.width, img.height, 4);
    for (int i = 0; i < img.width * img.height; i++) {
        rgba_img.data[i * 4 + 0] = img.data[i * img.channels + 0];
        rgba_img.data[i * 4 + 1] = img.data[i * img.channels + 1];
        rgba_img.data[i * 4 + 2] = img.data[i * img.channels + 2];
        rgba_img.data[i * 4 + 3] = alpha[i];
    }
    
    // Bound to content to keep the plane tight and reduce empty texels.
    auto [min_x, min_y, max_x, max_y] = get_bbox(alpha, img.width, img.height);
    
    if (min_x <= max_x && min_y <= max_y) {
        int new_width = max_x - min_x + 1;
        int new_height = max_y - min_y + 1;
        
        Image cropped_img(new_width, new_height, 4);
        for (int y = 0; y < new_height; y++) {
            for (int x = 0; x < new_width; x++) {
                int src_idx = (min_y + y) * img.width + (min_x + x);
                int dst_idx = y * new_width + x;
                
                cropped_img.data[dst_idx * 4 + 0] = rgba_img.data[src_idx * 4 + 0];
                cropped_img.data[dst_idx * 4 + 1] = rgba_img.data[src_idx * 4 + 1];
                cropped_img.data[dst_idx * 4 + 2] = rgba_img.data[src_idx * 4 + 2];
                cropped_img.data[dst_idx * 4 + 3] = rgba_img.data[src_idx * 4 + 3];
            }
        }
        
        save_image(out, cropped_img);
    } else {
        save_image(out, rgba_img);
    }
    
    std::cout << fs::path(path).filename() << " -> " << fs::path(out).filename() 
              << " (" << rgba_img.width << "x" << rgba_img.height << ") (" << mode << ")" << std::endl;
}

int main() {
    // Create output directory
    fs::create_directories(OUT);
    
    try {
        // Lily pads
        key_out(BASE + "/blaetter/12130585.webp", OUT + "/leaf-a.png", "green");
        key_out(BASE + "/blaetter/48178242.webp", OUT + "/leaf-b.png", "white");
        
        // Blossoms with white backgrounds -> clean cutouts (only these two key cleanly)
        key_out(BASE + "/blueten/78370994.webp", OUT + "/blossom-a.png", "white", 3.0f);
        key_out(BASE + "/blueten/70017289.webp", OUT + "/blossom-b.png", "white", 3.0f);
        
        std::cout << "done" << std::endl;
    } catch (const std::exception& e) {
        std::cerr << "Error: " << e.what() << std::endl;
        return 1;
    }
    
    return 0;
}
