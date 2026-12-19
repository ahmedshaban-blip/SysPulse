#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <string>
#include <vector>

#include "flutter_window.h"
#include "overlay_compositor.h"
#include "utils.h"

namespace {

constexpr wchar_t kSingleInstanceMutexName[] =
    L"Local\\QuvloxSysPulseSingleInstanceMutex";
constexpr wchar_t kMainWindowTitle[] = L"SysPulse";

constexpr wchar_t kMailboxClassName[] = L"QuvloxSysPulseMailboxClass";
constexpr wchar_t kMailboxWindowTitle[] = L"QuvloxSysPulseMailbox";
constexpr wchar_t kTelemetryBufferTitle[] = L"QuvloxSysPulseTelemetryBuf";
constexpr wchar_t kToastBufferTitle[] = L"QuvloxSysPulseToastBuf";

constexpr wchar_t kOverlayClassName[] = L"QuvloxSysPulseOverlayHUDClass";
constexpr wchar_t kOverlayWindowTitle[] = L"QuvloxSysPulseOverlayHUD";

constexpr wchar_t kPopupClassName[] = L"QuvloxSysPulseTrayPopupClass";
constexpr wchar_t kPopupWindowTitle[] = L"QuvloxSysPulseTrayPopup";

constexpr UINT kMsgUpdateTelemetry = WM_APP + 1;
constexpr UINT kMsgShowOverlay = WM_APP + 2;
constexpr UINT kMsgHideOverlay = WM_APP + 3;
constexpr UINT kMsgShowToast = WM_APP + 4;
constexpr UINT kMsgToggleTrayPopup = WM_APP + 5;
constexpr UINT kMsgHideTrayPopup = WM_APP + 6;
constexpr UINT kMsgRestoreMain = WM_APP + 7;
constexpr UINT kMsgHideMain = WM_APP + 8;
constexpr UINT kMsgClearMailbox = WM_APP + 9;

constexpr UINT_PTR kTimerOverlayTopmost = 1;
constexpr UINT_PTR kTimerOverlayToast = 2;

constexpr int kOverlayCompactW = 252;
constexpr int kOverlayCompactH = 72;
constexpr int kOverlayExpandedW = 268;
constexpr int kOverlayExpandedH = 186;

// Resting state of the floating widget: a 72x72 glass square that grows into
// the 252x72 bar while the pointer is over it and shrinks back when it leaves.
constexpr int kOverlaySquareW = 96;
constexpr int kOverlaySquareH = 96;
constexpr UINT_PTR kTimerOverlayHover = 3;
constexpr int kOverlayFrameMs = 16;          // one animation frame
constexpr double kOverlayAnimMs = 220.0;     // grow and shrink, same duration
constexpr ULONGLONG kOverlayHoverExitDelayMs = 320;
constexpr int kOverlayRadius = 20;  // square and wide bar, both states

constexpr int kPopupW = 360;
constexpr int kPopupH = 480;

struct Palette {
  COLORREF background;
  COLORREF surface;
  COLORREF surface_subtle;
  COLORREF border_subtle;
  COLORREF primary;
  COLORREF on_primary;
  COLORREF accent;
  COLORREF on_accent;
  COLORREF text_primary;
  COLORREF text_secondary;
  COLORREF success;
  COLORREF success_subtle;
};

constexpr COLORREF RgbHex(int hex) {
  return RGB((hex >> 16) & 0xFF, (hex >> 8) & 0xFF, hex & 0xFF);
}

// His palette: teal for RAM, mint for CPU.
constexpr COLORREF kOverlayRamColor = RgbHex(0x2DD4BF);
constexpr COLORREF kOverlayCpuColor = RgbHex(0x86EFAC);
constexpr COLORREF kOverlayTrack = RgbHex(0x475569);

// Quvlox Core Telemetry (Palette 01)
constexpr Palette kDarkPalette = {
    RgbHex(0x081217),  // background
    RgbHex(0x0F1E26),  // surface
    RgbHex(0x142630),  // surface_subtle
    RgbHex(0x1E3540),  // border_subtle
    RgbHex(0x16A37F),  // primary
    RgbHex(0x081217),  // on_primary
    RgbHex(0xF07156),  // accent
    RgbHex(0x081217),  // on_accent
    RgbHex(0xF1F5F9),  // text_primary
    RgbHex(0x94A3B8),  // text_secondary
    RgbHex(0x22C55E),  // success
    RgbHex(0x143326),  // success_subtle
};

constexpr Palette kLightPalette = {
    RgbHex(0xF8FAFC),  // background
    RgbHex(0xE6F4F1),  // surface
    RgbHex(0xFFFFFF),  // surface_subtle
    RgbHex(0xD1E5E0),  // border_subtle
    RgbHex(0x0F4C5C),  // primary
    RgbHex(0xFFFFFF),  // on_primary
    RgbHex(0xE85D3F),  // accent
    RgbHex(0xFFFFFF),  // on_accent
    RgbHex(0x0F172A),  // text_primary
    RgbHex(0x475569),  // text_secondary
    RgbHex(0x15803D),  // success
    RgbHex(0xDCFCE7),  // success_subtle
};

struct TopAppEntry {
  std::wstring display_name;
  std::wstring exe_name;
  double ram_mb = 0.0;
  int instance_count = 1;
  std::wstring pids_csv;
};

struct TelemetryState {
  bool is_dark = true;
  double cpu_percent = 0.0;
  double ram_percent = 0.0;
  double ram_used_gb = 0.0;
  double ram_total_gb = 0.0;
  double c_free_gb = 0.0;
  std::vector<TopAppEntry> top_apps;
  bool overlay_expanded = false;
  bool overlay_positioned = false;
  double overlay_grow = 0.0;
  double overlay_anim_from = 0.0;
  double overlay_anim_to = 0.0;
  ULONGLONG overlay_anim_start_tick = 0;
  bool overlay_anim_active = false;
  ULONGLONG overlay_hover_exit_tick = 0;
  bool overlay_acrylic = false;
  int overlay_anchor_right = 0;
  int overlay_anchor_top = 0;
  bool is_purging = false;
  std::wstring toast_text;
  ULONGLONG popup_shown_tick = 0;
};

HWND g_main_hwnd = nullptr;
HWND g_mailbox_hwnd = nullptr;
HWND g_telemetry_hwnd = nullptr;
HWND g_toast_hwnd = nullptr;
HWND g_overlay_hwnd = nullptr;
HWND g_popup_hwnd = nullptr;
TelemetryState g_state;
std::wstring g_pending_actions;

std::wstring ReadWindowTextWide(HWND hwnd) {
  if (hwnd == nullptr || !::IsWindow(hwnd)) return L"";
  const int len = ::GetWindowTextLengthW(hwnd);
  if (len <= 0) return L"";
  std::wstring out(static_cast<size_t>(len) + 1, L'\0');
  const int copied = ::GetWindowTextW(hwnd, out.data(), len + 1);
  if (copied <= 0) return L"";
  out.resize(static_cast<size_t>(copied));
  return out;
}

std::vector<std::wstring> SplitWide(const std::wstring& str, wchar_t delim) {
  std::vector<std::wstring> parts;
  size_t start = 0;
  while (start <= str.size()) {
    const size_t pos = str.find(delim, start);
    if (pos == std::wstring::npos) {
      parts.push_back(str.substr(start));
      break;
    }
    parts.push_back(str.substr(start, pos - start));
    start = pos + 1;
  }
  return parts;
}

double ParseDoubleSafe(const std::wstring& s) {
  try {
    return std::stod(s);
  } catch (...) {
    return 0.0;
  }
}

int ParseIntSafe(const std::wstring& s) {
  try {
    return std::stoi(s);
  } catch (...) {
    return 0;
  }
}

void PushActionToDart(const std::wstring& action_line) {
  if (!g_pending_actions.empty()) {
    g_pending_actions += L"\n";
  }
  g_pending_actions += action_line;
  if (g_mailbox_hwnd != nullptr) {
    ::SetWindowTextW(g_mailbox_hwnd, g_pending_actions.c_str());
  }
}

HWND ResolveMainHwnd() {
  if (g_main_hwnd != nullptr && ::IsWindow(g_main_hwnd)) {
    return g_main_hwnd;
  }
  HWND found = ::FindWindowW(L"FLUTTER_RUNNER_WIN32_WINDOW", kMainWindowTitle);
  if (found == nullptr) {
    found = ::FindWindowW(nullptr, kMainWindowTitle);
  }
  if (found != nullptr) {
    g_main_hwnd = found;
  }
  return g_main_hwnd;
}

void HideMainWindowNative() {
  HWND target = ResolveMainHwnd();
  if (target != nullptr) {
    ::ShowWindow(target, SW_HIDE);
  }
}

void RestoreMainWindowNative() {
  HWND target = ResolveMainHwnd();
  if (target != nullptr) {
    ::ShowWindow(target, SW_SHOW);
    if (::IsIconic(target)) {
      ::ShowWindow(target, SW_RESTORE);
    }
    ::SetForegroundWindow(target);
  }
}

RECT GetActiveMonitorWorkArea(bool prefer_cursor) {
  HMONITOR monitor = nullptr;
  if (prefer_cursor) {
    POINT pt = {};
    if (::GetCursorPos(&pt)) {
      monitor = ::MonitorFromPoint(pt, MONITOR_DEFAULTTONEAREST);
    }
  } else {
    HWND main_h = ResolveMainHwnd();
    if (main_h != nullptr) {
      monitor = ::MonitorFromWindow(main_h, MONITOR_DEFAULTTONEAREST);
    }
  }
  if (monitor != nullptr) {
    MONITORINFO mi = {};
    mi.cbSize = sizeof(MONITORINFO);
    if (::GetMonitorInfoW(monitor, &mi)) {
      return mi.rcWork;
    }
  }
  RECT work = {0, 0, 1920, 1080};
  ::SystemParametersInfoW(SPI_GETWORKAREA, 0, &work, 0);
  return work;
}

void ApplyRoundedRegion(HWND hwnd, int w, int h, int radius) {
  HRGN rgn = ::CreateRoundRectRgn(0, 0, w + 1, h + 1, radius, radius);
  if (rgn != nullptr) {
    if (::SetWindowRgn(hwnd, rgn, TRUE) == 0) {
      ::DeleteObject(rgn);
    }
  }
}

void DrawRoundRectBox(HDC dc, int l, int t, int r, int b, int radius,
                      COLORREF fill, COLORREF border) {
  HBRUSH brush = ::CreateSolidBrush(fill);
  HPEN pen = ::CreatePen(PS_SOLID, 1, border);
  HGDIOBJ old_brush = ::SelectObject(dc, brush);
  HGDIOBJ old_pen = ::SelectObject(dc, pen);
  ::RoundRect(dc, l, t, r, b, radius, radius);
  ::SelectObject(dc, old_brush);
  ::SelectObject(dc, old_pen);
  ::DeleteObject(brush);
  ::DeleteObject(pen);
}

// ---------------------------------------------------------------------------
// Floating widget palette, text masks and frame
// ---------------------------------------------------------------------------

// The floating widget is light glass in both states, whatever theme the
// dashboard is in, so the resting square and the wide bar never flip colour as
// it grows. These are the colours he settled on, with their alpha carried as
// real coverage and composited by overlay::Frame.
overlay::HudPalette OverlayAcrylicPalette() {
  overlay::HudPalette palette;
  palette.glass = {0x0B, 0x12, 0x20, 140};   // dark glass at 55%
  palette.border = {255, 255, 255, 115};     // 45% white hairline
  palette.highlight = {255, 255, 255, 89};   // 35% highlight along the top
  palette.inner_edge = {0, 0, 0, 115};       // 1px dark inner edge
  palette.track = {0x47, 0x55, 0x69, 255};   // #475569, opaque
  palette.ram = {0x2D, 0xD4, 0xBF, 255};     // #2DD4BF, opaque
  palette.cpu = {0x86, 0xEF, 0xAC, 255};     // #86EFAC, opaque
  palette.value = {255, 255, 255, 255};      // plain white values
  palette.label = {0xD1, 0xD5, 0xDB, 255};   // #D1D5DB labels
  palette.on_accent = {255, 255, 255, 255};
  palette.chip = {255, 255, 255, 26};
  palette.chip_border = {255, 255, 255, 51};
  return palette;
}

// When Windows refuses the acrylic attribute the window stays opaque, so the
// widget paints the solid light surface it had before and uses dark text: white
// text on an opaque white panel has nothing behind it to be read against.
overlay::HudPalette OverlayOpaquePalette() {
  overlay::HudPalette palette;
  palette.glass = {0x0B, 0x12, 0x20, 255};
  palette.border = {0x3A, 0x44, 0x55, 255};
  palette.highlight = {255, 255, 255, 0};
  palette.inner_edge = {0, 0, 0, 0};
  palette.track = {0x47, 0x55, 0x69, 255};
  palette.ram = {0x2D, 0xD4, 0xBF, 255};
  palette.cpu = {0x86, 0xEF, 0xAC, 255};
  palette.value = {255, 255, 255, 255};
  palette.label = {0xD1, 0xD5, 0xDB, 255};
  palette.chip = {255, 255, 255, 26};
  palette.chip_border = {255, 255, 255, 51};
  return palette;
}

// ---------------------------------------------------------------------------
// Backdrop for the floating widget (DWM blur behind a rounded region)
// ---------------------------------------------------------------------------

// DWM_BLURBEHIND, declared here so the runner does not have to link dwmapi.
struct DwmBlurBehindNative {
  unsigned long flags;
  BOOL enable;
  HRGN blur_region;
  BOOL transition_on_maximized;
};

constexpr unsigned long kDwmBbEnable = 0x1;
constexpr unsigned long kDwmBbBlurRegion = 0x2;

// The blur has to follow the widget's rounded shape. The acrylic accent
// (SetWindowCompositionAttribute) paints its blur and tint across the window's
// whole rectangle and a window region does not clip it, which is the
// rectangular patch that showed around the square on his desktop. A blur region
// does clip it, so the backdrop exists only inside the rounded glass and there
// is nothing rectangular left to see. Per-pixel alpha comes with the same call.
bool ApplyOverlayBackdrop(HWND hwnd, int w, int h) {
  if (hwnd == nullptr || w <= 0 || h <= 0) return false;
  HMODULE dwmapi = ::LoadLibraryW(L"dwmapi.dll");
  if (dwmapi == nullptr) return false;
  using DwmEnableBlurBehindWindowFn =
      HRESULT(WINAPI*)(HWND, const DwmBlurBehindNative*);
  auto enable = reinterpret_cast<DwmEnableBlurBehindWindowFn>(
      ::GetProcAddress(dwmapi, "DwmEnableBlurBehindWindow"));
  bool applied = false;
  if (enable != nullptr) {
    HRGN region = ::CreateRoundRectRgn(0, 0, w + 1, h + 1, kOverlayRadius,
                                       kOverlayRadius);
    DwmBlurBehindNative blur = {};
    blur.flags = kDwmBbEnable | kDwmBbBlurRegion;
    blur.enable = TRUE;
    blur.blur_region = region;
    applied = SUCCEEDED(enable(hwnd, &blur));
    if (region != nullptr) ::DeleteObject(region);
  }
  ::FreeLibrary(dwmapi);
  return applied;
}

HFONT CreateUiFont(const wchar_t* face, int height_px, int weight,
                   BYTE quality = CLEARTYPE_QUALITY) {
  return ::CreateFontW(-height_px, 0, 0, 0, weight, FALSE, FALSE, FALSE,
                       DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS,
                       quality, DEFAULT_PITCH | FF_DONTCARE, face);
}

void DrawStyledText(HDC dc, const std::wstring& text, int l, int t, int r,
                    int b, HFONT font, COLORREF color, UINT flags) {
  HGDIOBJ old_font = ::SelectObject(dc, font);
  ::SetTextColor(dc, color);
  RECT rc = {l, t, r, b};
  ::DrawTextW(dc, text.c_str(), -1, &rc, flags);
  ::SelectObject(dc, old_font);
}

// GDI writes colour without alpha, so glyphs cannot be painted straight into
// the widget's premultiplied frame. They are drawn white on black into this
// bitmap instead, and each pixel's brightness becomes the glyph's coverage.
class TextMaskCanvas {
 public:
  TextMaskCanvas(int width, int height)
      : width_(width), height_(height) {
    BITMAPINFO info = {};
    info.bmiHeader.biSize = sizeof(BITMAPINFOHEADER);
    info.bmiHeader.biWidth = width;
    info.bmiHeader.biHeight = -height;  // top-down, like the frame
    info.bmiHeader.biPlanes = 1;
    info.bmiHeader.biBitCount = 32;
    info.bmiHeader.biCompression = BI_RGB;
    HDC screen = ::GetDC(nullptr);
    dc_ = ::CreateCompatibleDC(screen);
    bitmap_ = ::CreateDIBSection(screen, &info, DIB_RGB_COLORS,
                                 reinterpret_cast<void**>(&bits_), nullptr, 0);
    ::ReleaseDC(nullptr, screen);
    if (dc_ != nullptr && bitmap_ != nullptr) {
      previous_ = ::SelectObject(dc_, bitmap_);
      ::SetBkMode(dc_, TRANSPARENT);
      ::SetTextColor(dc_, RGB(255, 255, 255));
    }
    Clear();
  }

  ~TextMaskCanvas() {
    if (dc_ != nullptr) {
      if (previous_ != nullptr) ::SelectObject(dc_, previous_);
      ::DeleteDC(dc_);
    }
    if (bitmap_ != nullptr) ::DeleteObject(bitmap_);
  }

  HDC dc() const { return dc_; }

  void Clear() {
    if (bits_ != nullptr) {
      std::memset(bits_, 0, static_cast<size_t>(width_) * height_ * 4);
    }
  }

  // One byte of coverage per pixel: how much of the glyph covers it.
  std::vector<std::uint8_t> Coverage() const {
    std::vector<std::uint8_t> coverage(
        static_cast<size_t>(width_) * static_cast<size_t>(height_), 0);
    if (bits_ == nullptr) return coverage;
    for (int y = 0; y < height_; ++y) {
      for (int x = 0; x < width_; ++x) {
        const std::uint8_t* p = &bits_[(static_cast<size_t>(y) * width_ + x) * 4];
        coverage[static_cast<size_t>(y) * width_ + x] =
            std::max(p[0], std::max(p[1], p[2]));
      }
    }
    return coverage;
  }

 private:
  int width_;
  int height_;
  HDC dc_ = nullptr;
  HBITMAP bitmap_ = nullptr;
  HGDIOBJ previous_ = nullptr;
  std::uint8_t* bits_ = nullptr;
};

struct OverlayTextRun {
  std::wstring text;
  RECT box;    // left/right are the alignment edges, top is the text's top edge
  HFONT font;
  UINT align;  // DT_LEFT, DT_RIGHT or DT_CENTER
  overlay::Color colour;
};

// Draws one run into a coverage mask. The draw rect is sized from the text the
// font actually produces, not from a guessed box, so a glyph can never be
// clipped by a rect that turned out too small - which is what cut "RAM" and
// "CPU" down to "DAM" and "CDII".
void DrawRunToMask(HDC dc, const OverlayTextRun& run) {
  SIZE extent = {0, 0};
  HGDIOBJ old_font = ::SelectObject(dc, run.font);
  ::GetTextExtentPoint32W(dc, run.text.c_str(),
                          static_cast<int>(run.text.size()), &extent);
  ::SelectObject(dc, old_font);
  int x = run.box.left;
  if (run.align == DT_RIGHT) {
    x = run.box.right - extent.cx;
  } else if (run.align == DT_CENTER) {
    x = run.box.left + (run.box.right - run.box.left - extent.cx) / 2;
  }
  const int y = run.box.top;
  DrawStyledText(dc, run.text, x, y, x + extent.cx + 2, y + extent.cy + 2,
                 run.font, RGB(255, 255, 255),
                 DT_LEFT | DT_TOP | DT_SINGLELINE | DT_NOPREFIX);
}

bool SameColour(const overlay::Color& a, const overlay::Color& b) {
  return a.r == b.r && a.g == b.g && a.b == b.b && a.a == b.a;
}

std::wstring FormatFixed1(double value) {
  wchar_t buf[64];
  swprintf_s(buf, L"%.1f", value);
  return std::wstring(buf);
}

std::wstring FormatFixed0(double value) {
  wchar_t buf[64];
  swprintf_s(buf, L"%.0f", value);
  return std::wstring(buf);
}

// ---------------------------------------------------------------------------
// Mode C: Always-on-Top Floating Screen Widget (Native Win32 HUD)
// ---------------------------------------------------------------------------

// Same curve in both directions, so opening and closing read as one motion.
double EaseInOutCubic(double t) {
  t = std::clamp(t, 0.0, 1.0);
  return t < 0.5 ? 4.0 * t * t * t : 1.0 - std::pow(-2.0 * t + 2.0, 3.0) / 2.0;
}

double OverlayGrow() {
  return g_state.overlay_expanded
             ? 1.0
             : std::clamp(g_state.overlay_grow, 0.0, 1.0);
}

int OverlayWidth() {
  if (g_state.overlay_expanded) return kOverlayExpandedW;
  const double grow = OverlayGrow();
  return kOverlaySquareW + static_cast<int>(std::lround(
                              (kOverlayCompactW - kOverlaySquareW) * grow));
}

int OverlayHeight() {
  if (g_state.overlay_expanded) return kOverlayExpandedH;
  const double grow = OverlayGrow();
  return kOverlaySquareH + static_cast<int>(std::lround(
                              (kOverlayCompactH - kOverlaySquareH) * grow));
}

// Grows and shrinks around the widget's right edge so it never runs off the
// right of the work area while the pointer is on it.
void ResizeOverlayAnchored(HWND hwnd) {
  RECT rc;
  if (::GetWindowRect(hwnd, &rc) == 0) return;
  const int right =
      g_state.overlay_anchor_right > 0 ? g_state.overlay_anchor_right : rc.right;
  const int top =
      g_state.overlay_anchor_top != 0 ? g_state.overlay_anchor_top : rc.top;
  const int nw = OverlayWidth();
  const int nh = OverlayHeight();
  if (nw == rc.right - rc.left && nh == rc.bottom - rc.top && right == rc.right &&
      top == rc.top) {
    return;
  }
  ::SetWindowPos(hwnd, nullptr, right - nw, top, nw, nh,
                 SWP_NOZORDER | SWP_NOACTIVATE | SWP_NOOWNERZORDER);
  ApplyRoundedRegion(hwnd, nw, nh, kOverlayRadius);
  if (!g_state.overlay_anim_active) {
    ApplyOverlayBackdrop(hwnd, nw, nh);
  }
  ::InvalidateRect(hwnd, nullptr, FALSE);
}

// Lays out the widget: glass, chrome, bars, chips and the text runs that go on
// top of them. Text is collected rather than drawn because glyphs have to be
// rasterised into a coverage mask first.
void BuildOverlayFrame(overlay::Frame& frame,
                       const overlay::HudPalette& palette,
                       std::vector<OverlayTextRun>* runs, bool square, int w,
                       int h) {
  (void)h;
  const float radius = static_cast<float>(kOverlayRadius);
  overlay::PaintGlass(frame, radius, palette);
  overlay::PaintChrome(frame, radius, palette);

  auto add_text = [&](const std::wstring& text, int left, int right, int top,
                      HFONT font, UINT align, overlay::Color colour) {
    OverlayTextRun run;
    run.text = text;
    run.box = RECT{left, top, right, top};
    run.font = font;
    run.align = align;
    run.colour = colour;
    runs->push_back(run);
  };

  if (square) {
    // One line per metric: label on the left, percentage on the right, the bar
    // underneath. Both use the same font so their baselines line up.
    HFONT row_font = CreateUiFont(L"Consolas", overlay::CompactGeometry::kTextPx,
                                  FW_BOLD, ANTIALIASED_QUALITY);
    const int pad = overlay::CompactGeometry::kPad;
    auto row = [&](const wchar_t* label, double pct, int text_top, int bar_top,
                   overlay::Color bar_colour) {
      const double clamped = std::clamp(pct, 0.0, 100.0);
      add_text(label, pad, w - pad, text_top, row_font, DT_LEFT, palette.label);
      add_text(FormatFixed0(clamped) + L"%", pad, w - pad, text_top, row_font,
               DT_RIGHT, palette.value);
      overlay::PaintBar(frame, static_cast<float>(pad),
                        static_cast<float>(bar_top),
                        static_cast<float>(w - pad),
                        static_cast<float>(bar_top +
                                           overlay::CompactGeometry::kBarHeight),
                        clamped, bar_colour, palette.track);
    };
    row(L"RAM", g_state.ram_percent, overlay::CompactGeometry::kRow1TextTop,
        overlay::CompactGeometry::kRow1BarTop, palette.ram);
    row(L"CPU", g_state.cpu_percent, overlay::CompactGeometry::kRow2TextTop,
        overlay::CompactGeometry::kRow2BarTop, palette.cpu);
    ::DeleteObject(row_font);
    return;
  }

  HFONT mono_bold = CreateUiFont(L"Consolas", 13, FW_BOLD, ANTIALIASED_QUALITY);
  HFONT mono_small = CreateUiFont(L"Consolas", 11, FW_SEMIBOLD, ANTIALIASED_QUALITY);
  HFONT ui_font = CreateUiFont(L"Segoe UI", 12, FW_SEMIBOLD, ANTIALIASED_QUALITY);
  HFONT boost_font =
      CreateUiFont(L"Segoe UI Symbol", 15, FW_BOLD, ANTIALIASED_QUALITY);

  const int left_end = w - 78;
  if (!g_state.toast_text.empty()) {
    frame.FillRoundRect(12.0f, 18.0f, static_cast<float>(left_end), 54.0f,
                        10.0f, palette.chip);
    frame.StrokeRoundRect(12.0f, 18.0f, static_cast<float>(left_end), 54.0f,
                          10.0f, 1.0f, palette.chip_border);
    add_text(g_state.toast_text, 14, left_end - 2, 27, mono_bold, DT_CENTER,
             palette.value);
  } else {
    auto draw_bar = [&](const wchar_t* label, double pct, int top_y,
                        overlay::Color bar_colour) {
      const double clamped = std::clamp(pct, 0.0, 100.0);
      add_text(label, 12, 44, top_y, mono_bold, DT_LEFT, palette.label);
      overlay::PaintBar(frame, 46.0f, static_cast<float>(top_y + 6),
                        static_cast<float>(left_end - 38),
                        static_cast<float>(top_y + 13), clamped, bar_colour,
                        palette.track);
      add_text(FormatFixed0(clamped) + L"%", left_end - 36, left_end, top_y,
               mono_bold, DT_RIGHT, palette.value);
    };
    draw_bar(L"RAM", g_state.ram_percent, 18, palette.ram);
    draw_bar(L"CPU", g_state.cpu_percent, 44, palette.cpu);
  }

  // Boost / Clean RAM button
  const int boost_l = w - 70;
  const int boost_r = w - 34;
  frame.FillRoundRect(static_cast<float>(boost_l), 18.0f,
                      static_cast<float>(boost_r), 54.0f, 10.0f,
                      g_state.is_purging ? palette.chip : palette.ram);
  add_text(L"\u26A1", boost_l, boost_r, 27, boost_font, DT_CENTER,
           g_state.is_purging ? palette.label : palette.on_accent);

  // Expand / Collapse button
  add_text(g_state.overlay_expanded ? L"\u25B2" : L"\u25BC", w - 30, w - 8, 27,
           mono_small, DT_CENTER, palette.label);

  if (g_state.overlay_expanded) {
    frame.FillRect(12.0f, 72.0f, static_cast<float>(w - 12), 73.0f,
                   palette.chip_border);

    add_text(L"C: FREE " + FormatFixed1(g_state.c_free_gb) + L" GB", 12, w - 92,
             83, mono_small, DT_LEFT, palette.label);

    // Hide overlay button ("Hide")
    frame.FillRoundRect(static_cast<float>(w - 58), 79.0f,
                        static_cast<float>(w - 12), 99.0f, 6.0f, palette.chip);
    frame.StrokeRoundRect(static_cast<float>(w - 58), 79.0f,
                          static_cast<float>(w - 12), 99.0f, 6.0f, 1.0f,
                          palette.chip_border);
    add_text(L"Hide", w - 58, w - 12, 83, mono_small, DT_CENTER, palette.label);

    int row_y = 106;
    const size_t max_rows = std::min<size_t>(2, g_state.top_apps.size());
    for (size_t i = 0; i < max_rows; ++i) {
      const auto& app = g_state.top_apps[i];
      frame.FillRoundRect(12.0f, static_cast<float>(row_y),
                          static_cast<float>(w - 12),
                          static_cast<float>(row_y + 28), 8.0f, palette.chip);
      frame.StrokeRoundRect(12.0f, static_cast<float>(row_y),
                            static_cast<float>(w - 12),
                            static_cast<float>(row_y + 28), 8.0f, 1.0f,
                            palette.chip_border);
      add_text(app.display_name, 20, w - 82, row_y + 7, ui_font, DT_LEFT,
               palette.value);
      add_text(FormatFixed0(app.ram_mb) + L" MB", w - 80, w - 18, row_y + 7,
               mono_small, DT_RIGHT, palette.label);
      row_y += 34;
    }
  }

  ::DeleteObject(mono_bold);
  ::DeleteObject(mono_small);
  ::DeleteObject(ui_font);
  ::DeleteObject(boost_font);
}

bool PointInRectCoords(int x, int y, int l, int t, int r, int b) {
  return x >= l && x <= r && y >= t && y <= b;
}

void PaintOverlayHud(HWND hwnd) {
  PAINTSTRUCT ps;
  HDC hdc = ::BeginPaint(hwnd, &ps);
  RECT rc;
  ::GetClientRect(hwnd, &rc);
  const int w = rc.right - rc.left;
  const int h = rc.bottom - rc.top;
  if (w <= 0 || h <= 0) {
    ::EndPaint(hwnd, &ps);
    return;
  }

  const overlay::HudPalette palette =
      g_state.overlay_acrylic ? OverlayAcrylicPalette() : OverlayOpaquePalette();
  const bool square = !g_state.overlay_expanded && OverlayGrow() < 0.5;

  overlay::Frame frame(w, h);
  std::vector<OverlayTextRun> runs;
  BuildOverlayFrame(frame, palette, &runs, square, w, h);

  // Text is drawn once, in its own colour, at full coverage: no shadow, no
  // glow, nothing behind the glyphs. The glass is only the panel behind them.
  std::vector<overlay::Color> drawn;
  for (const auto& run : runs) {
    bool seen = false;
    for (const auto& colour : drawn) {
      if (SameColour(colour, run.colour)) {
        seen = true;
        break;
      }
    }
    if (seen) continue;
    drawn.push_back(run.colour);

    TextMaskCanvas glyph_mask(w, h);
    for (const auto& other : runs) {
      if (!SameColour(other.colour, run.colour)) continue;
      DrawRunToMask(glyph_mask.dc(), other);
    }
    const std::vector<std::uint8_t> coverage = glyph_mask.Coverage();
    frame.BlendMask(0, 0, w, h, run.colour, coverage.data());
  }

  // The frame is premultiplied BGRA, and BitBlt copies all 32 bits of a DIB
  // section into the window surface, alpha included.
  BITMAPINFO info = {};
  info.bmiHeader.biSize = sizeof(BITMAPINFOHEADER);
  info.bmiHeader.biWidth = w;
  info.bmiHeader.biHeight = -h;
  info.bmiHeader.biPlanes = 1;
  info.bmiHeader.biBitCount = 32;
  info.bmiHeader.biCompression = BI_RGB;
  void* bits = nullptr;
  HDC mem_dc = ::CreateCompatibleDC(hdc);
  HBITMAP mem_bmp = ::CreateDIBSection(hdc, &info, DIB_RGB_COLORS, &bits,
                                       nullptr, 0);
  if (mem_bmp != nullptr && bits != nullptr) {
    std::memcpy(bits, frame.bits(),
                static_cast<size_t>(w) * static_cast<size_t>(h) * 4);
    HGDIOBJ old_bmp = ::SelectObject(mem_dc, mem_bmp);
    ::BitBlt(hdc, 0, 0, w, h, mem_dc, 0, 0, SRCCOPY);
    ::SelectObject(mem_dc, old_bmp);
  }
  if (mem_bmp != nullptr) ::DeleteObject(mem_bmp);
  ::DeleteDC(mem_dc);
  ::EndPaint(hwnd, &ps);
}

LRESULT CALLBACK OverlayWndProc(HWND hwnd, UINT msg, WPARAM wparam,
                                LPARAM lparam) {
  switch (msg) {
    case WM_ERASEBKGND:
      return 1;

    case WM_NCHITTEST: {
      POINT pt = {static_cast<short>(LOWORD(lparam)),
                  static_cast<short>(HIWORD(lparam))};
      ::ScreenToClient(hwnd, &pt);
      const int w = OverlayWidth();
      if (OverlayGrow() < 0.5 && !g_state.overlay_expanded) {
        return HTCLIENT;
      }
      if (PointInRectCoords(pt.x, pt.y, w - 70, 16, w - 34, 56) ||
          PointInRectCoords(pt.x, pt.y, w - 30, 16, w - 8, 56) ||
          (g_state.overlay_expanded &&
           PointInRectCoords(pt.x, pt.y, w - 58, 79, w - 12, 99))) {
        return HTCLIENT;
      }
      return HTCAPTION;
    }

    case WM_MOUSEMOVE:
    case WM_NCMOUSEMOVE:
      ::SetTimer(hwnd, kTimerOverlayHover, kOverlayFrameMs, nullptr);
      return 0;

    case WM_EXITSIZEMOVE: {
      RECT moved;
      if (::GetWindowRect(hwnd, &moved) != 0) {
        g_state.overlay_anchor_right = moved.right;
        g_state.overlay_anchor_top = moved.top;
      }
      return 0;
    }

    case WM_LBUTTONUP: {
      const int cx = static_cast<short>(LOWORD(lparam));
      const int cy = static_cast<short>(HIWORD(lparam));
      const int w = OverlayWidth();
      if (OverlayGrow() < 0.5 && !g_state.overlay_expanded) {
        RestoreMainWindowNative();
        PushActionToDart(L"OPEN_DASHBOARD");
        return 0;
      }
      if (PointInRectCoords(cx, cy, w - 70, 16, w - 34, 56)) {
        if (!g_state.is_purging) {
          g_state.is_purging = true;
          g_state.toast_text = L"Purging...";
          ::InvalidateRect(hwnd, nullptr, FALSE);
          PushActionToDart(L"PURGE_RAM");
        }
        return 0;
      }
      if (PointInRectCoords(cx, cy, w - 30, 16, w - 8, 56)) {
        g_state.overlay_expanded = !g_state.overlay_expanded;
        const int nw = OverlayWidth();
        const int nh = OverlayHeight();
        ::SetWindowPos(hwnd, HWND_TOPMOST, 0, 0, nw, nh,
                       SWP_NOMOVE | SWP_NOACTIVATE | SWP_SHOWWINDOW);
        ApplyRoundedRegion(hwnd, nw, nh, kOverlayRadius);
        ApplyOverlayBackdrop(hwnd, nw, nh);
        ::RedrawWindow(hwnd, nullptr, nullptr, RDW_INVALIDATE | RDW_UPDATENOW);
        return 0;
      }
      if (g_state.overlay_expanded &&
          PointInRectCoords(cx, cy, w - 58, 79, w - 12, 99)) {
        ::KillTimer(hwnd, kTimerOverlayTopmost);
        ::ShowWindow(hwnd, SW_HIDE);
        PushActionToDart(L"OVERLAY_HIDDEN");
        return 0;
      }
      return 0;
    }

    case WM_LBUTTONDBLCLK:
    case WM_NCLBUTTONDBLCLK:
      RestoreMainWindowNative();
      PushActionToDart(L"OPEN_DASHBOARD");
      return 0;

    case WM_TIMER:
      if (wparam == kTimerOverlayTopmost) {
        if (::IsWindowVisible(hwnd)) {
          ::SetWindowPos(hwnd, HWND_TOPMOST, 0, 0, 0, 0,
                         SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE |
                             SWP_SHOWWINDOW);
        }
      } else if (wparam == kTimerOverlayToast) {
        ::KillTimer(hwnd, kTimerOverlayToast);
        g_state.is_purging = false;
        g_state.toast_text.clear();
        ::InvalidateRect(hwnd, nullptr, FALSE);
      } else if (wparam == kTimerOverlayHover) {
        if (!::IsWindowVisible(hwnd) || g_state.overlay_expanded) {
          ::KillTimer(hwnd, kTimerOverlayHover);
          return 0;
        }
        POINT cursor;
        RECT frame;
        if (::GetCursorPos(&cursor) == 0 ||
            ::GetWindowRect(hwnd, &frame) == 0) {
          ::KillTimer(hwnd, kTimerOverlayHover);
          return 0;
        }
        const bool inside = cursor.x >= frame.left && cursor.x < frame.right &&
                            cursor.y >= frame.top && cursor.y < frame.bottom;
        // Hold the grown state briefly after the pointer leaves so a cursor
        // sitting on the edge cannot make the widget flap open and shut.
        if (inside) {
          g_state.overlay_hover_exit_tick = 0;
        } else if (g_state.overlay_hover_exit_tick == 0) {
          g_state.overlay_hover_exit_tick = ::GetTickCount64();
        } else if (::GetTickCount64() - g_state.overlay_hover_exit_tick <
                   kOverlayHoverExitDelayMs) {
          return 0;
        }
        const double target = inside ? 1.0 : 0.0;
        if (!g_state.overlay_anim_active && g_state.overlay_grow != target) {
          g_state.overlay_anim_active = true;
          g_state.overlay_anim_from = g_state.overlay_grow;
          g_state.overlay_anim_to = target;
          g_state.overlay_anim_start_tick = ::GetTickCount64();
        }
        if (g_state.overlay_anim_active) {
          const double elapsed = static_cast<double>(
              ::GetTickCount64() - g_state.overlay_anim_start_tick);
          const double progress = std::clamp(elapsed / kOverlayAnimMs, 0.0, 1.0);
          const double next =
              g_state.overlay_anim_from +
              (g_state.overlay_anim_to - g_state.overlay_anim_from) *
                  EaseInOutCubic(progress);
          if (std::fabs(next - g_state.overlay_grow) > 0.0005) {
            g_state.overlay_grow = next;
            ResizeOverlayAnchored(hwnd);
          }
          if (progress >= 1.0) {
            g_state.overlay_anim_active = false;
            g_state.overlay_grow = g_state.overlay_anim_to;
            ResizeOverlayAnchored(hwnd);
          }
        } else if (!inside) {
          ::KillTimer(hwnd, kTimerOverlayHover);
        }
      }
      return 0;

    case WM_PAINT:
      PaintOverlayHud(hwnd);
      return 0;

    case WM_CLOSE:
      ::KillTimer(hwnd, kTimerOverlayTopmost);
      ::ShowWindow(hwnd, SW_HIDE);
      PushActionToDart(L"OVERLAY_HIDDEN");
      return 0;

    default:
      return ::DefWindowProcW(hwnd, msg, wparam, lparam);
  }
}

// ---------------------------------------------------------------------------
// Mode B: System Tray Quick-Action Popup (360x480 Native Win32 Window)
// ---------------------------------------------------------------------------

void PaintTrayPopup(HWND hwnd) {
  PAINTSTRUCT ps;
  HDC hdc = ::BeginPaint(hwnd, &ps);
  RECT rc;
  ::GetClientRect(hwnd, &rc);
  const int w = rc.right - rc.left;
  const int h = rc.bottom - rc.top;
  if (w <= 0 || h <= 0) {
    ::EndPaint(hwnd, &ps);
    return;
  }

  HDC mem_dc = ::CreateCompatibleDC(hdc);
  HBITMAP mem_bmp = ::CreateCompatibleBitmap(hdc, w, h);
  HGDIOBJ old_bmp = ::SelectObject(mem_dc, mem_bmp);

  const Palette& pal = g_state.is_dark ? kDarkPalette : kLightPalette;
  ::SetBkMode(mem_dc, TRANSPARENT);

  DrawRoundRectBox(mem_dc, 0, 0, w, h, 14, pal.background, pal.border_subtle);

  HFONT title_font = CreateUiFont(L"Segoe UI", 16, FW_BOLD);
  HFONT section_font = CreateUiFont(L"Consolas", 11, FW_BOLD);
  HFONT mono_bold = CreateUiFont(L"Consolas", 13, FW_BOLD);
  HFONT mono_small = CreateUiFont(L"Consolas", 11, FW_NORMAL);
  HFONT ui_bold = CreateUiFont(L"Segoe UI", 13, FW_SEMIBOLD);

  DrawStyledText(mem_dc, L"SysPulse Quick Control", 16, 14, w - 64, 38,
                 title_font, pal.text_primary, DT_VCENTER | DT_SINGLELINE);
  DrawStyledText(mem_dc, L"LIVE", w - 60, 14, w - 16, 38, section_font,
                 pal.success, DT_RIGHT | DT_VCENTER | DT_SINGLELINE);

  auto draw_gauge = [&](int x, int card_w, const wchar_t* title, double pct,
                        const std::wstring& detail) {
    const double clamped = std::clamp(pct, 0.0, 100.0);
    const COLORREF bar_col = clamped > 80.0 ? pal.accent : pal.primary;
    DrawRoundRectBox(mem_dc, x, 46, x + card_w, 120, 10, pal.surface,
                     pal.border_subtle);
    DrawStyledText(mem_dc, title, x + 10, 54, x + card_w - 46, 70, section_font,
                   pal.text_secondary, DT_SINGLELINE);
    DrawStyledText(mem_dc, FormatFixed0(clamped) + L"%", x + card_w - 48, 52,
                   x + card_w - 10, 72, mono_bold, pal.text_primary,
                   DT_RIGHT | DT_SINGLELINE);

    const int bar_l = x + 10;
    const int bar_r = x + card_w - 10;
    DrawRoundRectBox(mem_dc, bar_l, 78, bar_r, 86, 4, pal.surface_subtle,
                     pal.border_subtle);
    const int fill_w =
        static_cast<int>(std::round((bar_r - bar_l) * (clamped / 100.0)));
    if (fill_w > 2) {
      DrawRoundRectBox(mem_dc, bar_l, 78, bar_l + fill_w, 86, 4, bar_col,
                       bar_col);
    }

    DrawStyledText(mem_dc, detail, x + 10, 94, x + card_w - 10, 112, mono_small,
                   pal.text_secondary, DT_SINGLELINE | DT_END_ELLIPSIS);
  };

  const int card_w = (w - 42) / 2;
  draw_gauge(16, card_w, L"RAM LOAD", g_state.ram_percent,
             FormatFixed1(g_state.ram_used_gb) + L"/" +
                 FormatFixed1(g_state.ram_total_gb) + L" GB");
  draw_gauge(16 + card_w + 10, card_w, L"CPU LOAD", g_state.cpu_percent,
             L"C: " + FormatFixed1(g_state.c_free_gb) + L" GB Free");

  DrawStyledText(mem_dc, L"TOP RESOURCE-HEAVY APPS", 16, 134, w - 16, 152,
                 section_font, pal.text_secondary, DT_SINGLELINE);

  int row_y = 158;
  const size_t app_count = std::min<size_t>(4, g_state.top_apps.size());
  if (app_count == 0) {
    DrawRoundRectBox(mem_dc, 16, row_y, w - 16, row_y + 52, 8,
                     pal.surface_subtle, pal.border_subtle);
    DrawStyledText(mem_dc, L"Loading live process telemetry...", 24, row_y,
                   w - 24, row_y + 52, ui_bold, pal.text_secondary,
                   DT_CENTER | DT_VCENTER | DT_SINGLELINE);
  } else {
    for (size_t i = 0; i < app_count; ++i) {
      const auto& app = g_state.top_apps[i];
      DrawRoundRectBox(mem_dc, 16, row_y, w - 16, row_y + 46, 8,
                       pal.surface_subtle, pal.border_subtle);

      const std::wstring label = app.display_name + L" (" +
                                 std::to_wstring(app.instance_count) + L"x)";
      DrawStyledText(mem_dc, label, 26, row_y + 6, w - 92, row_y + 24, ui_bold,
                     pal.text_primary, DT_SINGLELINE | DT_END_ELLIPSIS);
      DrawStyledText(mem_dc, FormatFixed1(app.ram_mb) + L" MB", 26, row_y + 25,
                     w - 92, row_y + 42, mono_small, pal.text_secondary,
                     DT_SINGLELINE);

      DrawRoundRectBox(mem_dc, w - 82, row_y + 9, w - 26, row_y + 37, 6,
                       pal.accent, pal.accent);
      DrawStyledText(mem_dc, L"Kill", w - 82, row_y + 9, w - 26, row_y + 37,
                     ui_bold, pal.on_accent,
                     DT_CENTER | DT_VCENTER | DT_SINGLELINE);

      row_y += 52;
    }
  }

  DrawRoundRectBox(mem_dc, 16, h - 98, w - 16, h - 60, 8, pal.primary,
                   pal.primary);
  DrawStyledText(mem_dc,
                 g_state.is_purging ? L"Purging RAM..." : L"Purge RAM Now", 16,
                 h - 98, w - 16, h - 60, ui_bold, pal.on_primary,
                 DT_CENTER | DT_VCENTER | DT_SINGLELINE);

  DrawRoundRectBox(mem_dc, 16, h - 52, w - 16, h - 16, 8, pal.surface,
                   pal.border_subtle);
  DrawStyledText(mem_dc, L"Open Full Dashboard", 16, h - 52, w - 16, h - 16,
                 ui_bold, pal.text_primary,
                 DT_CENTER | DT_VCENTER | DT_SINGLELINE);

  ::DeleteObject(title_font);
  ::DeleteObject(section_font);
  ::DeleteObject(mono_bold);
  ::DeleteObject(mono_small);
  ::DeleteObject(ui_bold);

  ::BitBlt(hdc, 0, 0, w, h, mem_dc, 0, 0, SRCCOPY);
  ::SelectObject(mem_dc, old_bmp);
  ::DeleteObject(mem_bmp);
  ::DeleteDC(mem_dc);
  ::EndPaint(hwnd, &ps);
}

LRESULT CALLBACK TrayPopupWndProc(HWND hwnd, UINT msg, WPARAM wparam,
                                  LPARAM lparam) {
  switch (msg) {
    case WM_ERASEBKGND:
      return 1;

    case WM_ACTIVATE:
      if (LOWORD(wparam) == WA_INACTIVE) {
        const ULONGLONG elapsed = ::GetTickCount64() - g_state.popup_shown_tick;
        if (elapsed > 350) {
          ::ShowWindow(hwnd, SW_HIDE);
        }
      }
      return 0;

    case WM_LBUTTONUP: {
      const int cx = static_cast<short>(LOWORD(lparam));
      const int cy = static_cast<short>(HIWORD(lparam));

      int row_y = 158;
      const size_t app_count = std::min<size_t>(4, g_state.top_apps.size());
      for (size_t i = 0; i < app_count; ++i) {
        if (PointInRectCoords(cx, cy, kPopupW - 82, row_y + 9, kPopupW - 26,
                              row_y + 37)) {
          const auto& app = g_state.top_apps[i];
          PushActionToDart(L"KILL\t" + app.exe_name + L"\t" + app.pids_csv);
          return 0;
        }
        row_y += 52;
      }

      if (PointInRectCoords(cx, cy, 16, kPopupH - 98, kPopupW - 16,
                            kPopupH - 60)) {
        if (!g_state.is_purging) {
          g_state.is_purging = true;
          ::InvalidateRect(hwnd, nullptr, FALSE);
          PushActionToDart(L"PURGE_RAM");
        }
        return 0;
      }

      if (PointInRectCoords(cx, cy, 16, kPopupH - 52, kPopupW - 16,
                            kPopupH - 16)) {
        ::ShowWindow(hwnd, SW_HIDE);
        RestoreMainWindowNative();
        PushActionToDart(L"OPEN_DASHBOARD");
        return 0;
      }
      return 0;
    }

    case WM_PAINT:
      PaintTrayPopup(hwnd);
      return 0;

    case WM_CLOSE:
      ::ShowWindow(hwnd, SW_HIDE);
      return 0;

    default:
      return ::DefWindowProcW(hwnd, msg, wparam, lparam);
  }
}

// ---------------------------------------------------------------------------
// Command Mailbox Window (Lock-Free PostMessage WM_APP + Window Text Buffers)
// ---------------------------------------------------------------------------

void ParseTelemetryPayload(const std::wstring& payload) {
  const auto lines = SplitWide(payload, L'\n');
  if (lines.empty()) return;

  const auto header = SplitWide(lines[0], L'\t');
  if (header.size() >= 6) {
    g_state.is_dark = (header[0] == L"1");
    g_state.cpu_percent = ParseDoubleSafe(header[1]);
    g_state.ram_percent = ParseDoubleSafe(header[2]);
    g_state.ram_used_gb = ParseDoubleSafe(header[3]);
    g_state.ram_total_gb = ParseDoubleSafe(header[4]);
    g_state.c_free_gb = ParseDoubleSafe(header[5]);
  }

  g_state.top_apps.clear();
  for (size_t i = 1; i < lines.size(); ++i) {
    if (lines[i].empty()) continue;
    const auto cols = SplitWide(lines[i], L'\t');
    if (cols.size() < 5) continue;
    TopAppEntry entry;
    entry.display_name = cols[0];
    entry.exe_name = cols[1];
    entry.ram_mb = ParseDoubleSafe(cols[2]);
    entry.instance_count = std::max(1, ParseIntSafe(cols[3]));
    entry.pids_csv = cols[4];
    g_state.top_apps.push_back(std::move(entry));
  }
}

LRESULT CALLBACK MailboxWndProc(HWND hwnd, UINT msg, WPARAM wparam,
                                LPARAM lparam) {
  switch (msg) {
    case kMsgUpdateTelemetry: {
      const std::wstring payload = ReadWindowTextWide(g_telemetry_hwnd);
      if (!payload.empty()) {
        ParseTelemetryPayload(payload);
      }
      if (g_overlay_hwnd != nullptr && ::IsWindowVisible(g_overlay_hwnd)) {
        ::InvalidateRect(g_overlay_hwnd, nullptr, FALSE);
      }
      if (g_popup_hwnd != nullptr && ::IsWindowVisible(g_popup_hwnd)) {
        ::InvalidateRect(g_popup_hwnd, nullptr, FALSE);
      }
      return 0;
    }

    case kMsgShowOverlay:
      if (g_overlay_hwnd != nullptr) {
        const int ow = OverlayWidth();
        const int oh = OverlayHeight();
        if (!g_state.overlay_positioned) {
          const RECT work = GetActiveMonitorWorkArea(false);
          const int x = std::max<int>(work.left + 16, work.right - ow - 24);
          const int y = work.top + 24;
          ::SetWindowPos(g_overlay_hwnd, HWND_TOPMOST, x, y, ow, oh,
                         SWP_NOACTIVATE | SWP_SHOWWINDOW);
          g_state.overlay_positioned = true;
          g_state.overlay_anchor_right = x + ow;
          g_state.overlay_anchor_top = y;
        } else {
          ::SetWindowPos(g_overlay_hwnd, HWND_TOPMOST, 0, 0, ow, oh,
                         SWP_NOMOVE | SWP_NOACTIVATE | SWP_SHOWWINDOW);
        }
        ApplyRoundedRegion(g_overlay_hwnd, ow, oh, kOverlayRadius);
        ::ShowWindow(g_overlay_hwnd, SW_SHOWNOACTIVATE);
        ::RedrawWindow(g_overlay_hwnd, nullptr, nullptr,
                       RDW_INVALIDATE | RDW_UPDATENOW);
        ::SetTimer(g_overlay_hwnd, kTimerOverlayTopmost, 1500, nullptr);
      }
      return 0;

    case kMsgHideOverlay:
      if (g_overlay_hwnd != nullptr) {
        ::KillTimer(g_overlay_hwnd, kTimerOverlayTopmost);
        ::ShowWindow(g_overlay_hwnd, SW_HIDE);
      }
      return 0;

    case kMsgShowToast:
      g_state.is_purging = false;
      g_state.toast_text = ReadWindowTextWide(g_toast_hwnd);
      if (g_overlay_hwnd != nullptr) {
        ::SetTimer(g_overlay_hwnd, kTimerOverlayToast, 2400, nullptr);
        if (::IsWindowVisible(g_overlay_hwnd)) {
          ::RedrawWindow(g_overlay_hwnd, nullptr, nullptr,
                         RDW_INVALIDATE | RDW_UPDATENOW);
        }
      }
      if (g_popup_hwnd != nullptr && ::IsWindowVisible(g_popup_hwnd)) {
        ::InvalidateRect(g_popup_hwnd, nullptr, FALSE);
      }
      return 0;

    case kMsgToggleTrayPopup:
      if (g_popup_hwnd != nullptr) {
        if (::IsWindowVisible(g_popup_hwnd)) {
          ::ShowWindow(g_popup_hwnd, SW_HIDE);
        } else {
          const RECT work = GetActiveMonitorWorkArea(true);
          const int x =
              std::max<int>(work.left + 12, work.right - kPopupW - 12);
          const int y =
              std::max<int>(work.top + 12, work.bottom - kPopupH - 12);
          g_state.popup_shown_tick = ::GetTickCount64();
          ::SetWindowPos(g_popup_hwnd, HWND_TOPMOST, x, y, kPopupW, kPopupH,
                         SWP_SHOWWINDOW);
          ApplyRoundedRegion(g_popup_hwnd, kPopupW, kPopupH, 14);
          ::ShowWindow(g_popup_hwnd, SW_SHOW);
          ::SetForegroundWindow(g_popup_hwnd);
          ::RedrawWindow(g_popup_hwnd, nullptr, nullptr,
                         RDW_INVALIDATE | RDW_UPDATENOW);
        }
      }
      return 0;

    case kMsgHideTrayPopup:
      if (g_popup_hwnd != nullptr) {
        ::ShowWindow(g_popup_hwnd, SW_HIDE);
      }
      return 0;

    case kMsgRestoreMain:
      RestoreMainWindowNative();
      return 0;

    case kMsgHideMain:
      HideMainWindowNative();
      return 0;

    case kMsgClearMailbox:
      g_pending_actions.clear();
      ::SetWindowTextW(hwnd, L"");
      return 0;

    default:
      return ::DefWindowProcW(hwnd, msg, wparam, lparam);
  }
}

void InitializeNativeSurfaces(HINSTANCE instance) {
  // 1. Hidden IPC Mailbox + Text Buffer Windows (zero WM_COPYDATA marshaling)
  WNDCLASSEXW mb_wc = {};
  mb_wc.cbSize = sizeof(WNDCLASSEXW);
  mb_wc.lpfnWndProc = MailboxWndProc;
  mb_wc.hInstance = instance;
  mb_wc.lpszClassName = kMailboxClassName;
  ::RegisterClassExW(&mb_wc);

  g_mailbox_hwnd = ::CreateWindowExW(
      0, kMailboxClassName, kMailboxWindowTitle, WS_POPUP, 0, 0, 0, 0, nullptr,
      nullptr, instance, nullptr);

  g_telemetry_hwnd = ::CreateWindowExW(
      0, L"STATIC", kTelemetryBufferTitle, WS_POPUP, 0, 0, 0, 0, nullptr,
      nullptr, instance, nullptr);

  g_toast_hwnd = ::CreateWindowExW(
      0, L"STATIC", kToastBufferTitle, WS_POPUP, 0, 0, 0, 0, nullptr, nullptr,
      instance, nullptr);

  // 2. Always-on-Top Floating Screen Widget (Opaque crisp WS_POPUP)
  WNDCLASSEXW ov_wc = {};
  ov_wc.cbSize = sizeof(WNDCLASSEXW);
  ov_wc.style = CS_HREDRAW | CS_VREDRAW | CS_DBLCLKS;
  ov_wc.lpfnWndProc = OverlayWndProc;
  ov_wc.hInstance = instance;
  ov_wc.hCursor = ::LoadCursorW(nullptr, IDC_ARROW);
  ov_wc.lpszClassName = kOverlayClassName;
  ::RegisterClassExW(&ov_wc);

  g_overlay_hwnd = ::CreateWindowExW(
      WS_EX_TOPMOST | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE, kOverlayClassName,
      kOverlayWindowTitle, WS_POPUP | WS_CLIPCHILDREN, 0, 0, kOverlaySquareW,
      kOverlaySquareH, nullptr, nullptr, instance, nullptr);
  // The glass colour is painted by the widget itself; DWM supplies the blur
  // behind it, clipped to the rounded shape, plus the per-pixel alpha the frame
  // is composited with.
  g_state.overlay_acrylic =
      ApplyOverlayBackdrop(g_overlay_hwnd, kOverlaySquareW, kOverlaySquareH);
  ApplyRoundedRegion(g_overlay_hwnd, kOverlaySquareW, kOverlaySquareH, kOverlayRadius);

  // 3. System Tray Quick-Action Popup (360x480)
  WNDCLASSEXW pop_wc = {};
  pop_wc.cbSize = sizeof(WNDCLASSEXW);
  pop_wc.style = CS_HREDRAW | CS_VREDRAW;
  pop_wc.lpfnWndProc = TrayPopupWndProc;
  pop_wc.hInstance = instance;
  pop_wc.hCursor = ::LoadCursorW(nullptr, IDC_ARROW);
  pop_wc.lpszClassName = kPopupClassName;
  ::RegisterClassExW(&pop_wc);

  g_popup_hwnd = ::CreateWindowExW(
      WS_EX_TOPMOST | WS_EX_TOOLWINDOW, kPopupClassName, kPopupWindowTitle,
      WS_POPUP | WS_CLIPCHILDREN, 0, 0, kPopupW, kPopupH, nullptr, nullptr,
      instance, nullptr);
}

}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t* command_line, _In_ int show_command) {
  UNREFERENCED_PARAMETER(prev);
  UNREFERENCED_PARAMETER(command_line);
  UNREFERENCED_PARAMETER(show_command);

  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  HANDLE single_instance_mutex =
      ::CreateMutexW(nullptr, TRUE, kSingleInstanceMutexName);
  if (single_instance_mutex != nullptr &&
      ::GetLastError() == ERROR_ALREADY_EXISTS) {
    HWND existing_window = ::FindWindowW(L"FLUTTER_RUNNER_WIN32_WINDOW",
                                         kMainWindowTitle);
    if (existing_window == nullptr) {
      existing_window = ::FindWindowW(nullptr, kMainWindowTitle);
    }
    if (existing_window != nullptr) {
      ::ShowWindow(existing_window, SW_SHOW);
      if (::IsIconic(existing_window)) {
        ::ShowWindow(existing_window, SW_RESTORE);
      }
      ::SetForegroundWindow(existing_window);
    }
    ::CloseHandle(single_instance_mutex);
    ::CoUninitialize();
    return EXIT_SUCCESS;
  }

  flutter::DartProject project(L"data");
  std::vector<std::string> command_line_arguments = GetCommandLineArguments();
  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(120, 80);
  Win32Window::Size size(1240, 800);
  if (!window.Create(kMainWindowTitle, origin, size)) {
    if (single_instance_mutex != nullptr) {
      ::CloseHandle(single_instance_mutex);
    }
    ::CoUninitialize();
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  g_main_hwnd = window.GetHandle();
  InitializeNativeSurfaces(instance);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  if (g_overlay_hwnd != nullptr) ::DestroyWindow(g_overlay_hwnd);
  if (g_popup_hwnd != nullptr) ::DestroyWindow(g_popup_hwnd);
  if (g_toast_hwnd != nullptr) ::DestroyWindow(g_toast_hwnd);
  if (g_telemetry_hwnd != nullptr) ::DestroyWindow(g_telemetry_hwnd);
  if (g_mailbox_hwnd != nullptr) ::DestroyWindow(g_mailbox_hwnd);

  if (single_instance_mutex != nullptr) {
    ::ReleaseMutex(single_instance_mutex);
    ::CloseHandle(single_instance_mutex);
  }
  ::CoUninitialize();
  return EXIT_SUCCESS;
}
