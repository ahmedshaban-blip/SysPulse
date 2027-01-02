#ifndef RUNNER_OVERLAY_COMPOSITOR_H_
#define RUNNER_OVERLAY_COMPOSITOR_H_

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <string>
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
  // The width never changes; the height grows by the speed row only.
  static constexpr int kWindow = 96;
  static constexpr int kHeight = 96;
  static constexpr int kHeightWithSpeed = 116;
  static constexpr int kPad = 12;
  static constexpr int kTextPx = 12;
  // Row 1: RAM. Row 2: CPU. Each label sits on the baseline with its bar
  // directly underneath, and the two rows keep eight pixels between them.
  static constexpr int kRow1TextTop = 14;
  static constexpr int kRow1BarTop = 33;
  static constexpr int kRow2TextTop = 48;
  static constexpr int kRow2BarTop = 67;
  static constexpr int kBarHeight = 7;
  // Where the single line sits when the widget shows only one metric: centred
  // between the two-row positions, so it never looks like it fell to the top.
  static constexpr int kSingleTextTop = 34;
  static constexpr int kSingleBarTop = 53;

  // Row 3: the speed, drawn only when the compact switch is on. It ends at 97,
  // which leaves nineteen pixels under it, so nothing comes near the twenty
  // pixel corner arc.
  static constexpr int kSpeedTextTop = 84;
  static constexpr int kSpeedTextPx = 11;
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

// The window is sized in physical pixels. At fractional display scaling the
// logical size rounds to whole pixels; the frame is always built at exactly the
// client size, so the glass reaches the window edge and there is no margin for
// anything to show in.
inline int PhysicalPixels(int logical, double scale) {
  return static_cast<int>(static_cast<double>(logical) * scale + 0.5);
}

// Trims a run to the width it has, so a long app name cannot spill out of its
// row or over the amount next to it.
inline std::wstring FitText(const std::wstring& text, int max_px, int px) {
  if (EstimatedTextWidth(text.c_str(), px) <= max_px) return text;
  std::wstring out = text;
  while (!out.empty() &&
         EstimatedTextWidth((out + L"...").c_str(), px) > max_px) {
    out.pop_back();
  }
  return out + L"...";
}

// ---------------------------------------------------------------------------
// Layout
// ---------------------------------------------------------------------------
//
// The geometry of all three states lives here, not in the paint code, so the
// test can hold it to the same numbers the widget draws with: every run's
// estimated glyph bounds must fit inside the widget with padding, no run may
// overlap another, and nothing may fall outside the window.

enum class Align { kLeft, kRight, kCenter };
enum class Face { kMono, kUi, kSymbol };
enum class Role { kValue, kLabel, kAccent };

struct TextRun {
  std::wstring text;
  int left = 0;   // alignment box
  int right = 0;  // alignment box
  int top = 0;    // top of the text cell
  int px = 12;    // font pixel size
  Align align = Align::kLeft;
  Face face = Face::kMono;
  Role role = Role::kValue;
};

struct RectF {
  float l = 0, t = 0, r = 0, b = 0;
};

struct Layout {
  int width = 0;
  int height = 0;
  std::vector<TextRun> runs;
  std::vector<RectF> bars;    // track rects, the fill is drawn inside
  std::vector<RectF> chips;   // rounded surfaces behind runs
};

// Which metrics the compact widget draws. The values match the order the Dart
// side sends: 0 CPU, 1 memory, 2 both.
enum class WidgetMetric : int { kCpu = 0, kMemory = 1, kBoth = 2 };

/// Which direction the speed line shows. The values match the order the Dart
/// side sends: 0 download, 1 upload, 2 both.
enum class NetworkMetricMode : int {
  kDownloadOnly = 0,
  kUploadOnly = 1,
  kBoth = 2,
};

/// The value the mailbox message carries. Anything unknown keeps both, which is
/// what a build that has not been told yet should show.
inline NetworkMetricMode NetworkModeFromMessage(int value) {
  switch (value) {
    case 0:
      return NetworkMetricMode::kDownloadOnly;
    case 1:
      return NetworkMetricMode::kUploadOnly;
    default:
      return NetworkMetricMode::kBoth;
  }
}

/// Bytes a second as something a person reads: `0 KB/s`, `420 KB/s`,
/// `2.4 MB/s`. The same steps as the Dart helper, so the widget and the title
/// bar can never disagree about the same number.
inline std::wstring FormatSpeedWide(double bytes_per_sec) {
  const double bytes =
      (bytes_per_sec > 0 && !std::isnan(bytes_per_sec)) ? bytes_per_sec : 0.0;
  const double kb = 1024.0;
  const double mb = kb * 1024.0;
  wchar_t buf[32];
  if (bytes < mb) {
    const double kilobytes = bytes < kb ? 0.0 : bytes / kb;
    swprintf(buf, 32, L"%.0f KB/s", kilobytes);
  } else {
    swprintf(buf, 32, L"%.1f MB/s", bytes / mb);
  }
  return std::wstring(buf);
}

struct LayoutInput {
  WidgetMetric widget_metric = WidgetMetric::kBoth;
  NetworkMetricMode network_metric_mode = NetworkMetricMode::kBoth;
  double net_down_bps = 0;
  double net_up_bps = 0;
  // The two switches, from the settings screen. Off means the line is not
  // drawn and the surface gives back the room it took.
  bool show_compact_speed = false;
  bool show_expanded_speed = true;
  double ram_percent = 0;
  double cpu_percent = 0;
  double c_free_gb = 0;
  std::wstring toast;
  std::wstring app1;
  std::wstring app2;
  double app1_mb = 0;
  double app2_mb = 0;
};

struct RunBounds {
  int l = 0, t = 0, r = 0, b = 0;
};

inline RunBounds BoundsOf(const TextRun& run) {
  const int w = EstimatedTextWidth(run.text.c_str(), run.px);
  const int h = EstimatedLineHeight(run.px);
  int l = run.left;
  if (run.align == Align::kRight) {
    l = run.right - w;
  } else if (run.align == Align::kCenter) {
    l = run.left + (run.right - run.left - w) / 2;
  }
  return RunBounds{l, run.top, l + w, run.top + h};
}

inline bool Overlaps(const RunBounds& a, const RunBounds& b) {
  return a.l < b.r && b.l < a.r && a.t < b.b && b.t < a.b;
}

inline TextRun MakeRun(std::wstring text, int left, int right, int top, int px,
                       Align align, Face face = Face::kMono,
                       Role role = Role::kValue) {
  TextRun run;
  run.text = std::move(text);
  run.left = left;
  run.right = right;
  run.top = top;
  run.px = px;
  run.align = align;
  run.face = face;
  run.role = role;
  return run;
}

/// The resting square's own format: the number and one letter, no `/s` and no
/// `B`, so the pair stays crisp inside 96 pixels: `0`, `32K`, `762K`, `1.6M`.
/// The switch to megabytes is at 1024 KB, and the switch away from zero at
/// 1024 bytes, both checked by the test.
inline std::wstring FormatSpeedCompact(double bytes_per_sec) {
  const double bytes =
      (bytes_per_sec > 0 && !std::isnan(bytes_per_sec)) ? bytes_per_sec : 0.0;
  const double kb = 1024.0;
  const double mb = kb * 1024.0;
  wchar_t buf[32];
  if (bytes < kb) {
    swprintf(buf, 32, L"%.0f", 0.0);
  } else if (bytes < mb) {
    swprintf(buf, 32, L"%.0fK", bytes / kb);
  } else {
    swprintf(buf, 32, L"%.1fM", bytes / mb);
  }
  return std::wstring(buf);
}

/// The compact square's speed line: the two rates side by side, each with its
/// arrow, in the small type. Respects the same mode as the open widget.
inline void AppendCompactNetworkRuns(Layout& out, const LayoutInput& in) {
  const int top = CompactGeometry::kSpeedTextTop;
  const int px = CompactGeometry::kSpeedTextPx;
  const int left = CompactGeometry::kPad;
  const int right = CompactGeometry::kWindow - CompactGeometry::kPad;
  const std::wstring down = L"\u2193" + FormatSpeedCompact(in.net_down_bps);
  const std::wstring up = L"\u2191" + FormatSpeedCompact(in.net_up_bps);
  switch (in.network_metric_mode) {
    case NetworkMetricMode::kDownloadOnly:
      out.runs.push_back(MakeRun(down, left, right, top, px, Align::kLeft,
                                 Face::kMono, Role::kLabel));
      break;
    case NetworkMetricMode::kUploadOnly:
      out.runs.push_back(MakeRun(up, left, right, top, px, Align::kRight,
                                 Face::kMono, Role::kLabel));
      break;
    case NetworkMetricMode::kBoth:
      out.runs.push_back(MakeRun(down, left, left + (right - left) / 2, top, px,
                                 Align::kLeft, Face::kMono, Role::kLabel));
      out.runs.push_back(MakeRun(up, left + (right - left) / 2, right, top, px,
                                 Align::kRight, Face::kMono, Role::kLabel));
      break;
  }
}

/// The one line the wide bar and the panel carry: down on the left, up on the
/// right, and only the directions the setting asks for.
inline void AppendNetworkRuns(Layout& out, const LayoutInput& in, int top,
                              int left, int right, int px) {
  const std::wstring down = L"\u2193 " + FormatSpeedWide(in.net_down_bps);
  const std::wstring up = L"\u2191 " + FormatSpeedWide(in.net_up_bps);
  switch (in.network_metric_mode) {
    case NetworkMetricMode::kDownloadOnly:
      out.runs.push_back(MakeRun(down, left, right, top, px, Align::kLeft,
                                 Face::kMono, Role::kLabel));
      break;
    case NetworkMetricMode::kUploadOnly:
      out.runs.push_back(MakeRun(up, left, right, top, px, Align::kRight,
                                 Face::kMono, Role::kLabel));
      break;
    case NetworkMetricMode::kBoth:
      out.runs.push_back(MakeRun(down, left, left + (right - left) / 2, top, px,
                                 Align::kLeft, Face::kMono, Role::kLabel));
      out.runs.push_back(MakeRun(up, left + (right - left) / 2, right, top, px,
                                 Align::kRight, Face::kMono, Role::kLabel));
      break;
  }
}

// ---------------------------------------------------------------------------
// The safe inner bounds
// ---------------------------------------------------------------------------
//
// A run may not come within the padding of any edge, and may not enter the
// corner arcs either: the window's region is a rounded rectangle, so a rect that
// sits close to a corner is clipped even when its coordinates look inside. Both
// rules are expressed here, so the test holds every run in every state to them
// rather than to a list of numbers that could drift.

/// How far the corner arc of a rounded rectangle of [radius] reaches in from the
/// edge, along a diagonal: `r - r/sqrt(2)`, rounded up to whole pixels.
inline int CornerInset(int radius) {
  const double inset = static_cast<double>(radius) * (1.0 - 0.7071067811865476);
  return static_cast<int>(std::ceil(inset));
}

/// Whether the whole of [b] is inside a [w] by [h] rounded rectangle of
/// [radius], with [pad] to spare on every side. All four corners of the run are
/// tested against the arcs, which is exact for a rounded rectangle.
inline bool InsideRoundedBounds(const RunBounds& b, int w, int h, int radius,
                                int pad) {
  if (b.l < pad || b.t < pad || b.r > w - pad || b.b > h - pad) return false;
  const double r = static_cast<double>(radius);
  const double inset = static_cast<double>(CornerInset(radius));
  struct Corner {
    double x, y;
  };
  const Corner corners[4] = {{static_cast<double>(b.l), static_cast<double>(b.t)},
                             {static_cast<double>(b.r), static_cast<double>(b.t)},
                             {static_cast<double>(b.l), static_cast<double>(b.b)},
                             {static_cast<double>(b.r), static_cast<double>(b.b)}};
  for (const Corner& c : corners) {
    // Only the four corner squares need the distance test.
    double cx = 0.0;
    double cy = 0.0;
    bool in_corner = false;
    if (c.x < r && c.y < r) {
      cx = r;
      cy = r;
      in_corner = true;
    } else if (c.x > w - r && c.y < r) {
      cx = w - r;
      cy = r;
      in_corner = true;
    } else if (c.x < r && c.y > h - r) {
      cx = r;
      cy = h - r;
      in_corner = true;
    } else if (c.x > w - r && c.y > h - r) {
      cx = w - r;
      cy = h - r;
      in_corner = true;
    }
    if (!in_corner) continue;
    const double dx = c.x - cx;
    const double dy = c.y - cy;
    if (dx * dx + dy * dy > (r - inset) * (r - inset)) return false;
  }
  return true;
}

// The compact square: one line per metric, label left and percentage right,
// bar underneath.
inline Layout CompactLayout(const LayoutInput& in) {
  Layout out;
  out.width = CompactGeometry::kWindow;
  out.height = in.show_compact_speed ? CompactGeometry::kHeightWithSpeed
                                     : CompactGeometry::kHeight;
  const int pad = CompactGeometry::kPad;
  const int px = CompactGeometry::kTextPx;
  const int right = out.width - pad;
  const int rows[2][2] = {{CompactGeometry::kRow1TextTop,
                           CompactGeometry::kRow1BarTop},
                          {CompactGeometry::kRow2TextTop,
                           CompactGeometry::kRow2BarTop}};
  const wchar_t* labels[2] = {L"RAM", L"CPU"};
  const double values[2] = {in.ram_percent, in.cpu_percent};

  // The setting decides which lines exist: CPU only, memory only, or both.
  std::vector<int> shown;
  switch (in.widget_metric) {
    case WidgetMetric::kCpu:
      shown.push_back(1);
      break;
    case WidgetMetric::kMemory:
      shown.push_back(0);
      break;
    case WidgetMetric::kBoth:
      shown.push_back(0);
      shown.push_back(1);
      break;
  }
  const bool single = shown.size() == 1;

  for (const int i : shown) {
    wchar_t buf[16];
    swprintf(buf, 16, L"%.0f%%", values[i] < 0 ? 0 : (values[i] > 100 ? 100 : values[i]));
    const int text_top = single ? CompactGeometry::kSingleTextTop : rows[i][0];
    const int bar_top = single ? CompactGeometry::kSingleBarTop : rows[i][1];
    out.runs.push_back(MakeRun(labels[i], pad, right, text_top, px, Align::kLeft, Face::kMono, Role::kLabel));
    out.runs.push_back(MakeRun(buf, pad, right, text_top, px, Align::kRight));
    out.bars.push_back(RectF{static_cast<float>(pad), static_cast<float>(bar_top),
                             static_cast<float>(right),
                             static_cast<float>(bar_top + CompactGeometry::kBarHeight)});
  }
  if (in.show_compact_speed) {
    AppendCompactNetworkRuns(out, in);
  }
  return out;
}

// The wide bar: 252x84, label left, percentage right, bar between them, and
// the live network speed along the bottom. The height is the smallest that
// holds the third line with the same four pixels of margin the other runs have:
// the line ends at 79, so 84 is 79 plus that margin and nothing else.
inline Layout WideLayout(const LayoutInput& in, int width = 252) {
  Layout out;
  out.width = width;
  // The second row's text ends at 62, so 74 is the shortest bar that keeps the
  // twelve pixel rule at the bottom; the speed row needs 92.
  out.height = in.show_expanded_speed ? 92 : 74;
  const int left_end = out.width - 78;
  const int px = 13;
  if (!in.toast.empty()) {
    out.chips.push_back(RectF{12, 18, static_cast<float>(left_end), 54});
    out.runs.push_back(MakeRun(FitText(in.toast, left_end - 18, px), 14,
                               left_end - 2, 27, px, Align::kCenter,
                               Face::kMono, Role::kValue));
  } else {
    const int tops[2] = {18, 44};
    const wchar_t* labels[2] = {L"RAM", L"CPU"};
    const double values[2] = {in.ram_percent, in.cpu_percent};
    for (int i = 0; i < 2; ++i) {
      wchar_t buf[16];
      swprintf(buf, 16, L"%.0f%%", values[i] < 0 ? 0 : (values[i] > 100 ? 100 : values[i]));
      out.runs.push_back(MakeRun(labels[i], 12, 44, tops[i], px, Align::kLeft, Face::kMono, Role::kLabel));
      out.runs.push_back(MakeRun(buf, left_end - 36, left_end, tops[i], px, Align::kRight));
      out.bars.push_back(RectF{46, static_cast<float>(tops[i] + 6),
                               static_cast<float>(left_end - 38),
                               static_cast<float>(tops[i] + 13)});
    }
  }
  out.chips.push_back(RectF{static_cast<float>(out.width - 70), 18,
                            static_cast<float>(out.width - 34), 54});
  out.runs.push_back(MakeRun(L"\u26A1", out.width - 70, out.width - 34, 27, 15,
                             Align::kCenter, Face::kSymbol, Role::kAccent));
  out.runs.push_back(MakeRun(L"\u25BC", out.width - 30, out.width - 8, 27, 11,
                             Align::kCenter, Face::kMono, Role::kLabel));
  if (in.show_expanded_speed) {
    AppendNetworkRuns(out, in, 64, 12, out.width - 12, 11);
  }
  return out;
}

// The expanded panel: 268x186, the wide bar plus the disk line, a Hide button
// and the two heaviest apps.
inline Layout ExpandedLayout(const LayoutInput& in) {
  Layout out = WideLayout(in, 268);
  out.height = 186;
  const int w = out.width;
  wchar_t disk[64];
  swprintf(disk, 64, L"C: FREE %.1f GB", in.c_free_gb);
  out.runs.push_back(MakeRun(disk, 12, w - 92, 84, 11, Align::kLeft, Face::kMono,
                             Role::kLabel));
  out.chips.push_back(RectF{static_cast<float>(w - 58), 80,
                            static_cast<float>(w - 12), 100});
  out.runs.push_back(MakeRun(L"Hide", w - 58, w - 12, 84, 11, Align::kCenter,
                             Face::kMono, Role::kLabel));

  const std::wstring names[2] = {in.app1, in.app2};
  const double mb[2] = {in.app1_mb, in.app2_mb};
  int row_y = 106;
  for (int i = 0; i < 2; ++i) {
    if (names[i].empty()) continue;
    out.chips.push_back(RectF{12, static_cast<float>(row_y),
                              static_cast<float>(w - 12),
                              static_cast<float>(row_y + 28)});
    wchar_t amount[32];
    swprintf(amount, 32, L"%.0f MB", mb[i]);
    out.runs.push_back(MakeRun(FitText(names[i], w - 82 - 24, 12), 20, w - 82,
                               row_y + 7, 12, Align::kLeft,
                               Face::kUi, Role::kValue));
    out.runs.push_back(MakeRun(amount, w - 80, w - 18, row_y + 7, 11, Align::kRight,
                               Face::kMono, Role::kLabel));
    row_y += 34;
  }
  return out;
}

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


// ---------------------------------------------------------------------------
// Widget window behaviour: where it sits in the Z-order, how it resizes while
// the pointer is on it, and when the window region has to be cut again.
//
// These were decisions buried in main.cpp's window procedure, which no test
// could reach. They are pure here, so the C++ test holds them: both layer
// modes, the animated width and height staying inside their two ends, and the
// frame-by-frame questions the hover animation asks.
// ---------------------------------------------------------------------------

/// How the floating widget behaves in the Windows Z-order.
enum class WidgetLayerMode {
  /// Above every normal window, kept there by a timer. The original behaviour.
  kAlwaysOnTop,
  /// On the desktop only: any normal window covers it.
  kDesktopOnly,
};

/// The band a window is placed in.
enum class ZOrder {
  kTopmost,
  kBottom,
};

/// Which of the widget's own controls a click lands on.
enum class OverlayControl { kNone, kBoost, kExpand, kHide };

inline bool PointInControl(int x, int y, int l, int t, int r, int b) {
  return x >= l && x < r && y >= t && y < b;
}

/// The one place that decides what a click hits, in the order the window
/// procedure acts on it. The rects are derived from the width, and the test
/// asserts that no two of them overlap in either state, so a click cannot fall
/// into two controls and have the wrong one win.
inline OverlayControl ControlAt(int x, int y, int width, bool expanded) {
  if (PointInControl(x, y, width - 70, 16, width - 34, 56)) {
    return OverlayControl::kBoost;
  }
  if (PointInControl(x, y, width - 30, 16, width - 8, 56)) {
    return OverlayControl::kExpand;
  }
  if (expanded && PointInControl(x, y, width - 58, 79, width - 12, 99)) {
    return OverlayControl::kHide;
  }
  return OverlayControl::kNone;
}

/// What releasing a control does. Nothing on the widget hides it any more: the
/// panel's Hide button collapses the panel exactly as the arrow does, and the
/// widget itself is hidden from the app's own title bar.
enum class ControlAction { kNone, kPurge, kTogglePanel, kCollapse };

inline ControlAction ActionFor(OverlayControl control) {
  switch (control) {
    case OverlayControl::kBoost:
      return ControlAction::kPurge;
    case OverlayControl::kExpand:
      return ControlAction::kTogglePanel;
    case OverlayControl::kHide:
      return ControlAction::kCollapse;
    case OverlayControl::kNone:
      return ControlAction::kNone;
  }
  return ControlAction::kNone;
}

/// The value the mailbox message carries: 0 always on top, 1 desktop only.
/// Anything else keeps the widget where it has always been, above the others.
inline WidgetLayerMode LayerModeFromMessage(int value) {
  return value == 1 ? WidgetLayerMode::kDesktopOnly
                    : WidgetLayerMode::kAlwaysOnTop;
}

/// A window that still carries WS_EX_TOPMOST stays above normal windows
/// whatever SetWindowPos is asked for, so the style bit and the placement have
/// to be changed together or the desktop mode silently does nothing.
inline bool WantsTopmostStyle(WidgetLayerMode mode) {
  return mode == WidgetLayerMode::kAlwaysOnTop;
}

/// Whether the widget keeps re-raising itself. Only meaningful above other
/// windows; on the desktop it would fight the user's own windows.
inline bool ShouldRunTopmostTimer(WidgetLayerMode mode) {
  return mode == WidgetLayerMode::kAlwaysOnTop;
}

inline ZOrder ZOrderFor(WidgetLayerMode mode) {
  return mode == WidgetLayerMode::kAlwaysOnTop ? ZOrder::kTopmost
                                               : ZOrder::kBottom;
}

/// Grow/shrink progress for one frame, eased. Deterministic: the same inputs
/// give the same width, so a dropped frame cannot make the widget jump.
inline double AnimatedGrow(double from, double to, double elapsed_ms,
                           double duration_ms) {
  if (duration_ms <= 0.0) return to;
  double t = elapsed_ms <= 0.0 ? 0.0 : elapsed_ms / duration_ms;
  t = t > 1.0 ? 1.0 : t;
  const double eased =
      t < 0.5 ? 4.0 * t * t * t : 1.0 - std::pow(-2.0 * t + 2.0, 3.0) / 2.0;
  return from + (to - from) * eased;
}

/// One animated dimension in pixels, never outside the two ends whatever the
/// progress value is. The parameters are not called small and large: windows.h
/// defines `small` as char, and `int small` then reads as `int char`.
inline int AnimatedSize(int resting, int widest, double grow) {
  const double clamped = grow < 0.0 ? 0.0 : (grow > 1.0 ? 1.0 : grow);
  const int size =
      resting + static_cast<int>(std::lround((widest - resting) * clamped));
  const int low = resting < widest ? resting : widest;
  const int high = resting < widest ? widest : resting;
  return size < low ? low : (size > high ? high : size);
}

/// Re-cutting the window region every 16ms frame is what made the hover
/// stutter. It only has to happen when a pixel actually changed.
inline bool NeedsRegionUpdate(int old_w, int old_h, int new_w, int new_h) {
  return old_w != new_w || old_h != new_h;
}

/// Hit-testing has to use the width the widget was painted at: the client
/// rectangle. During a resize frame the requested width can be one frame ahead
/// of it, and a hit test against the wrong width lands on the wrong control.
inline int HitTestWidth(int client_width, int layout_width) {
  return client_width > 0 ? client_width : layout_width;
}


// ---------------------------------------------------------------------------
// Dragging the widget by hand.
//
// Windows' own caption drag (HTCAPTION) only moves a window's outline when the
// system setting that draws window contents while dragging is off, so the
// widget vanished into a wireframe rectangle for the length of the drag. The
// widget moves itself now, from the cursor position, which looks the same
// whatever that setting says. These are the decisions that drag makes every
// frame.
// ---------------------------------------------------------------------------

/// How far the pointer may wander before a press counts as a drag and not as a
/// click on the widget.
constexpr int kDragThresholdPx = 3;

/// Where the press started: the pointer, and the window it was over.
struct DragOrigin {
  int cursor_x = 0;
  int cursor_y = 0;
  int window_left = 0;
  int window_top = 0;
};

/// Whether the pointer has moved far enough that this is a drag. A press that
/// never crosses it is still a click on whatever is under it.
inline bool IsDragMotion(const DragOrigin& origin, int cursor_x, int cursor_y,
                         int threshold = kDragThresholdPx) {
  const int dx = cursor_x - origin.cursor_x;
  const int dy = cursor_y - origin.cursor_y;
  const int ax = dx < 0 ? -dx : dx;
  const int ay = dy < 0 ? -dy : dy;
  return ax > threshold || ay > threshold;
}

/// The window's top-left corner while it is being dragged: the corner it
/// started at, plus the distance the pointer has travelled since.
inline void DraggedWindowCorner(const DragOrigin& origin, int cursor_x,
                                int cursor_y, int* left, int* top) {
  if (left != nullptr) *left = origin.window_left + (cursor_x - origin.cursor_x);
  if (top != nullptr) *top = origin.window_top + (cursor_y - origin.cursor_y);
}

/// The anchor the grow/shrink animation resizes around: the widget's right edge
/// and top edge after the drag ended. Taken from the window that was actually
/// left on screen, so the next hover grows from where the widget now is.
inline void AnchorAfterDrag(int window_left, int window_top, int window_width,
                            int* anchor_right, int* anchor_top) {
  if (anchor_right != nullptr) *anchor_right = window_left + window_width;
  if (anchor_top != nullptr) *anchor_top = window_top;
}


// ---------------------------------------------------------------------------
// When the widget opens and closes as the pointer crosses it.
//
// The compact square used to start growing the moment the pointer touched it,
// so sweeping the cursor across the screen past the widget opened it by
// accident, and pressing on it to drag it open. The decision is taken here,
// from the pointer, the button and the clock, so the timing can be checked
// without a mouse.
// ---------------------------------------------------------------------------

/// How long the pointer has to rest on the widget before it opens.
constexpr int kHoverEnterDelayMs = 450;

/// How long the grown widget waits before it closes again, so a pointer on the
/// edge cannot make it flap.
constexpr int kHoverExitDelayMs = 320;

enum class HoverAction {
  /// Nothing happens this tick.
  kNone,
  /// The pointer has rested long enough: grow.
  kGrow,
  /// The pointer has been away long enough: shrink.
  kShrink,
};

/// Everything the hover timer knows when it ticks.
struct HoverInput {
  bool inside = false;          // the pointer is over the widget
  bool dragging = false;        // the widget is being dragged
  bool left_button_down = false;
  bool animating = false;       // an animation is already running
  double grow = 0.0;            // 1.0 is fully open
  unsigned long long now_ms = 0;
  unsigned long long enter_tick = 0;  // 0 means not waiting to open
  unsigned long long exit_tick = 0;   // 0 means the pointer has not left
};

/// What the timer should do, and the two timestamps it should carry forward.
struct HoverDecision {
  HoverAction action = HoverAction::kNone;
  unsigned long long enter_tick = 0;
  unsigned long long exit_tick = 0;
};

inline HoverDecision DecideHover(const HoverInput& in) {
  HoverDecision out;
  out.enter_tick = in.enter_tick;
  out.exit_tick = in.exit_tick;

  // A drag owns the size: nothing may resize the widget under the pointer.
  if (in.dragging) return out;

  if (in.inside) {
    out.exit_tick = 0;
    if (in.grow >= 1.0 || in.animating) return out;
    // A held button means the user is pressing, not resting.
    if (in.left_button_down) {
      out.enter_tick = 0;
      return out;
    }
    if (out.enter_tick == 0) {
      out.enter_tick = in.now_ms;
      return out;
    }
    if (in.now_ms - out.enter_tick < static_cast<unsigned long long>(
                                       kHoverEnterDelayMs)) {
      return out;
    }
    out.action = HoverAction::kGrow;
    return out;
  }

  // Outside: waiting to open is over, and closing waits its own delay.
  out.enter_tick = 0;
  if (out.exit_tick == 0) {
    out.exit_tick = in.now_ms;
    return out;
  }
  if (in.now_ms - out.exit_tick <
      static_cast<unsigned long long>(kHoverExitDelayMs)) {
    return out;
  }
  out.action = HoverAction::kShrink;
  return out;
}


/// Where an animation is heading.
inline double HoverTargetGrow(HoverAction action) {
  return action == HoverAction::kGrow ? 1.0 : 0.0;
}

/// What one tick of the hover timer actually does, worked out from the decision
/// and the state it was taken in.
///
/// This exists because of a real regression: the tick used to return as soon as
/// the decision was that there was nothing to do, which is exactly what
/// DecideHover answers while an animation is running. The grow therefore took
/// one step, froze, and left the animating flag set for ever, so the widget
/// never opened and, being still compact, never dragged either. A tick that is
/// already animating must always advance the animation, whatever the pointer
/// decided.
struct HoverTick {
  bool start_animation = false;
  bool step_animation = false;
  bool kill_timer = false;
};

inline HoverTick PlanHoverTick(const HoverInput& in,
                               const HoverDecision& decision) {
  HoverTick out;
  if (decision.action != HoverAction::kNone && !in.animating &&
      in.grow != HoverTargetGrow(decision.action)) {
    out.start_animation = true;
  }
  // The animation runs whether this tick started it or found it running.
  out.step_animation = in.animating || out.start_animation;
  out.kill_timer = !in.inside && !out.step_animation && in.grow <= 0.0;
  return out;
}


// ---------------------------------------------------------------------------
// What a press on the widget means.
//
// The compact square is both a button and the only handle the widget has when
// it is not open: pressing it has to be able to start a drag, and a press that
// never moves still has to be the tap that opens the dashboard. The same holds
// while the widget is on its way open. Which of the two a gesture was is
// decided on release, from the movement threshold, not on the press.
// ---------------------------------------------------------------------------

enum class PressTarget {
  /// One of the widget's own buttons: boost, expand, hide.
  kButton,
  /// The compact square, or the widget while it is still opening.
  kCompact,
  /// The body of the open bar.
  kBody,
};

inline PressTarget ClassifyPress(bool on_button, bool compact) {
  if (on_button) return PressTarget::kButton;
  return compact ? PressTarget::kCompact : PressTarget::kBody;
}

/// A press that is not on a button always starts a potential drag, the compact
/// square included: that is how the widget can be moved without waiting for it
/// to open first.
inline bool PressStartsDrag(PressTarget target) {
  return target != PressTarget::kButton;
}

/// A press that never moved is a tap. On the compact square that tap is the one
/// that opens the dashboard; a drag never is.
inline bool ReleaseOpensDashboard(PressTarget target, bool moved) {
  return target == PressTarget::kCompact && !moved;
}

}  // namespace overlay

#endif  // RUNNER_OVERLAY_COMPOSITOR_H_
