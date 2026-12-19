#ifndef RUNNER_OVERLAY_COMPOSITOR_H_
#define RUNNER_OVERLAY_COMPOSITOR_H_

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <vector>

// Pixel compositor for the floating widget.
//
// The widget window is an acrylic window: Windows composites it as
// premultiplied alpha, so every pixel carries its own coverage. GDI cannot
// write that coverage -- a solid GDI fill stores colour with alpha 0, and DWM
// then *adds* the colour to the desktop instead of blending over it. That is
// what turned the light palette into white-on-white: the black shell vanished,
// white text stayed white, and every darker colour (track, shadow, inner edge)
// was added to the wallpaper and came out as pale pink.
//
// So the widget does not paint with GDI brushes. It builds its frame here, in
// straight colour plus explicit coverage, and every pixel is written
// premultiplied. `Frame::IsPremultiplied` is the invariant the old code broke:
// a pixel's colour may never exceed its alpha, or DWM has nothing to blend and
// the colour is added to the backdrop instead.
namespace overlay {

struct Color {
  std::uint8_t r = 0;
  std::uint8_t g = 0;
  std::uint8_t b = 0;
  std::uint8_t a = 0;  // straight (non-premultiplied) coverage
};

// Signed distance from a point to a rounded rectangle, in pixels. Negative
// inside. Used for anti-aliased edges on both the glass and the bars.
inline float RoundRectDistance(float x, float y, float l, float t, float r,
                               float b, float radius) {
  const float cx = (l + r) * 0.5f;
  const float cy = (t + b) * 0.5f;
  const float hw = (r - l) * 0.5f;
  const float hh = (b - t) * 0.5f;
  const float rad = std::min(radius, std::min(hw, hh));
  const float qx = std::fabs(x - cx) - (hw - rad);
  const float qy = std::fabs(y - cy) - (hh - rad);
  const float outside = std::sqrt(std::max(qx, 0.0f) * std::max(qx, 0.0f) +
                                  std::max(qy, 0.0f) * std::max(qy, 0.0f));
  const float inside = std::min(std::max(qx, qy), 0.0f);
  return outside + inside - rad;
}

inline float RoundRectCoverage(float x, float y, float l, float t, float r,
                               float b, float radius) {
  // One pixel of soft edge: the distance is measured to the pixel centre.
  return std::clamp(0.5f - RoundRectDistance(x, y, l, t, r, b, radius), 0.0f,
                    1.0f);
}

class Frame {
 public:
  Frame(int width, int height)
      : width_(std::max(width, 0)),
        height_(std::max(height, 0)),
        pixels_(static_cast<std::size_t>(width_) * height_ * 4,
              static_cast<std::uint8_t>(0)) {
    ResetClip();
  }

  int width() const { return width_; }
  int height() const { return height_; }

  // BGRA, premultiplied, top row first: what a 32-bit DIB wants and what DWM
  // composites.
  const std::uint8_t* bits() const { return pixels_.data(); }

  void Clear() {
    std::fill(pixels_.begin(), pixels_.end(), static_cast<std::uint8_t>(0));
  }

  // Everything drawn outside this rectangle is dropped. The frame starts with
  // no clip at all.
  void SetClip(float l, float t, float r, float b) {
    clip_l_ = l;
    clip_t_ = t;
    clip_r_ = r;
    clip_b_ = b;
  }
  void ResetClip() {
    clip_l_ = 0.0f;
    clip_t_ = 0.0f;
    clip_r_ = static_cast<float>(width_);
    clip_b_ = static_cast<float>(height_);
  }

  void FillRect(float l, float t, float r, float b, Color colour) {
    for (int y = static_cast<int>(std::floor(t));
         y < static_cast<int>(std::ceil(b)); ++y) {
      for (int x = static_cast<int>(std::floor(l));
           x < static_cast<int>(std::ceil(r)); ++x) {
        if (x < 0 || y < 0 || x >= width_ || y >= height_) continue;
        Blend(x, y, colour, 1.0f);
      }
    }
  }

  void FillRoundRect(float l, float t, float r, float b, float radius,
                     Color colour) {
    const int x0 = std::max(0, static_cast<int>(std::floor(l)));
    const int y0 = std::max(0, static_cast<int>(std::floor(t)));
    const int x1 = std::min(width_, static_cast<int>(std::ceil(r)));
    const int y1 = std::min(height_, static_cast<int>(std::ceil(b)));
    for (int y = y0; y < y1; ++y) {
      for (int x = x0; x < x1; ++x) {
        const float coverage = RoundRectCoverage(
            static_cast<float>(x) + 0.5f, static_cast<float>(y) + 0.5f, l, t, r,
            b, radius);
        if (coverage <= 0.0f) continue;
        Blend(x, y, colour, coverage);
      }
    }
  }

  // A hairline that follows the rounded outline: the ring between the outer
  // shape and the same shape inset by `thickness`.
  void StrokeRoundRect(float l, float t, float r, float b, float radius,
                       float thickness, Color colour) {
    const int x0 = std::max(0, static_cast<int>(std::floor(l)) - 1);
    const int y0 = std::max(0, static_cast<int>(std::floor(t)) - 1);
    const int x1 = std::min(width_, static_cast<int>(std::ceil(r)) + 1);
    const int y1 = std::min(height_, static_cast<int>(std::ceil(b)) + 1);
    for (int y = y0; y < y1; ++y) {
      for (int x = x0; x < x1; ++x) {
        const float px = static_cast<float>(x) + 0.5f;
        const float py = static_cast<float>(y) + 0.5f;
        const float outer = RoundRectCoverage(px, py, l, t, r, b, radius);
        if (outer <= 0.0f) continue;
        const float inner = RoundRectCoverage(px, py, l + thickness,
                                              t + thickness, r - thickness,
                                              b - thickness, radius - thickness);
        const float coverage = std::clamp(outer - inner, 0.0f, 1.0f);
        if (coverage <= 0.0f) continue;
        Blend(x, y, colour, coverage);
      }
    }
  }

  // Text and any other grayscale coverage: `coverage` is one byte per pixel for
  // a w x h block at (l, t). GDI drew the glyphs into a black bitmap; the
  // brightness of each pixel is how much of the glyph covers it.
  void BlendMask(int l, int t, int w, int h, Color colour,
                 const std::uint8_t* coverage, float opacity = 1.0f) {
    if (coverage == nullptr) return;
    for (int y = 0; y < h; ++y) {
      const int dy = t + y;
      if (dy < 0 || dy >= height_) continue;
      for (int x = 0; x < w; ++x) {
        const int dx = l + x;
        if (dx < 0 || dx >= width_) continue;
        const float cov = (coverage[y * w + x] / 255.0f) * opacity;
        if (cov <= 0.0f) continue;
        Blend(dx, dy, colour, cov);
      }
    }
  }

  // 0xAARRGGBB for tests and readback.
  std::uint32_t Pixel(int x, int y) const {
    if (x < 0 || y < 0 || x >= width_ || y >= height_) return 0;
    const std::uint8_t* p = &pixels_[(static_cast<std::size_t>(y) * width_ + x) * 4];
    return (static_cast<std::uint32_t>(p[3]) << 24) |
           (static_cast<std::uint32_t>(p[2]) << 16) |
           (static_cast<std::uint32_t>(p[1]) << 8) |
           static_cast<std::uint32_t>(p[0]);
  }

  // True when no pixel is brighter than its own alpha: the premultiplied
  // invariant DWM relies on.
  bool IsPremultiplied() const {
    for (std::size_t i = 0; i < pixels_.size(); i += 4) {
      const std::uint8_t a = pixels_[i + 3];
      if (pixels_[i] > a || pixels_[i + 1] > a || pixels_[i + 2] > a) {
        return false;
      }
    }
    return true;
  }

 private:
  void Blend(int x, int y, Color colour, float coverage) {
    const float cx = static_cast<float>(x) + 0.5f;
    const float cy = static_cast<float>(y) + 0.5f;
    if (cx < clip_l_ || cy < clip_t_ || cx > clip_r_ || cy > clip_b_) return;
    const float a = (colour.a / 255.0f) * std::clamp(coverage, 0.0f, 1.0f);
    if (a <= 0.0f) return;
    std::uint8_t* p = &pixels_[(static_cast<std::size_t>(y) * width_ + x) * 4];
    const float inv = 1.0f - a;
    const auto mix = [&](std::uint8_t dst, std::uint8_t src) {
      return static_cast<std::uint8_t>(
          std::clamp(std::lround(dst * inv + src * a), 0L, 255L));
    };
    p[0] = mix(p[0], colour.b);
    p[1] = mix(p[1], colour.g);
    p[2] = mix(p[2], colour.r);
    p[3] = static_cast<std::uint8_t>(
        std::clamp(std::lround(p[3] * inv + a * 255.0f), 0L, 255L));
    // Rounding must never let a channel overtake the alpha it was premultiplied
    // by, or DWM would add that channel to the desktop.
    if (p[0] > p[3]) p[0] = p[3];
    if (p[1] > p[3]) p[1] = p[3];
    if (p[2] > p[3]) p[2] = p[3];
  }

  int width_;
  int height_;
  float clip_l_ = 0.0f;
  float clip_t_ = 0.0f;
  float clip_r_ = 0.0f;
  float clip_b_ = 0.0f;
  std::vector<std::uint8_t> pixels_;
};

// The palette Ahmed settled on. Text is plain and white with no effect of any
// kind (no shadow, no halo, no glow), so the legibility comes from the glass
// instead: a dark slate panel at 55%, his pick on Dec 19 2026 23:41, over the
// white 45% hairline and white 35% highlight. #2DD4BF RAM, #86EFAC CPU and the
// #475569 track are opaque so the bars never wash out over a wallpaper.
struct HudPalette {
  Color glass{0x0B, 0x12, 0x20, 140};
  Color border{255, 255, 255, 115};
  Color highlight{255, 255, 255, 89};
  Color inner_edge{0, 0, 0, 115};
  Color track{0x47, 0x55, 0x69, 255};
  Color ram{0x2D, 0xD4, 0xBF, 255};
  Color cpu{0x86, 0xEF, 0xAC, 255};
  Color value{255, 255, 255, 255};
  Color label{0xD1, 0xD5, 0xDB, 255};
  Color on_accent{255, 255, 255, 255};
  Color chip{255, 255, 255, 26};
  Color chip_border{255, 255, 255, 51};
};

// Compact square geometry, shared with the test that proves nothing is clipped.
// One line per metric: label on the left, percentage on the right, the bar
// under them. The window is the smallest size where a 12px line and a 72px bar
// fit with margins on both sides.
struct CompactGeometry {
  static constexpr int kWindow = 96;
  static constexpr int kPad = 12;
  static constexpr int kTextPx = 12;
  static constexpr int kRow1TextTop = 14;
  static constexpr int kRow1BarTop = 34;
  static constexpr int kRow2TextTop = 54;
  static constexpr int kRow2BarTop = 74;
  static constexpr int kBarHeight = 7;
};

// Deliberately conservative monospace metrics: a face at `px` advances at most
// about 0.62 * px per glyph and needs about 1.35 * px of line box. Real GDI
// measurement at runtime decides the actual draw rect; this is what the layout
// test holds the geometry to, so a rect that cannot hold its text fails before
// it reaches a screenshot.
inline int EstimatedTextWidth(const wchar_t* text, int px) {
  int glyphs = 0;
  for (const wchar_t* c = text; *c != L'\0'; ++c) ++glyphs;
  return (glyphs * px * 62 + 99) / 100;
}

inline int EstimatedLineHeight(int px) { return (px * 135 + 99) / 100; }

// The glass itself: one translucent white sheet, rounded, anti-aliased. DWM
// supplies the blur behind it; the tint is ours, so its opacity is exactly the
// 30% in the palette instead of a grey level standing in for an alpha.
inline void PaintGlass(Frame& frame, float radius, const HudPalette& palette) {
  frame.FillRoundRect(0.0f, 0.0f, static_cast<float>(frame.width()),
                      static_cast<float>(frame.height()), radius,
                      palette.glass);
}

// Hairline, top highlight and the dark inner edge.
inline void PaintChrome(Frame& frame, float radius, const HudPalette& palette) {
  const float w = static_cast<float>(frame.width());
  const float h = static_cast<float>(frame.height());
  frame.StrokeRoundRect(0.5f, 0.5f, w - 0.5f, h - 0.5f, radius, 1.0f,
                        palette.border);
  frame.StrokeRoundRect(1.5f, 1.5f, w - 1.5f, h - 1.5f, radius - 1.0f, 1.0f,
                        palette.inner_edge);
  // The highlight only runs along the top of the glass.
  frame.SetClip(0.0f, 0.0f, w, h * 0.42f);
  frame.StrokeRoundRect(1.5f, 1.5f, w - 1.5f, h - 1.5f, radius - 1.0f, 1.0f,
                        palette.highlight);
  frame.ResetClip();
}

// A rounded track with the fill laid over it. Both are opaque: a bar that is
// translucent over an unknown wallpaper is a bar that disappears.
inline void PaintBar(Frame& frame, float l, float t, float r, float b,
                     double percent, Color fill, Color track) {
  const double clamped = std::clamp(percent, 0.0, 100.0);
  frame.FillRoundRect(l, t, r, b, 4.0f, track);
  const float fill_r =
      l + static_cast<float>((r - l) * (clamped / 100.0));
  if (fill_r - l > 1.5f) {
    frame.FillRoundRect(l, t, fill_r, b, 4.0f, fill);
  }
}

}  // namespace overlay

#endif  // RUNNER_OVERLAY_COMPOSITOR_H_
