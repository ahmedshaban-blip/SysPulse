// Tests for the floating widget compositor.
//
// The bug these guard against (run 27, commit 1b5c15e): the widget painted with
// GDI brushes, which write colour with alpha 0. DWM composites an acrylic
// window as premultiplied alpha, so every painted pixel was *added* to the
// desktop instead of blended over it: the black shell vanished, white text
// stayed white, and the dark track and glyph shadow turned into pale pink
// lines. The invariant is that a pixel's colour never exceeds its alpha.

#include <cstdint>
#include <cstdio>
#include <string>

#include "../runner/overlay_compositor.h"

namespace {

int g_failures = 0;
int g_checks = 0;

void Check(bool condition, const std::string& what) {
  ++g_checks;
  if (!condition) {
    ++g_failures;
    std::printf("FAIL: %s\n", what.c_str());
  }
}

void CheckNear(int actual, int expected, int tolerance,
               const std::string& what) {
  ++g_checks;
  const int delta = actual > expected ? actual - expected : expected - actual;
  if (delta > tolerance) {
    ++g_failures;
    std::printf("FAIL: %s (got %d, want %d +-%d)\n", what.c_str(), actual,
                expected, tolerance);
  }
}

int Alpha(std::uint32_t pixel) { return static_cast<int>((pixel >> 24) & 0xFF); }
int Red(std::uint32_t pixel) { return static_cast<int>((pixel >> 16) & 0xFF); }
int Green(std::uint32_t pixel) { return static_cast<int>((pixel >> 8) & 0xFF); }
int Blue(std::uint32_t pixel) { return static_cast<int>(pixel & 0xFF); }

// The glass body is one translucent sheet: its own colour at its own coverage
// everywhere inside the rounded shape, fully transparent outside it.
void TestGlassBody() {
  overlay::Frame frame(72, 72);
  overlay::HudPalette palette;
  overlay::PaintGlass(frame, 20.0f, palette);

  const std::uint32_t centre = frame.Pixel(36, 36);
  const int glass_alpha = palette.glass.a;
  CheckNear(Alpha(centre), glass_alpha, 1, "glass alpha is the palette coverage");
  CheckNear(Red(centre), (palette.glass.r * glass_alpha) / 255, 1,
            "glass red is the palette colour premultiplied");
  CheckNear(Green(centre), (palette.glass.g * glass_alpha) / 255, 1,
            "glass green is the palette colour premultiplied");
  CheckNear(Blue(centre), (palette.glass.b * glass_alpha) / 255, 1,
            "glass blue is the palette colour premultiplied");

  Check(Alpha(frame.Pixel(0, 0)) == 0, "corner outside the radius is clear");
  Check(Alpha(frame.Pixel(71, 71)) == 0, "opposite corner is clear");
  Check(frame.IsPremultiplied(), "glass body stays premultiplied");
}

// The track and the bars are opaque. A translucent bar over an unknown
// wallpaper is a bar that disappears, which is what he saw.
void TestBars() {
  overlay::Frame frame(72, 72);
  overlay::HudPalette palette;
  overlay::PaintBar(frame, 10.0f, 30.0f, 62.0f, 36.0f, 50.0, palette.ram,
                    palette.track);

  const std::uint32_t fill = frame.Pixel(20, 33);
  CheckNear(Alpha(fill), 255, 0, "ram fill is opaque");
  CheckNear(Red(fill), 0x2D, 1, "ram fill red is #2DD4BF");
  CheckNear(Green(fill), 0xD4, 1, "ram fill green is #2DD4BF");
  CheckNear(Blue(fill), 0xBF, 1, "ram fill blue is #2DD4BF");

  const std::uint32_t track = frame.Pixel(55, 33);
  CheckNear(Alpha(track), 255, 0, "ram track is opaque");
  CheckNear(Red(track), 0x47, 1, "ram track red is #475569");
  CheckNear(Green(track), 0x55, 1, "ram track green is #475569");
  CheckNear(Blue(track), 0x69, 1, "ram track blue is #475569");

  Check(frame.IsPremultiplied(), "bars stay premultiplied");
}

// Text arrives as an 8-bit coverage mask. Full coverage is opaque white; half
// coverage is half white, not white at full strength.
void TestTextCoverage() {
  overlay::Frame frame(16, 16);
  std::uint8_t mask[16 * 16] = {};
  mask[0] = 255;   // one fully covered pixel
  mask[1] = 128;   // one half covered pixel
  mask[2] = 0;     // untouched pixel
  overlay::HudPalette palette;
  frame.BlendMask(0, 0, 16, 16, palette.value, mask, 1.0f);

  const std::uint32_t solid = frame.Pixel(0, 0);
  CheckNear(Alpha(solid), 255, 0, "glyph core is opaque");
  CheckNear(Red(solid), palette.value.r, 0, "glyph core is the value colour");

  const std::uint32_t edge = frame.Pixel(1, 0);
  CheckNear(Alpha(edge), 128, 2, "glyph edge alpha follows coverage");
  CheckNear(Red(edge), (palette.value.r * 128) / 255, 2,
            "glyph edge colour is premultiplied by coverage");
  Check(Red(edge) <= Alpha(edge), "glyph edge colour never exceeds its alpha");

  Check(Alpha(frame.Pixel(2, 0)) == 0, "uncovered pixel stays clear");
  Check(frame.IsPremultiplied(), "text stays premultiplied");
}

// The old path in one test: a GDI-style solid fill carries alpha 0. Painting
// one must not produce a visible pixel, because DWM would add its colour to the
// desktop. This is the mechanism that washed the widget out.
void TestZeroAlphaFillIsInvisible() {
  overlay::Frame frame(8, 8);
  frame.FillRect(0.0f, 0.0f, 8.0f, 8.0f, overlay::Color{255, 255, 255, 0});
  Check(Alpha(frame.Pixel(4, 4)) == 0, "a zero-alpha fill paints nothing");
  Check(frame.IsPremultiplied(), "zero-alpha fill stays premultiplied");
}

// Text carries no effect of its own: one coverage mask, its own colour, and no
// halo around the glyph. The widget draws no shadow layer at all.
void TestTextHasNoHalo() {
  overlay::Frame frame(16, 16);
  std::uint8_t mask[16 * 16] = {};
  mask[5 * 16 + 5] = 255;  // a single fully covered glyph pixel
  overlay::HudPalette palette;
  frame.BlendMask(0, 0, 16, 16, palette.value, mask, 1.0f);

  const std::uint32_t glyph = frame.Pixel(5, 5);
  CheckNear(Alpha(glyph), 255, 0, "glyph is drawn at full coverage");
  Check(Red(glyph) == palette.value.r && Green(glyph) == palette.value.g &&
            Blue(glyph) == palette.value.b,
        "glyph is exactly the value colour");
  for (int y = 4; y <= 6; ++y) {
    for (int x = 4; x <= 6; ++x) {
      if (x == 5 && y == 5) continue;
      Check(Alpha(frame.Pixel(x, y)) == 0,
            "no pixel around the glyph is painted, so there is no halo");
    }
  }
  Check(frame.IsPremultiplied(), "text stays premultiplied");
}

// The compact square puts the label and the percentage on one line with the bar
// under them. These numbers are what shipped, and the bug they guard against is
// a rect too small for its glyphs: "RAM" and "CPU" came out as "DAM" and "CDII"
// because the label box was 18px wide and 11px tall.
void TestCompactLayoutFits() {
  using G = overlay::CompactGeometry;
  const int content_w = G::kWindow - 2 * G::kPad;

  const int label_w = overlay::EstimatedTextWidth(L"RAM", G::kTextPx);
  const int value_w = overlay::EstimatedTextWidth(L"100%", G::kTextPx);
  Check(label_w + value_w + 8 <= content_w,
        "compact row holds the label plus a three digit value");
  Check(label_w <= content_w / 2, "label alone fits half the row");

  const int line_h = overlay::EstimatedLineHeight(G::kTextPx);
  Check(line_h <= G::kRow1BarTop - G::kRow1TextTop,
        "row 1 line box fits between its top and its bar");
  Check(line_h <= G::kRow2BarTop - G::kRow2TextTop,
        "row 2 line box fits between its top and its bar");
  Check(G::kRow1TextTop >= G::kPad, "first line starts below the top padding");
  Check(G::kRow2BarTop + G::kBarHeight + G::kPad <= G::kWindow,
        "second bar keeps a bottom margin");
  Check(G::kRow2TextTop - (G::kRow1BarTop + G::kBarHeight) >= 8,
        "the two metrics have a visible gap");
}

// Every state the widget can draw, checked the way he asked: each run's
// estimated glyph bounds sit inside the widget with padding, no two runs
// overlap, and nothing leaves the window. The widest values (100%) are used
// because they are the ones that could run out of room.
void CheckLayout(const overlay::Layout& layout, const std::string& name) {
  Check(layout.width > 0 && layout.height > 0, name + ": has a size");
  for (std::size_t i = 0; i < layout.runs.size(); ++i) {
    const overlay::RunBounds b = overlay::BoundsOf(layout.runs[i]);
    Check(b.l >= 4 && b.t >= 4 && b.r <= layout.width - 4 &&
              b.b <= layout.height - 4,
          name + ": run inside the widget with padding on every side");
    for (std::size_t j = i + 1; j < layout.runs.size(); ++j) {
      Check(!overlay::Overlaps(b, overlay::BoundsOf(layout.runs[j])),
            name + ": runs do not overlap");
    }
  }
}

// The widget-shows setting decides how many lines the compact square draws,
// and a single line is centred rather than left hanging at the top.
void TestCompactLayoutFollowsTheMetricSetting() {
  using G = overlay::CompactGeometry;

  overlay::LayoutInput both;
  both.cpu_percent = 40;
  both.ram_percent = 60;
  Check(overlay::CompactLayout(both).runs.size() == 4,
        "both metrics draw two labels and two values");

  overlay::LayoutInput cpu = both;
  cpu.widget_metric = overlay::WidgetMetric::kCpu;
  const overlay::Layout cpu_layout = overlay::CompactLayout(cpu);
  Check(cpu_layout.runs.size() == 2, "cpu only draws one line");
  Check(cpu_layout.bars.size() == 1, "cpu only draws one bar");
  Check(cpu_layout.runs[0].text == L"CPU", "the cpu line is the one shown");

  overlay::LayoutInput memory = both;
  memory.widget_metric = overlay::WidgetMetric::kMemory;
  const overlay::Layout memory_layout = overlay::CompactLayout(memory);
  Check(memory_layout.runs.size() == 2, "memory only draws one line");
  Check(memory_layout.runs[0].text == L"RAM", "the memory line is the one shown");

  CheckLayout(cpu_layout, "compact cpu only");
  CheckLayout(memory_layout, "compact memory only");

  const int single_line_h = overlay::EstimatedLineHeight(G::kTextPx);
  Check(G::kSingleTextTop >= G::kPad, "the single line starts below the padding");
  Check(G::kSingleTextTop + single_line_h <= G::kSingleBarTop,
        "the single line box fits above its bar");
  Check(G::kSingleBarTop + G::kBarHeight + G::kPad <= G::kWindow,
        "the single bar keeps a bottom margin");
}

void TestLayoutsAreClean() {
  overlay::LayoutInput in;
  in.ram_percent = 100;
  in.cpu_percent = 100;
  in.c_free_gb = 123.4;
  in.app1 = L"a very long application name.exe";
  in.app1_mb = 12345;
  in.app2 = L"another-application-with-a-long-name.exe";
  in.app2_mb = 999;

  CheckLayout(overlay::CompactLayout(in), "compact");
  CheckLayout(overlay::WideLayout(in), "wide");
  CheckLayout(overlay::ExpandedLayout(in), "expanded");

  overlay::LayoutInput toast = in;
  toast.toast = L"Purging...";
  CheckLayout(overlay::WideLayout(toast), "wide toast");

  overlay::LayoutInput zero;
  CheckLayout(overlay::CompactLayout(zero), "compact at zero");
}

// Nothing outside the rounded shape, at any display scale. The glass reaches
// the window edge (so no margin exists for a backdrop to show in), the corners
// are clear, and the window is the widget's own size at 100, 125, 150, 175 and
// 200 percent scaling.
void TestGlassFillsTheWindowAtAnyScale() {
  const double scales[] = {1.0, 1.25, 1.5, 1.75, 2.0};
  overlay::LayoutInput in;
  in.ram_percent = 56;
  in.cpu_percent = 4;
  Check(overlay::CompactLayout(in).width == overlay::CompactGeometry::kWindow,
        "compact layout is exactly the window size");

  for (const double scale : scales) {
    const int px =
        overlay::PhysicalPixels(overlay::CompactGeometry::kWindow, scale);
    Check(px >= overlay::CompactGeometry::kWindow,
          "physical size never shrinks below the logical size");
    overlay::Frame frame(px, px);
    overlay::HudPalette palette;
    overlay::PaintGlass(frame, 20.0f * static_cast<float>(scale), palette);

    Check(Alpha(frame.Pixel(px / 2, 0)) > 0, "top edge is glass, no margin");
    Check(Alpha(frame.Pixel(px / 2, px - 1)) > 0, "bottom edge is glass");
    Check(Alpha(frame.Pixel(0, px / 2)) > 0, "left edge is glass");
    Check(Alpha(frame.Pixel(px - 1, px / 2)) > 0, "right edge is glass");
    Check(Alpha(frame.Pixel(0, 0)) == 0, "top-left corner is clear");
    Check(Alpha(frame.Pixel(px - 1, 0)) == 0, "top-right corner is clear");
    Check(Alpha(frame.Pixel(0, px - 1)) == 0, "bottom-left corner is clear");
    Check(Alpha(frame.Pixel(px - 1, px - 1)) == 0,
          "bottom-right corner is clear");
    Check(frame.IsPremultiplied(), "scaled frame stays premultiplied");
  }
}

// A full frame, the way main.cpp builds it, with both states.
void TestWholeFrame() {
  for (const int size : {72, 252}) {
    overlay::Frame frame(size, 72);
    overlay::HudPalette palette;
    overlay::PaintGlass(frame, 20.0f, palette);
    overlay::PaintChrome(frame, 20.0f, palette);
    overlay::PaintBar(frame, 10.0f, 30.0f, static_cast<float>(size - 10), 36.0f,
                      57.0, palette.ram, palette.track);
    overlay::PaintBar(frame, 10.0f, 54.0f, static_cast<float>(size - 10), 60.0f,
                      28.0, palette.cpu, palette.track);

    Check(frame.IsPremultiplied(), "composed frame is premultiplied");

    const std::uint32_t body = frame.Pixel(size / 2, 10);
    Check(Alpha(body) >= palette.glass.a,
          "the glass body carries at least the palette tint");

    const std::uint32_t border = frame.Pixel(0, 36);
    Check(Alpha(border) > 90, "the hairline is visible on the edge");

    const std::uint32_t track = frame.Pixel(size - 14, 33);
    CheckNear(Alpha(track), 255, 0, "track right of the fill is opaque");
    CheckNear(Red(track), 0x47, 2, "track keeps its slate colour");

    const std::uint32_t fill = frame.Pixel(14, 33);
    CheckNear(Alpha(fill), 255, 0, "ram fill is opaque");
    CheckNear(Green(fill), 0xD4, 2, "ram fill keeps its teal");
  }
}


// The widget's Z-order mode. The mailbox carries an int, and a value the app
// does not know must never leave the widget in a band the code has no case
// for: it stays where it has always been, above the others.
void TestLayerModes() {
  Check(overlay::LayerModeFromMessage(0) ==
            overlay::WidgetLayerMode::kAlwaysOnTop,
        "0 is always on top");
  Check(overlay::LayerModeFromMessage(1) ==
            overlay::WidgetLayerMode::kDesktopOnly,
        "1 is desktop only");
  Check(overlay::LayerModeFromMessage(7) ==
            overlay::WidgetLayerMode::kAlwaysOnTop,
        "an unknown value falls back to always on top");
  Check(overlay::LayerModeFromMessage(-1) ==
            overlay::WidgetLayerMode::kAlwaysOnTop,
        "a negative value falls back to always on top");

  Check(overlay::WantsTopmostStyle(overlay::WidgetLayerMode::kAlwaysOnTop),
        "always on top keeps the topmost style bit");
  Check(!overlay::WantsTopmostStyle(overlay::WidgetLayerMode::kDesktopOnly),
        "desktop only drops the topmost style bit");
  Check(overlay::ShouldRunTopmostTimer(overlay::WidgetLayerMode::kAlwaysOnTop),
        "always on top keeps re-raising itself");
  Check(!overlay::ShouldRunTopmostTimer(overlay::WidgetLayerMode::kDesktopOnly),
        "desktop only never re-raises itself");
  Check(overlay::ZOrderFor(overlay::WidgetLayerMode::kAlwaysOnTop) ==
            overlay::ZOrder::kTopmost,
        "always on top is placed in the topmost band");
  Check(overlay::ZOrderFor(overlay::WidgetLayerMode::kDesktopOnly) ==
            overlay::ZOrder::kBottom,
        "desktop only is placed at the bottom");
}

// The hover animation asks for a width every 16ms. Whatever the progress is,
// the answer has to sit between the resting square and the wide bar, or the
// window is resized to a size no layout was drawn for.
void TestAnimatedSizeStaysInsideItsEnds() {
  const int square = 96;
  const int wide = 252;
  Check(overlay::AnimatedSize(square, wide, 0.0) == square,
        "progress 0 is the resting square");
  Check(overlay::AnimatedSize(square, wide, 1.0) == wide,
        "progress 1 is the wide bar");
  Check(overlay::AnimatedSize(square, wide, -0.4) == square,
        "progress below 0 cannot shrink past the square");
  Check(overlay::AnimatedSize(square, wide, 1.7) == wide,
        "progress above 1 cannot grow past the bar");

  int previous = square - 1;
  bool monotonic = true;
  bool inside = true;
  for (int step = 0; step <= 40; ++step) {
    const int width = overlay::AnimatedSize(square, wide, step / 40.0);
    if (width < previous) monotonic = false;
    if (width < square || width > wide) inside = false;
    previous = width;
  }
  Check(monotonic, "the width never goes backwards while growing");
  Check(inside, "every frame's width is inside the two ends");

  // The same in reverse, which is what the pointer leaving asks for.
  Check(overlay::AnimatedSize(wide, square, 0.0) == wide,
        "a shrink starts at the wide bar");
  Check(overlay::AnimatedSize(wide, square, 1.0) == square,
        "a shrink ends at the resting square");
  Check(overlay::AnimatedSize(wide, square, 0.5) >= square &&
            overlay::AnimatedSize(wide, square, 0.5) <= wide,
        "a half-done shrink is between the two ends");
}

// Same curve both ways, so opening and closing read as one motion, and the
// endpoints are exact: a frame that lands on the end must not leave the widget
// a fraction of a pixel short of its resting size.
void TestAnimatedGrowEndpoints() {
  const double duration = 220.0;
  CheckNear(static_cast<int>(overlay::AnimatedGrow(0.0, 1.0, 0.0, duration) *
                             1000),
            0, 0, "no time in means no growth");
  CheckNear(static_cast<int>(overlay::AnimatedGrow(0.0, 1.0, duration, duration) *
                             1000),
            1000, 0, "the full duration is fully grown");
  CheckNear(static_cast<int>(
                overlay::AnimatedGrow(0.0, 1.0, duration * 2, duration) * 1000),
            1000, 0, "past the end stays fully grown");
  CheckNear(static_cast<int>(overlay::AnimatedGrow(1.0, 0.0, 0.0, duration) *
                             1000),
            1000, 0, "a shrink starts fully grown");
  CheckNear(static_cast<int>(
                overlay::AnimatedGrow(1.0, 0.0, duration, duration) * 1000),
            0, 0, "a shrink ends at rest");

  const double half = overlay::AnimatedGrow(0.0, 1.0, duration / 2, duration);
  Check(half > 0.45 && half < 0.55, "the midpoint of the ease is halfway");
  Check(overlay::AnimatedGrow(0.3, 0.7, 0.0, 0.0) == 0.7,
        "a zero-length animation lands on its end");
}

// The two frame-by-frame questions the stutter fix turns on.
void TestFrameQuestions() {
  Check(!overlay::NeedsRegionUpdate(252, 72, 252, 72),
        "an unchanged size needs no new region");
  Check(overlay::NeedsRegionUpdate(252, 72, 253, 72),
        "one pixel wider needs a new region");
  Check(overlay::NeedsRegionUpdate(252, 72, 252, 73),
        "one pixel taller needs a new region");

  Check(overlay::HitTestWidth(250, 252) == 250,
        "hit testing uses the width the widget was painted at");
  Check(overlay::HitTestWidth(0, 252) == 252,
        "a client rect that is not there yet falls back to the layout width");
  Check(overlay::HitTestWidth(-3, 252) == 252,
        "a negative client width falls back to the layout width");
}


// Dragging the widget by hand. A press that never crosses the threshold is a
// click on what is underneath, and a drag has to move the window exactly as far
// as the pointer went, then leave the hover animation anchored where it landed.
void TestDragHelpers() {
  overlay::DragOrigin origin;
  origin.cursor_x = 500;
  origin.cursor_y = 300;
  origin.window_left = 1400;
  origin.window_top = 120;

  Check(!overlay::IsDragMotion(origin, 500, 300), "no movement is not a drag");
  Check(!overlay::IsDragMotion(origin, 503, 300),
        "three pixels sideways is still a click");
  Check(!overlay::IsDragMotion(origin, 500, 297),
        "three pixels up is still a click");
  Check(overlay::IsDragMotion(origin, 504, 300),
        "four pixels sideways is a drag");
  Check(overlay::IsDragMotion(origin, 500, 304), "four pixels down is a drag");
  Check(overlay::IsDragMotion(origin, 480, 300),
        "a drag to the left counts the same as one to the right");
  Check(overlay::IsDragMotion(origin, 500, 290),
        "a drag upwards counts the same as one downwards");
  Check(!overlay::IsDragMotion(origin, 501, 301),
        "a slow diagonal under the threshold is still a click");

  int left = 0;
  int top = 0;
  overlay::DraggedWindowCorner(origin, 500, 300, &left, &top);
  Check(left == 1400 && top == 120, "no pointer movement leaves the window put");

  overlay::DraggedWindowCorner(origin, 560, 340, &left, &top);
  Check(left == 1460 && top == 160, "the window follows the pointer exactly");

  overlay::DraggedWindowCorner(origin, 430, 210, &left, &top);
  Check(left == 1330 && top == 30, "the window follows a drag up and to the left");

  // Nulls are tolerated: the drag code asks for one edge at a time.
  overlay::DraggedWindowCorner(origin, 560, 340, nullptr, nullptr);

  int anchor_right = 0;
  int anchor_top = 0;
  overlay::AnchorAfterDrag(1460, 160, 252, &anchor_right, &anchor_top);
  Check(anchor_right == 1712, "the anchor is the widget's right edge after a drag");
  Check(anchor_top == 160, "the anchor is the widget's top edge after a drag");

  overlay::AnchorAfterDrag(120, 40, 96, &anchor_right, &anchor_top);
  Check(anchor_right == 216 && anchor_top == 40,
        "a compact widget anchors at its own right edge");
}


// When the widget opens and closes. A pointer crossing it on its way somewhere
// else must not open it; a pointer that rests on it must; a press must cancel
// the wait; and a drag owns the size.
void TestHoverTiming() {
  overlay::HoverInput hover;
  hover.inside = true;
  hover.now_ms = 1000;

  // Resting: the first tick starts the wait, and nothing opens yet.
  overlay::HoverDecision first = overlay::DecideHover(hover);
  Check(first.action == overlay::HoverAction::kNone,
        "the first tick of a hover does not open the widget");
  Check(first.enter_tick == 1000, "the wait starts at the moment it arrived");

  hover.enter_tick = first.enter_tick;
  hover.now_ms = 1000 + overlay::kHoverEnterDelayMs - 1;
  Check(overlay::DecideHover(hover).action == overlay::HoverAction::kNone,
        "just before the delay the widget is still closed");

  hover.now_ms = 1000 + overlay::kHoverEnterDelayMs;
  Check(overlay::DecideHover(hover).action == overlay::HoverAction::kGrow,
        "at the delay the widget opens");

  // A sweep across it: gone before the delay.
  overlay::HoverInput sweep;
  sweep.inside = true;
  sweep.now_ms = 5000;
  sweep.enter_tick = overlay::DecideHover(sweep).enter_tick;
  sweep.inside = false;
  sweep.now_ms = 5050;
  overlay::HoverDecision left = overlay::DecideHover(sweep);
  Check(left.action == overlay::HoverAction::kNone,
        "leaving before the delay does not open the widget");
  Check(left.enter_tick == 0, "leaving cancels the wait");

  // Coming back has to start the wait over, not resume it.
  overlay::HoverInput again;
  again.inside = true;
  again.now_ms = 5100;
  again.enter_tick = 0;
  again.exit_tick = left.exit_tick;
  overlay::HoverDecision resumed = overlay::DecideHover(again);
  Check(resumed.action == overlay::HoverAction::kNone,
        "coming back does not open it immediately");
  Check(resumed.enter_tick == 5100, "coming back restarts the wait");
  Check(resumed.exit_tick == 0, "being inside clears the leaving clock");

  // Closing still waits its own delay, so an edge cannot make it flap.
  overlay::HoverInput leaving;
  leaving.inside = false;
  leaving.grow = 1.0;
  leaving.now_ms = 7000;
  leaving.exit_tick = 0;
  overlay::HoverDecision exit_first = overlay::DecideHover(leaving);
  Check(exit_first.action == overlay::HoverAction::kNone,
        "leaving starts the closing wait");
  Check(exit_first.exit_tick == 7000, "the closing wait starts when it left");

  leaving.exit_tick = exit_first.exit_tick;
  leaving.now_ms = 7000 + overlay::kHoverExitDelayMs - 1;
  Check(overlay::DecideHover(leaving).action == overlay::HoverAction::kNone,
        "just before the closing delay the widget stays open");

  leaving.now_ms = 7000 + overlay::kHoverExitDelayMs;
  Check(overlay::DecideHover(leaving).action == overlay::HoverAction::kShrink,
        "at the closing delay the widget closes");

  // A press is not a rest.
  overlay::HoverInput pressed;
  pressed.inside = true;
  pressed.left_button_down = true;
  pressed.now_ms = 9000;
  pressed.enter_tick = 4000;  // already waited long enough
  overlay::HoverDecision press = overlay::DecideHover(pressed);
  Check(press.action == overlay::HoverAction::kNone,
        "a held button does not open the widget");
  Check(press.enter_tick == 0, "a press cancels the wait");

  // A drag owns the size, whatever the clock says.
  overlay::HoverInput dragging;
  dragging.inside = true;
  dragging.dragging = true;
  dragging.now_ms = 20000;
  dragging.enter_tick = 1;
  dragging.exit_tick = 2;
  overlay::HoverDecision drag = overlay::DecideHover(dragging);
  Check(drag.action == overlay::HoverAction::kNone,
        "nothing resizes the widget during a drag");
  Check(drag.enter_tick == 1 && drag.exit_tick == 2,
        "a drag leaves the hover clocks alone");

  // Already open, or already animating: nothing to decide.
  overlay::HoverInput open;
  open.inside = true;
  open.grow = 1.0;
  open.now_ms = 30000;
  Check(overlay::DecideHover(open).action == overlay::HoverAction::kNone,
        "an open widget has nothing to grow");

  overlay::HoverInput running;
  running.inside = true;
  running.animating = true;
  running.now_ms = 30000;
  Check(overlay::DecideHover(running).action == overlay::HoverAction::kNone,
        "an animation in progress is not restarted");
}


// The regression 1.5.18 shipped: the hover timer returned as soon as the
// decision was "nothing to decide", and that is exactly what the decision says
// while an animation is running. The grow took one step, froze with the
// animating flag set, and the widget never opened - which also meant it was
// still compact, so no press could ever start a drag.
//
// These run the two functions in the same order the window procedure does, with
// the same state carried between ticks, so the path that broke is the path
// under test.
struct HoverSim {
  unsigned long long enter_tick = 0;
  unsigned long long exit_tick = 0;
  bool animating = false;
  double grow = 0.0;
  unsigned long long anim_start = 0;
  double anim_from = 0.0;
  double anim_to = 0.0;
  bool timer_running = true;
  bool was_button_down = false;

  void Tick(unsigned long long now, bool inside, bool button_down) {
    // WM_LBUTTONDOWN freezes whatever the hover had in flight, so the widget
    // keeps one size for the whole gesture.
    if (button_down && !was_button_down) {
      animating = false;
      anim_from = grow;
      anim_to = grow;
    }
    was_button_down = button_down;

    overlay::HoverInput in;
    in.inside = inside;
    in.left_button_down = button_down;
    in.animating = animating;
    in.grow = grow;
    in.now_ms = now;
    in.enter_tick = enter_tick;
    in.exit_tick = exit_tick;

    const overlay::HoverDecision decision = overlay::DecideHover(in);
    enter_tick = decision.enter_tick;
    exit_tick = decision.exit_tick;
    const overlay::HoverTick plan = overlay::PlanHoverTick(in, decision);

    if (plan.start_animation) {
      animating = true;
      anim_from = grow;
      anim_to = overlay::HoverTargetGrow(decision.action);
      anim_start = now;
    }
    if (plan.step_animation) {
      grow = overlay::AnimatedGrow(anim_from, anim_to,
                                   static_cast<double>(now - anim_start), 220.0);
      if (now - anim_start >= 220) {
        animating = false;
        grow = anim_to;
      }
    }
    if (plan.kill_timer) timer_running = false;
  }
};

void TestHoverTickKeepsTheAnimationRunning() {
  // The exact assertion the old code failed: while an animation is running the
  // decision is "nothing", and that must still step the animation.
  overlay::HoverInput animating;
  animating.inside = true;
  animating.animating = true;
  animating.grow = 0.2;
  animating.now_ms = 5000;
  const overlay::HoverDecision decision = overlay::DecideHover(animating);
  Check(decision.action == overlay::HoverAction::kNone,
        "an animation in progress asks for no new decision");
  const overlay::HoverTick plan = overlay::PlanHoverTick(animating, decision);
  Check(plan.step_animation,
        "a tick during an animation still steps it (the 1.5.18 regression)");
  Check(!plan.start_animation, "a running animation is not restarted");
  Check(!plan.kill_timer, "the timer is not killed while it is animating");

  // And the whole way through: rest on the widget and it opens completely.
  HoverSim sim;
  unsigned long long now = 1000;
  for (int tick = 0; tick < 120 && sim.grow < 1.0; ++tick) {
    sim.Tick(now, true, false);
    now += 16;
  }
  CheckNear(static_cast<int>(sim.grow * 1000), 1000, 0,
            "resting on the widget opens it all the way");
  Check(!sim.animating, "the animation ends instead of staying stuck on");
  Check(sim.timer_running, "the timer stays alive while the pointer is on it");
  Check(sim.grow >= 0.5,
        "the widget is open, so a press lands on its body and can drag it");

  // A sweep across it still opens nothing, all the way through.
  HoverSim sweep;
  unsigned long long sweep_now = 2000;
  for (int tick = 0; tick < 20; ++tick) {
    sweep.Tick(sweep_now, true, false);
    sweep_now += 16;
  }
  for (int tick = 0; tick < 40; ++tick) {
    sweep.Tick(sweep_now, false, false);
    sweep_now += 16;
  }
  CheckNear(static_cast<int>(sweep.grow * 1000), 0, 0,
            "a pointer that crosses the widget never opens it");

  // Pressing while it is opening keeps it one size and it does not open under
  // the press; the animation is not left running behind the drag.
  HoverSim pressed;
  unsigned long long press_now = 3000;
  for (int tick = 0; tick < 40 && pressed.grow < 0.4; ++tick) {
    pressed.Tick(press_now, true, false);
    press_now += 16;
  }
  const double frozen = pressed.grow;
  for (int tick = 0; tick < 40; ++tick) {
    pressed.Tick(press_now, true, true);
    press_now += 16;
  }
  CheckNear(static_cast<int>(pressed.grow * 1000),
            static_cast<int>(frozen * 1000), 0,
            "a held button stops the widget growing under the press");
}


// The compact square is the widget's handle as well as its button. He could not
// drag the widget until it had opened, because a press there was treated as a
// tap and never began a drag. A press now starts a potential drag everywhere
// except on the widget's own buttons, and the release decides which gesture it
// was: a tap on the compact square opens the dashboard, a drag moves the widget
// and never opens anything.
struct GestureSim {
  double grow = 0.0;
  bool expanded = false;
  bool dragging = false;
  bool moved = false;
  overlay::PressTarget target = overlay::PressTarget::kBody;
  overlay::DragOrigin origin;
  int window_left = 400;
  int window_top = 200;
  bool started_drag = false;

  void Press(int x, int y, bool on_button) {
    const bool compact = grow < 0.5 && !expanded;
    target = overlay::ClassifyPress(on_button, compact);
    started_drag = overlay::PressStartsDrag(target);
    if (!started_drag) return;
    origin.cursor_x = x;
    origin.cursor_y = y;
    origin.window_left = window_left;
    origin.window_top = window_top;
    dragging = true;
    moved = false;
  }

  /// True when the release opens the dashboard.
  bool Release(int x, int y) {
    if (dragging) {
      moved = overlay::IsDragMotion(origin, x, y);
      int left = 0;
      int top = 0;
      overlay::DraggedWindowCorner(origin, x, y, &left, &top);
      if (moved) {
        window_left = left;
        window_top = top;
      }
      dragging = false;
      if (moved) return false;
      return overlay::ReleaseOpensDashboard(target, moved);
    }
    return grow < 0.5 && !expanded;
  }
};

void TestCompactSquareDrags() {
  // Press and release without moving: the tap that opens the dashboard.
  GestureSim tap;
  tap.Press(450, 250, false);
  Check(tap.started_drag, "a press on the compact square starts a drag");
  Check(tap.Release(450, 250), "a tap on the compact square opens the dashboard");
  Check(tap.window_left == 400 && tap.window_top == 200,
        "a tap does not move the widget");

  // Press and drag: the widget moves and the dashboard stays shut.
  GestureSim drag;
  drag.Press(450, 250, false);
  Check(!drag.Release(490, 280), "a drag on the compact square opens nothing");
  Check(drag.window_left == 440 && drag.window_top == 230,
        "a drag on the compact square moves the widget by the distance dragged");

  // A small wobble under the threshold is still a tap.
  GestureSim wobble;
  wobble.Press(450, 250, false);
  Check(wobble.Release(452, 251),
        "a two pixel wobble is still the tap that opens the dashboard");
  Check(wobble.window_left == 400, "a wobble does not move the widget");

  // Mid-grow, which is reachable: the same two outcomes.
  GestureSim growing_tap;
  growing_tap.grow = 0.4;
  growing_tap.Press(450, 250, false);
  Check(growing_tap.Release(450, 250),
        "a tap while the widget is opening opens the dashboard");
  GestureSim growing_drag;
  growing_drag.grow = 0.4;
  growing_drag.Press(450, 250, false);
  Check(!growing_drag.Release(430, 220),
        "a drag while the widget is opening opens nothing");
  Check(growing_drag.window_left == 380 && growing_drag.window_top == 170,
        "a drag while it is opening moves it");

  // The open bar: the body drags, and a tap there opens nothing.
  GestureSim body;
  body.grow = 1.0;
  body.Press(500, 260, false);
  Check(!body.Release(500, 260), "a tap on the open bar opens nothing");
  body.Press(500, 260, false);
  Check(!body.Release(560, 300), "a drag on the open bar opens nothing");
  Check(body.window_left == 460, "a drag on the open bar moves it");

  // The widget's own buttons are still buttons, never handles.
  GestureSim button;
  button.grow = 1.0;
  button.Press(560, 30, true);
  Check(!button.started_drag, "a press on a widget button never starts a drag");
  Check(!button.Release(600, 60), "a press on a button opens nothing");
  Check(button.window_left == 400, "a press on a button does not move the widget");
}


// The live network speed line: the same number the title bar shows, in the same
// units, and only the directions the setting asks for.
void TestNetworkSpeedLine() {
  Check(overlay::FormatSpeedWide(0) == L"0 KB/s", "nothing moving reads 0 KB/s");
  Check(overlay::FormatSpeedWide(-12) == L"0 KB/s", "a negative reads 0 KB/s");
  Check(overlay::FormatSpeedWide(900) == L"0 KB/s",
        "under a kilobyte still reads 0 KB/s");
  Check(overlay::FormatSpeedWide(1024) == L"1 KB/s", "a kilobyte reads 1 KB/s");
  Check(overlay::FormatSpeedWide(430080) == L"420 KB/s",
        "420 KB reads 420 KB/s");
  Check(overlay::FormatSpeedWide(2.5 * 1024 * 1024) == L"2.5 MB/s",
        "2.5 MB reads 2.5 MB/s");

  Check(overlay::NetworkModeFromMessage(0) ==
            overlay::NetworkMetricMode::kDownloadOnly,
        "0 is download only");
  Check(overlay::NetworkModeFromMessage(1) ==
            overlay::NetworkMetricMode::kUploadOnly,
        "1 is upload only");
  Check(overlay::NetworkModeFromMessage(2) == overlay::NetworkMetricMode::kBoth,
        "2 is both");
  Check(overlay::NetworkModeFromMessage(99) == overlay::NetworkMetricMode::kBoth,
        "an unknown value keeps both");

  overlay::LayoutInput in;
  in.cpu_percent = 30;
  in.ram_percent = 40;
  in.net_down_bps = 2.5 * 1024 * 1024;
  in.net_up_bps = 430080;

  const overlay::Layout both = overlay::WideLayout(in);
  Check(both.height == 92, "the wide bar made room for the speed line");
  int arrows = 0;
  bool saw_down = false;
  bool saw_up = false;
  for (const auto& run : both.runs) {
    if (run.text.rfind(L"\u2193", 0) == 0) {
      ++arrows;
      saw_down = run.text.find(L"2.5 MB/s") != std::wstring::npos;
    }
    if (run.text.rfind(L"\u2191", 0) == 0) {
      ++arrows;
      saw_up = run.text.find(L"420 KB/s") != std::wstring::npos;
    }
  }
  Check(arrows == 2, "both directions draw one line each");
  Check(saw_down, "the download line carries its own rate");
  Check(saw_up, "the upload line carries its own rate");
  CheckLayout(both, "wide with network speed");

  overlay::LayoutInput download = in;
  download.network_metric_mode = overlay::NetworkMetricMode::kDownloadOnly;
  const overlay::Layout down_layout = overlay::WideLayout(download);
  Check(down_layout.runs.size() == both.runs.size() - 1,
        "download only draws one speed line");
  CheckLayout(down_layout, "wide download only");

  overlay::LayoutInput upload = in;
  upload.network_metric_mode = overlay::NetworkMetricMode::kUploadOnly;
  const overlay::Layout up_layout = overlay::WideLayout(upload);
  Check(up_layout.runs.size() == both.runs.size() - 1,
        "upload only draws one speed line");
  CheckLayout(up_layout, "wide upload only");

  // The expanded panel keeps its size and carries the line as well.
  const overlay::Layout expanded = overlay::ExpandedLayout(in);
  Check(expanded.height == 186, "the expanded panel keeps its height");
  int expanded_arrows = 0;
  for (const auto& run : expanded.runs) {
    if (run.text.rfind(L"\u2193", 0) == 0 ||
        run.text.rfind(L"\u2191", 0) == 0) {
      ++expanded_arrows;
    }
  }
  Check(expanded_arrows == 2, "the expanded panel carries both speeds");
  CheckLayout(expanded, "expanded with network speed");

  // The compact square is not where speed goes: it is the handle, and it keeps
  // exactly the two lines it had.
  overlay::LayoutInput square = in;
  square.widget_metric = overlay::WidgetMetric::kCpu;
  Check(overlay::CompactLayout(square).runs.size() == 2,
        "the compact square carries no speed line");
}


// The compact square's own speed line: off by default in the layout, and when it
// is on the square grows by exactly that line, keeps its 96 px width, and the
// two rates sit side by side without touching.
void TestCompactNetworkSpeedSwitch() {
  using G = overlay::CompactGeometry;

  // The compact format, including both boundaries where it changes shape.
  Check(overlay::FormatSpeedCompact(0) == L"0", "nothing moving reads 0");
  Check(overlay::FormatSpeedCompact(-9) == L"0", "a negative reads 0");
  Check(overlay::FormatSpeedCompact(1023) == L"0",
        "under a kilobyte still reads 0");
  Check(overlay::FormatSpeedCompact(1024) == L"1K",
        "a kilobyte switches to K");
  Check(overlay::FormatSpeedCompact(32768) == L"32K", "32 KB reads 32K");
  Check(overlay::FormatSpeedCompact(430080) == L"420K", "420 KB reads 420K");
  Check(overlay::FormatSpeedCompact(762 * 1024) == L"762K",
        "762 KB reads 762K");
  Check(overlay::FormatSpeedCompact(1024.0 * 1024.0 - 1) == L"1024K",
        "a byte under a megabyte is still K");
  Check(overlay::FormatSpeedCompact(1024.0 * 1024.0) == L"1.0M",
        "a megabyte switches to M");
  Check(overlay::FormatSpeedCompact(1.6 * 1024 * 1024) == L"1.6M",
        "1.6 MB reads 1.6M");

  overlay::LayoutInput off;
  off.cpu_percent = 30;
  off.ram_percent = 40;
  off.net_down_bps = 2.5 * 1024 * 1024;
  off.net_up_bps = 430080;
  const overlay::Layout square_off = overlay::CompactLayout(off);
  Check(square_off.height == G::kHeight, "with the switch off the square is 96");
  Check(square_off.width == G::kWindow, "the width is 96 either way");
  Check(square_off.runs.size() == 4, "with the switch off there is no speed line");
  CheckLayout(square_off, "compact without the speed line");

  overlay::LayoutInput on = off;
  on.show_compact_speed = true;
  const overlay::Layout square_on = overlay::CompactLayout(on);
  Check(square_on.width == G::kWindow, "the compact square keeps its width");
  Check(square_on.height == G::kHeightWithSpeed,
        "with the switch on it grows by the speed row only");
  Check(square_on.height - square_off.height ==
            G::kHeightWithSpeed - G::kHeight,
        "the growth is the row, and the width does not change");
  Check(square_on.width == square_off.width,
        "the square never gets wider to fit the rates");
  Check(square_on.runs.size() == square_off.runs.size() + 2,
        "both directions draw one line each");
  int arrows = 0;
  for (const auto& run : square_on.runs) {
    if (run.text.rfind(L"\u2193", 0) == 0 || run.text.rfind(L"\u2191", 0) == 0) {
      ++arrows;
      Check(run.px == G::kSpeedTextPx, "the speed line uses the small type");
      Check(run.text.find(L"2.5M") != std::wstring::npos ||
                run.text.find(L"420K") != std::wstring::npos,
            "the compact line carries the number and its one letter");
    }
  }
  Check(arrows == 2, "the compact square carries both rates");
  CheckLayout(square_on, "compact with the speed line");

  overlay::LayoutInput download = on;
  download.network_metric_mode = overlay::NetworkMetricMode::kDownloadOnly;
  Check(overlay::CompactLayout(download).runs.size() ==
            square_on.runs.size() - 1,
        "the compact line follows the mode as well");
  overlay::LayoutInput upload = on;
  upload.network_metric_mode = overlay::NetworkMetricMode::kUploadOnly;
  CheckLayout(overlay::CompactLayout(upload), "compact upload only");

  // The open widget follows its own switch and gives the room back when off.
  overlay::LayoutInput open_off = off;
  open_off.show_expanded_speed = false;
  const overlay::Layout wide_off = overlay::WideLayout(open_off);
  Check(wide_off.height == 74,
        "with its switch off the wide bar is back to the two-row height");
  for (const auto& run : wide_off.runs) {
    Check(run.text.rfind(L"\u2193", 0) != 0 && run.text.rfind(L"\u2191", 0) != 0,
          "the wide bar draws no speed line when it is off");
  }
  CheckLayout(wide_off, "wide without the speed line");
}


// The guarantee the parent asked for: in every state, in every mode, with and
// without the speed row, every run sits inside the safe inner rect. That rect is
// the padding, plus the corner arcs of the twenty pixel radius, so a run that is
// ever moved too close to a corner fails here instead of being clipped on screen.
void TestEveryRunStaysInsideTheSafeBounds() {
  const int radius = 20;
  const int states = 5;
  const char* names[states] = {"compact off", "compact on", "wide off",
                               "wide on", "expanded"};
  const overlay::NetworkMetricMode modes[3] = {
      overlay::NetworkMetricMode::kDownloadOnly,
      overlay::NetworkMetricMode::kUploadOnly,
      overlay::NetworkMetricMode::kBoth};
  const overlay::WidgetMetric metrics[3] = {overlay::WidgetMetric::kCpu,
                                            overlay::WidgetMetric::kMemory,
                                            overlay::WidgetMetric::kBoth};

  for (int s = 0; s < states; ++s) {
    for (int m = 0; m < 3; ++m) {
      for (int w = 0; w < 3; ++w) {
        overlay::LayoutInput in;
        in.network_metric_mode = modes[m];
        in.widget_metric = metrics[w];
        in.net_down_bps = 2.5 * 1024 * 1024;
        in.net_up_bps = 430080;
        in.cpu_percent = 55;
        in.ram_percent = 65;
        in.c_free_gb = 42.5;
        in.toast = L"";
        in.app1 = L"chrome.exe";
        in.app2 = L"Code.exe";
        in.app1_mb = 812;
        in.app2_mb = 640;
        in.show_compact_speed = false;
        in.show_expanded_speed = false;

        overlay::Layout layout;
        switch (s) {
          case 0:
            layout = overlay::CompactLayout(in);
            break;
          case 1:
            in.show_compact_speed = true;
            layout = overlay::CompactLayout(in);
            break;
          case 2:
            layout = overlay::WideLayout(in);
            break;
          case 3:
            in.show_expanded_speed = true;
            layout = overlay::WideLayout(in);
            break;
          default:
            in.show_expanded_speed = true;
            layout = overlay::ExpandedLayout(in);
            break;
        }

        const int pad = (s <= 1) ? overlay::CompactGeometry::kPad : 12;
        for (const auto& run : layout.runs) {
          const overlay::RunBounds b = overlay::BoundsOf(run);
          const std::string label = std::string(names[s]) + " mode " +
                                    std::to_string(m) + " metric " +
                                    std::to_string(w);
          Check(overlay::InsideRoundedBounds(b, layout.width, layout.height,
                                             radius, pad),
                label + ": every run inside the safe inner bounds");
        }
        // The same rule, proven to be a real test: a run nudged into the corner
        // must fail it.
        overlay::RunBounds corner{2, 2, 20, 18};
        Check(!overlay::InsideRoundedBounds(corner, 96, 116, radius, pad),
              "a run in the corner is rejected by the safe bounds");
      }
    }
  }
}


// The expand/collapse arrow is the button the report is about: pressing it in
// the open widget must collapse the widget, never hide it. These are the exact
// rects the window procedure uses, held here so a future layout change cannot
// move a control on top of another one.
void TestTheOpenWidgetsButtonsDoNotOverlap() {
  struct Case {
    const char* name;
    int width;
    bool expanded;
  };
  const Case cases[2] = {{"expanded panel", 268, true}, {"wide bar", 252, false}};

  for (const Case& c : cases) {
    const overlay::OverlayControl boost =
        overlay::ControlAt(c.width - 52, 36, c.width, c.expanded);
    const overlay::OverlayControl expand =
        overlay::ControlAt(c.width - 19, 36, c.width, c.expanded);
    const overlay::OverlayControl hide =
        overlay::ControlAt(c.width - 35, 89, c.width, c.expanded);

    Check(boost == overlay::OverlayControl::kBoost,
          std::string(c.name) + ": the boost button's centre is the boost");
    Check(expand == overlay::OverlayControl::kExpand,
          std::string(c.name) +
              ": the arrow's centre is the arrow, not the hide button");
    if (c.expanded) {
      Check(hide == overlay::OverlayControl::kHide,
            std::string(c.name) + ": the hide button's centre is hide");
    } else {
      Check(hide == overlay::OverlayControl::kNone,
            std::string(c.name) + ": a hidden hide button cannot be pressed");
    }

    // No two controls may share a pixel: every point of the widget resolves to
    // at most one of them, which is what makes the order in ControlAt safe.
    for (int y = 0; y < 110; ++y) {
      for (int x = c.width - 90; x < c.width; ++x) {
        int hits = 0;
        if (overlay::ControlAt(x, y, c.width, c.expanded) !=
            overlay::OverlayControl::kNone) {
          ++hits;
        }
        const bool in_boost =
            overlay::PointInControl(x, y, c.width - 70, 16, c.width - 34, 56);
        const bool in_expand =
            overlay::PointInControl(x, y, c.width - 30, 16, c.width - 8, 56);
        const bool in_hide =
            c.expanded && overlay::PointInControl(x, y, c.width - 58, 79,
                                                  c.width - 12, 99);
        const int rects = (in_boost ? 1 : 0) + (in_expand ? 1 : 0) +
                          (in_hide ? 1 : 0);
        if (rects > 1) ++hits;
        if (hits > 1) {
          Check(false, std::string(c.name) +
                           ": a point resolves to more than one control");
          return;
        }
      }
    }
    Check(true, std::string(c.name) + ": no two controls overlap");
  }

  // And the state the report describes: with the panel open, the arrow's click
  // must not resolve to hide, which is what closed the whole widget.
  Check(overlay::ControlAt(268 - 19, 36, 268, true) !=
            overlay::OverlayControl::kHide,
        "the arrow never resolves to the hide button");
}


// The panel's Hide button collapses the panel; it does not hide the widget.
// This is the assertion that would have caught the report: the button resolved
// to the right control all along, but what that control did was wrong.
void TestHideCollapsesThePanel() {
  using overlay::ControlAction;
  using overlay::OverlayControl;

  Check(overlay::ActionFor(OverlayControl::kHide) == ControlAction::kCollapse,
        "the Hide button collapses the panel");
  Check(overlay::ActionFor(OverlayControl::kExpand) ==
            ControlAction::kTogglePanel,
        "the arrow still toggles the panel");
  Check(overlay::ActionFor(OverlayControl::kBoost) == ControlAction::kPurge,
        "the boost button still purges");
  Check(overlay::ActionFor(OverlayControl::kNone) == ControlAction::kNone,
        "empty space does nothing");

  // Nothing on the widget hides it: the action set has no hide in it at all,
  // and every control the panel can reach maps to one of the four known acts.
  for (const OverlayControl control : {OverlayControl::kNone,
                                       OverlayControl::kBoost,
                                       OverlayControl::kExpand,
                                       OverlayControl::kHide}) {
    const ControlAction action = overlay::ActionFor(control);
    Check(action == ControlAction::kNone || action == ControlAction::kPurge ||
              action == ControlAction::kTogglePanel ||
              action == ControlAction::kCollapse,
          "every control maps to a known action");
  }

  // The panel's Hide button, by its own centre, collapses rather than hides.
  const OverlayControl hide = overlay::ControlAt(268 - 35, 89, 268, true);
  Check(hide == OverlayControl::kHide, "the hide centre is the hide button");
  Check(overlay::ActionFor(hide) == ControlAction::kCollapse,
        "pressing it collapses the panel and leaves the widget visible");

  // And with the panel closed, that same point is not a control at all, so a
  // collapsed widget cannot be hidden by a stray click there.
  Check(overlay::ControlAt(268 - 35, 89, 268, false) == OverlayControl::kNone,
        "the collapsed widget has no hide button");
}

}  // namespace

int main() {
  TestGlassBody();
  TestBars();
  TestTextCoverage();
  TestZeroAlphaFillIsInvisible();
  TestTextHasNoHalo();
  TestCompactLayoutFits();
  TestCompactLayoutFollowsTheMetricSetting();
  TestLayoutsAreClean();
  TestGlassFillsTheWindowAtAnyScale();
  TestWholeFrame();
  TestLayerModes();
  TestAnimatedSizeStaysInsideItsEnds();
  TestAnimatedGrowEndpoints();
  TestFrameQuestions();
  TestDragHelpers();
  TestHoverTiming();
  TestHoverTickKeepsTheAnimationRunning();
  TestCompactSquareDrags();
  TestNetworkSpeedLine();
  TestCompactNetworkSpeedSwitch();
  TestEveryRunStaysInsideTheSafeBounds();
  TestTheOpenWidgetsButtonsDoNotOverlap();
  TestHideCollapsesThePanel();

  if (g_failures == 0) {
    std::printf("overlay compositor: %d checks passed\n", g_checks);
    return 0;
  }
  std::printf("overlay compositor: %d of %d checks failed\n", g_failures,
              g_checks);
  return 1;
}
