// Copyright (c) 2026 UniCone-dev <https://github.com/UniCone-dev>
// SPDX-License-Identifier: MIT
//
// Qt-free box blur used for the soft neumorphic shadows. Kept free of Qt so it can be unit-tested anywhere.
#pragma once
#include <algorithm>
#include <cstddef>
#include <vector>

namespace tomo {

// Blurs a w*h single-channel float image in place. Pixels outside the image count as 0, so shadows fade out
// cleanly at the borders. Three box passes approximate a Gaussian.
inline void boxBlur(std::vector<float> &img, int w, int h, int radius, int passes = 3)
{
    if (radius < 1 || w < 1 || h < 1 || img.size() < std::size_t(w) * std::size_t(h))
        return;
    std::vector<float> tmp(img.size());
    const float inv = 1.0f / float(2 * radius + 1);

    for (int pass = 0; pass < passes; ++pass) {
        // horizontal: img -> tmp
        for (int y = 0; y < h; ++y) {
            const float *src = &img[std::size_t(y) * w];
            float *dst = &tmp[std::size_t(y) * w];
            float sum = 0.0f;
            for (int x = 0; x <= std::min(radius, w - 1); ++x)
                sum += src[x];
            for (int x = 0; x < w; ++x) {
                dst[x] = sum * inv;
                const int add = x + radius + 1;
                const int sub = x - radius;
                if (add < w) sum += src[add];
                if (sub >= 0) sum -= src[sub];
            }
        }
        // vertical: tmp -> img
        for (int x = 0; x < w; ++x) {
            float sum = 0.0f;
            for (int y = 0; y <= std::min(radius, h - 1); ++y)
                sum += tmp[std::size_t(y) * w + x];
            for (int y = 0; y < h; ++y) {
                img[std::size_t(y) * w + x] = sum * inv;
                const int add = y + radius + 1;
                const int sub = y - radius;
                if (add < h) sum += tmp[std::size_t(add) * w + x];
                if (sub >= 0) sum -= tmp[std::size_t(sub) * w + x];
            }
        }
    }
}

} // namespace tomo
