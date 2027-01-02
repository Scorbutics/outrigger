// MotuSkia.h on Skia's C++ API. See the header for what each call draws.
#include "MotuSkia.h"

#include <cctype>
#include <cmath>
#include <cstdio>
#include <vector>

#include "include/core/SkCanvas.h"
#include "include/core/SkColorFilter.h"
#include "include/codec/SkCodec.h"
#include "include/codec/SkEncodedOrigin.h"
#ifdef MOTU_SKIA_SVG
#include "include/core/SkStream.h"
#include "modules/skunicode/include/SkUnicode.h"
#include "modules/skunicode/include/SkUnicode_icu.h"
#include "modules/skresources/include/SkResources.h"
#include "modules/svg/include/SkSVGDOM.h"
#include "modules/svg/include/SkSVGSVG.h"
#endif
#include "include/codec/SkJpegDecoder.h"
#include "include/codec/SkPngDecoder.h"
#include "include/codec/SkBmpDecoder.h"
#include "include/codec/SkGifDecoder.h"
#include "include/codec/SkIcoDecoder.h"
#include "include/codec/SkWebpDecoder.h"
#include <mutex>
#include <string>
#include <algorithm>
#include <string_view>
#include <unordered_map>
#include "include/core/SkColorSpace.h"
#include "include/core/SkData.h"
#include "include/core/SkFont.h"
#include "include/core/SkFontArguments.h"
#include "include/core/SkFontMgr.h"
#include "include/core/SkImage.h"
#include "include/core/SkImageFilter.h"
#include "include/core/SkPaint.h"
#include "include/core/SkPath.h"
#include "include/core/SkPathBuilder.h"
#include "include/core/SkRRect.h"
#include "include/core/SkStream.h"
#include "include/core/SkShader.h"
#include "include/core/SkSurface.h"
#include "include/core/SkTextBlob.h"
#include "include/core/SkTypeface.h"
#include "include/effects/SkGradientShader.h"
#include "include/encode/SkPngEncoder.h"
#include "include/core/SkPixmap.h"
#include <cstdlib>
#include <cstring>
#include "include/effects/SkImageFilters.h"
#include "include/ports/SkFontMgr_empty.h"
#include "include/utils/SkParsePath.h"

struct motu_sk_surface {
    sk_sp<SkSurface> surface;
    float scale;
    /// Rows this surface draws on, when it shares another's pixels (`motu_sk_surface_rows`); empty: all.
    SkIRect rows;
    /// What each open `begin` draws on: the surface itself (null), or the canvas of a shadow's caster.
    struct Layer { sk_sp<SkSurface> caster; bool shadow; SkIPoint origin; SkColor4f color; float sigma; SkIPoint offset;
                   /// Where the picture's first pixel is on it.
                   SkVector device; };
    std::vector<Layer> layers;
};

struct motu_sk_typeface {
    sk_sp<SkTypeface> typeface;
    /// Bold is asked of a font that has only its regular (the fallback for Chinese): its strokes are thickened.
    bool embolden = false;
    /// Asked italic of a file that is upright: its letters are leaned.
    bool slant = false;
};

namespace {

SkColor4f color4(const float c[4]) { return {c[0], c[1], c[2], c[3]}; }

SkCanvas *canvas(motu_sk_surface *s) {
    auto &on = !s->layers.empty() && s->layers.back().caster ? s->layers.back().caster : s->surface;
    return on->getCanvas();
}

/// A layer opened on what is drawn on now.
void open_layer(motu_sk_surface *s) {
    s->layers.push_back({s->layers.empty() ? nullptr : s->layers.back().caster, false, {}, {}, 0, {},
                         s->layers.empty() ? SkVector{0, 0} : s->layers.back().device});
}

/// The picture's own pixels, on what is drawn on now.
SkMatrix device(motu_sk_surface *s) {
    return s->layers.empty() ? SkMatrix::I() : SkMatrix::Translate(s->layers.back().device);
}

/// Skia's paths from the snapshot's SVG data; empty when it cannot be read.
std::optional<SkPath> path(const char *svg, bool even_odd) {
    auto p = SkParsePath::FromSVGString(svg);
    if (!p) return std::nullopt;
    p->setFillType(even_odd ? SkPathFillType::kEvenOdd : SkPathFillType::kWinding);
    return p;
}

SkPath polygons(const float *xy, const int *sizes, int count, bool even_odd) {
    SkPathBuilder b(even_odd ? SkPathFillType::kEvenOdd : SkPathFillType::kWinding);
    for (int i = 0; i < count; i++) {
        int n = sizes[i];
        if (n < 3) { xy += 2 * n; continue; }
        b.moveTo(xy[0], xy[1]);
        for (int j = 1; j < n; j++) b.lineTo(xy[2 * j], xy[2 * j + 1]);
        b.close();
        xy += 2 * n;
    }
    return b.detach();
}

/// A paint for a fill: its colour or gradient, `opacity` over it, antialiased, not dithered.
SkPaint paint(const motu_sk_shading *s, float opacity) {
    SkPaint p;
    p.setAntiAlias(true);
    // One stop is its colour everywhere, whatever the geometry (a gradient whose two ends meet included).
    if (s->kind != 0 && s->count == 1) {
        SkColor4f c = color4(s->colors);
        c.fA *= opacity;
        p.setColor(c);
        return p;
    }
    if (s->kind == 0 || s->count == 0) {
        SkColor4f c = color4(s->solid);
        c.fA *= opacity;
        p.setColor(c);
        return p;
    }
    if (s->kind == 4) {
        int columns = s->columns, rows = s->count / columns;
        SkImageInfo info = SkImageInfo::Make(columns, rows, kRGBA_F32_SkColorType, kPremul_SkAlphaType);
        auto image = SkImages::RasterFromPixmapCopy(SkPixmap(info, s->colors, size_t(columns) * 16));
        const float *m = s->locations;
        SkMatrix place;
        place.setAll(m[0] / columns, m[2] / rows, m[4], m[1] / columns, m[3] / rows, m[5], 0, 0, 1);
        if (image) p.setShader(image->makeShader(SkTileMode::kClamp, SkTileMode::kClamp, SkSamplingOptions(SkFilterMode::kLinear), &place));
        p.setAlphaf(opacity);
        return p;
    }
    std::vector<SkColor4f> colors(s->count);
    std::vector<float> positions(s->locations, s->locations + s->count);
    for (int i = 0; i < s->count; i++) colors[i] = color4(s->colors + 4 * i);
    // Stops interpolated as given (not premultiplied), clamped past either end, as the raster does.
    SkGradientShader::Interpolation unpremul;
    sk_sp<SkShader> shader;
    switch (s->kind) {
    case 1: {
        SkPoint pts[2] = {{s->x0, s->y0}, {s->x1, s->y1}};
        shader = SkGradientShader::MakeLinear(pts, colors.data(), nullptr, positions.data(), s->count,
                                              SkTileMode::kClamp, unpremul, nullptr);
        break;
    }
    case 2: {
        // An ellipse: a circle of the horizontal radius, its vertical axis scaled by `aspect`.
        SkMatrix m = SkMatrix::Scale(1, s->aspect > 0 ? s->aspect : 1);
        m.postTranslate(s->x0, s->y0);
        // Equal radii are left equal: Skia draws that degenerate cone as the raster does (the first
        // colour inside the radius, the last outside); a nudge apart is a thin cone it mis-draws.
        float r0 = s->r0, r1 = s->r1;
        shader = SkGradientShader::MakeTwoPointConical({0, 0}, r0, {0, 0}, r1, colors.data(), nullptr,
                                                       positions.data(), s->count, SkTileMode::kClamp, unpremul, &m);
        break;
    }
    case 3: {
        // Clockwise from a0 over (a1 - a0): a sweep from 0 in a frame turned to a0, mirrored when the
        // span runs the other way.
        float span = s->a1 - s->a0;
        float degrees = std::fabs(span) * 180.f / float(M_PI);
        if (degrees <= 0) degrees = 1e-4f;
        SkMatrix m;
        if (span < 0) m.setScale(1, -1);
        m.postRotate(s->a0 * 180.f / float(M_PI));
        m.postTranslate(s->x0, s->y0);
        shader = SkGradientShader::MakeSweep(0, 0, colors.data(), nullptr, positions.data(), s->count,
                                             SkTileMode::kClamp, 0, degrees, unpremul, &m);
        break;
    }
    }
    p.setShader(shader);
    p.setAlphaf(opacity);
    return p;
}

/// The coverage as an alpha-only image.
sk_sp<SkImage> coverage(int width, int height, const uint8_t *values) {
    SkImageInfo info = SkImageInfo::MakeA8(width, height);
    return SkImages::RasterFromPixmapCopy(SkPixmap(info, values, size_t(width)));
}

}  // namespace

extern "C" {

namespace {
// Glyph coverage as the font rasterizer gives it, no contrast or gamma on top: text weighs what
// MotuRaster's FreeType coverage weighs.
const SkSurfaceProps kProps(0, kUnknown_SkPixelGeometry, 0, 1);
}

motu_sk_surface *motu_sk_surface_raster(int width, int height, float scale, const float background[4]) {
    SkImageInfo info = SkImageInfo::Make(width > 0 ? width : 1, height > 0 ? height : 1, kRGBA_8888_SkColorType,
                                         kPremul_SkAlphaType);
    auto surface = SkSurfaces::Raster(info, &kProps);
    if (!surface) return nullptr;
    surface->getCanvas()->clear(color4(background));
    surface->getCanvas()->scale(scale, scale);
    return new motu_sk_surface{surface, scale, SkIRect::MakeEmpty()};
}

motu_sk_surface *motu_sk_surface_rows(motu_sk_surface *base, int y, int height) {
    SkPixmap pixmap;
    if (!base->surface->peekPixels(&pixmap)) return nullptr;
    auto surface = SkSurfaces::WrapPixels(pixmap, &kProps);
    if (!surface) return nullptr;
    SkIRect rows = SkIRect::MakeXYWH(0, y, pixmap.width(), height);
    // Below every save: no restore takes it away.
    surface->getCanvas()->clipIRect(rows);
    surface->getCanvas()->scale(base->scale, base->scale);
    return new motu_sk_surface{surface, base->scale, rows};
}

void motu_sk_surface_free(motu_sk_surface *s) { delete s; }

void motu_sk_surface_read_rgb(motu_sk_surface *s, uint8_t *out) {
    int w = s->surface->width(), h = s->surface->height();
    std::vector<uint8_t> rgba(size_t(w) * h * 4);
    SkImageInfo info = SkImageInfo::Make(w, h, kRGBA_8888_SkColorType, kUnpremul_SkAlphaType);
    s->surface->readPixels(info, rgba.data(), size_t(w) * 4, 0, 0);
    for (size_t i = 0, n = size_t(w) * h; i < n; i++) {
        out[i * 3] = rgba[i * 4];
        out[i * 3 + 1] = rgba[i * 4 + 1];
        out[i * 3 + 2] = rgba[i * 4 + 2];
    }
}

void motu_sk_surface_read_rgba(motu_sk_surface *s, int x, int y, int width, int height, uint8_t *out) {
    SkImageInfo info = SkImageInfo::Make(width, height, kRGBA_8888_SkColorType, kUnpremul_SkAlphaType);
    s->surface->readPixels(info, out, size_t(width) * 4, x, y);
}

void motu_sk_save(motu_sk_surface *s) { canvas(s)->save(); }
void motu_sk_restore(motu_sk_surface *s) { canvas(s)->restore(); }
void motu_sk_concat(motu_sk_surface *s, const float m[6]) {
    canvas(s)->concat(SkMatrix::MakeAll(m[0], m[2], m[4], m[1], m[3], m[5], 0, 0, 1));
}

void motu_sk_project(motu_sk_surface *s, const float m[9]) {
    canvas(s)->concat(SkMatrix::MakeAll(m[0], m[3], m[6], m[1], m[4], m[7], m[2], m[5], m[8]));
}

bool motu_sk_clip_path(motu_sk_surface *s, const char *svg, bool even_odd) {
    auto p = path(svg, even_odd);
    if (!p) return false;
    canvas(s)->clipPath(*p, SkClipOp::kIntersect, true);
    return true;
}

void motu_sk_fill_shape(motu_sk_surface *s, int shape, float x, float y, float width, float height, float radius,
                        const motu_sk_shading *shading, float opacity) {
    if (opacity <= 0 || width <= 0 || height <= 0) return;
    if (shading->kind == 0 && shading->solid[3] <= 0) return;
    SkRect r = SkRect::MakeXYWH(x, y, width, height);
    SkPaint p = paint(shading, opacity);
    switch (shape) {
    case 1:
        if (radius > 0) {
            canvas(s)->drawRRect(SkRRect::MakeRectXY(r, radius, radius), p);
            break;
        }
        [[fallthrough]];
    case 0:
        canvas(s)->drawRect(r, p);
        break;
    case 2:
        canvas(s)->drawOval(r, p);
        break;
    }
}

bool motu_sk_fill_path(motu_sk_surface *s, const char *svg, bool even_odd, const motu_sk_shading *shading,
                       float opacity) {
    auto p = path(svg, even_odd);
    if (!p) return false;
    if (opacity <= 0) return true;
    canvas(s)->drawPath(*p, paint(shading, opacity));
    return true;
}

void motu_sk_fill_polygons(motu_sk_surface *s, const float *xy, const int *sizes, int count, bool even_odd,
                           const motu_sk_shading *shading, float opacity) {
    if (opacity <= 0 || count <= 0) return;
    if (shading->kind == 0 && shading->solid[3] <= 0) return;
    canvas(s)->drawPath(polygons(xy, sizes, count, even_odd), paint(shading, opacity));
}

void motu_sk_clip_polygons(motu_sk_surface *s, const float *xy, const int *sizes, int count, bool even_odd) {
    canvas(s)->clipPath(polygons(xy, sizes, count, even_odd), SkClipOp::kIntersect, true);
}

void motu_sk_fill_coverage(motu_sk_surface *s, int x, int y, int width, int height, const uint8_t *values,
                           const motu_sk_shading *shading, float opacity) {
    if (opacity <= 0 || width <= 0 || height <= 0) return;
    if (shading->kind == 0 && shading->solid[3] <= 0) return;
    auto mask = coverage(width, height, values);
    if (!mask) return;
    SkPaint p = paint(shading, opacity);
    // An alpha-only image drawn with a paint is the paint's colour (or shader) through its alpha. The
    // shader is read in the image's own pixels: its points scaled to device pixels, moved to the
    // image's corner.
    if (auto shader = p.refShader()) {
        SkMatrix m = SkMatrix::Scale(s->scale, s->scale);
        m.postTranslate(-float(x), -float(y));
        p.setShader(shader->makeWithLocalMatrix(m));
    }
    SkCanvas *k = canvas(s);
    k->save();
    k->setMatrix(device(s));
    k->drawImage(mask, x, y, SkSamplingOptions(), &p);
    k->restore();
}

void motu_sk_clip_coverage(motu_sk_surface *s, int x, int y, int width, int height, const uint8_t *values) {
    SkCanvas *k = canvas(s);
    auto mask = width > 0 && height > 0 ? coverage(width, height, values) : nullptr;
    SkMatrix points = k->getLocalToDeviceAs3x3();
    k->setMatrix(device(s));
    if (mask) {
        // Nothing outside the mask's box: decal.
        k->clipShader(mask->makeShader(SkTileMode::kDecal, SkTileMode::kDecal, SkSamplingOptions(),
                                       SkMatrix::Translate(x, y)));
    } else {
        k->clipRect(SkRect::MakeEmpty());
    }
    k->setMatrix(points);
}

void motu_sk_clip_pixels(motu_sk_surface *s, int x, int y, int width, int height) {
    SkCanvas *k = canvas(s);
    SkMatrix points = k->getLocalToDeviceAs3x3();
    k->setMatrix(device(s));
    k->clipIRect(SkIRect::MakeXYWH(x, y, width, height));
    k->setMatrix(points);
}

void motu_sk_composite(motu_sk_surface *s, int x, int y, int width, int height, const uint8_t *rgba) {
    if (width <= 0 || height <= 0) return;
    SkImageInfo info = SkImageInfo::Make(width, height, kRGBA_8888_SkColorType, kPremul_SkAlphaType);
    auto image = SkImages::RasterFromPixmapCopy(SkPixmap(info, rgba, size_t(width) * 4));
    if (!image) return;
    SkCanvas *k = canvas(s);
    k->save();
    k->setMatrix(device(s));
    k->drawImage(image, x, y, SkSamplingOptions(), nullptr);
    k->restore();
}

namespace {

/// The shadows blurred lately, each by its caster's pixels: a picture drawn again, or moved by whole pixels,
/// casts the one it had. Blurring is most of what a page of photographs costs.
struct KeptShadow { uint64_t a, b; int width, height; SkColor4f color; float sigma; sk_sp<SkImage> image; SkIPoint at; uint64_t used; };

sk_sp<SkImage> shadow_of(const sk_sp<SkSurface> &whole, const SkColor4f &color, float sigma, SkIPoint *at) {
    static std::mutex lock;
    static std::vector<KeptShadow> kept;
    static uint64_t clock = 0;
    constexpr size_t most = 64 << 20;
    SkPixmap all, pixels;
    if (!whole->peekPixels(&all)) return nullptr;
    // Only where something is drawn: most of a photograph's own size is cropped away, or beside the screen.
    SkIRect held = SkIRect::MakeEmpty();
    for (int y = 0; y < all.height(); y++) {
        const uint32_t *row = all.addr32(0, y);
        int left = 0, right = all.width();
        while (left < right && !row[left]) left++;
        if (left == right) continue;
        while (!row[right - 1]) right--;
        held.join(SkIRect::MakeLTRB(left, y, right, y + 1));
    }
    if (held.isEmpty() || !all.extractSubset(&pixels, held)) return nullptr;
    const int w = pixels.width(), h = pixels.height();
    uint64_t a = 0xcbf29ce484222325, b = 0x9e3779b97f4a7c15;
    for (int y = 0; y < h; y++) {
        const uint32_t *row = pixels.addr32(0, y);
        for (int x = 0; x < w; x++) {
            a = (a ^ row[x]) * 0x100000001b3;
            b = (b + row[x]) * 0xff51afd7ed558ccd;
            b ^= b >> 32;
        }
    }
    {
        std::lock_guard<std::mutex> guard(lock);
        for (auto &k : kept) {
            if (k.a == a && k.b == b && k.width == w && k.height == h && k.color == color && k.sigma == sigma) {
                k.used = ++clock;
                *at = k.at + held.topLeft();
                return k.image;
            }
        }
    }
    auto filter = SkImageFilters::DropShadowOnly(0, 0, sigma, sigma, color, nullptr, nullptr);
    const int reach = int(std::ceil(3 * sigma)) + 2;
    SkIRect subset;
    SkIPoint offset;
    auto image = SkImages::MakeWithFilter(whole->makeImageSnapshot(held), filter.get(), SkIRect::MakeWH(w, h),
                                          SkIRect::MakeLTRB(-reach, -reach, w + reach, h + reach), &subset, &offset);
    if (!image) return nullptr;
    image = image->makeSubset(nullptr, subset, {});
    if (!image) return nullptr;
    *at = offset + held.topLeft();
    std::lock_guard<std::mutex> guard(lock);
    kept.push_back({a, b, w, h, color, sigma, image, offset, ++clock});
    size_t bytes = 0;
    for (auto &k : kept) bytes += size_t(k.image->width()) * k.image->height() * 4;
    while (bytes > most && kept.size() > 1) {
        auto oldest = std::min_element(kept.begin(), kept.end(), [](auto &x, auto &y) { return x.used < y.used; });
        bytes -= size_t(oldest->image->width()) * oldest->image->height() * 4;
        kept.erase(oldest);
    }
    return image;
}

} // namespace

void motu_sk_begin_shadow(motu_sk_surface *s, const float color[4], float sigma, float dx, float dy,
                          float x, float y, float width, float height) {
    // The layer is where the caster draws (a point more for its antialiased edge), not the whole
    // picture: the blur runs over that area, and the shadow still reaches as far as it spreads.
    SkRect bounds = SkRect::MakeXYWH(x - 1, y - 1, width + 2, height + 2);
    const SkMatrix m = canvas(s)->getTotalMatrix();
    const SkPoint moved = {dx * m.getScaleX(), dy * m.getScaleY()};
    // A large caster, upright and moved by whole pixels: its shadow is kept (`shadow_of`).
    if (width > 0 && height > 0 && sigma > 0 && m.isScaleTranslate() && m.getScaleX() == m.getScaleY() && m.getScaleX() > 0
        && std::abs(moved.x() - std::round(moved.x())) < 1e-3 && std::abs(moved.y() - std::round(moved.y())) < 1e-3) {
        SkIRect at = m.mapRect(bounds).roundOut();
        // None of it where this surface draws (a page beside the one shown): what casts it is not drawn either.
        const int reach = int(std::ceil(3 * sigma * m.getScaleX())) + 2;
        SkRect reached = SkRect::Make(at.makeOffset(int(std::round(moved.x())), int(std::round(moved.y())))).makeOutset(reach, reach);
        SkMatrix back;
        if (m.invert(&back) && canvas(s)->quickReject(back.mapRect(reached))) {
            canvas(s)->save();
            canvas(s)->clipRect(SkRect::MakeEmpty());
            open_layer(s);
            return;
        }
        // Larger than a screen (a photograph at its own size, cropped to its frame): only what is near enough to be seen
        // casts a shadow that is.
        if (int64_t(at.width()) * at.height() > 2048 * 2048) {
            SkIRect near = canvas(s)->getDeviceClipBounds().makeOffset(-int(std::round(moved.x())), -int(std::round(moved.y()))).makeOutset(reach, reach);
            if (!at.intersect(near)) at = SkIRect::MakeXYWH(at.x(), at.y(), 1, 1);
        }
        const int64_t area = int64_t(at.width()) * at.height();
        if (area >= 128 * 128 && area <= 4096 * 4096) {
            if (auto caster = SkSurfaces::Raster(SkImageInfo::MakeN32Premul(at.width(), at.height()))) {
                SkMatrix own = m;
                own.postTranslate(-at.x(), -at.y());
                caster->getCanvas()->setMatrix(own);
                s->layers.push_back({caster, true, {at.x(), at.y()}, color4(color), sigma * m.getScaleX(),
                                     {int(std::round(moved.x())), int(std::round(moved.y()))},
                                     (s->layers.empty() ? SkVector{0, 0} : s->layers.back().device) - SkVector{float(at.x()), float(at.y())}});
                return;
            }
        }
    }
    SkPaint layer;
    layer.setImageFilter(SkImageFilters::DropShadowOnly(dx, dy, sigma, sigma, color4(color), nullptr, nullptr));
    canvas(s)->saveLayer(width > 0 && height > 0 ? &bounds : nullptr, &layer);
    open_layer(s);
}

void motu_sk_begin_blur(motu_sk_surface *s, float sigma, float x, float y, float width, float height) {
    SkPaint layer;
    layer.setImageFilter(SkImageFilters::Blur(sigma, sigma, nullptr));
    SkRect bounds = SkRect::MakeXYWH(x - 1, y - 1, width + 2, height + 2);
    canvas(s)->saveLayer(width > 0 && height > 0 ? &bounds : nullptr, &layer);
    open_layer(s);
}

void motu_sk_begin_blend(motu_sk_surface *s, int mode) {
    // In CGBlendMode's order, from the normal one.
    static const SkBlendMode modes[] = {
        SkBlendMode::kSrcOver, SkBlendMode::kMultiply, SkBlendMode::kScreen, SkBlendMode::kOverlay,
        SkBlendMode::kDarken, SkBlendMode::kLighten, SkBlendMode::kColorDodge, SkBlendMode::kColorBurn,
        SkBlendMode::kSoftLight, SkBlendMode::kHardLight, SkBlendMode::kDifference, SkBlendMode::kExclusion,
        SkBlendMode::kHue, SkBlendMode::kSaturation, SkBlendMode::kColor, SkBlendMode::kLuminosity,
        SkBlendMode::kClear, SkBlendMode::kSrc, SkBlendMode::kSrcIn, SkBlendMode::kSrcOut,
        SkBlendMode::kSrcATop, SkBlendMode::kDstOver, SkBlendMode::kDstIn, SkBlendMode::kDstOut,
        SkBlendMode::kDstATop, SkBlendMode::kXor, SkBlendMode::kSrcOver /* plus darker */, SkBlendMode::kPlus,
    };
    SkPaint layer;
    if (mode >= 0 && mode < int(std::size(modes))) layer.setBlendMode(modes[mode]);
    canvas(s)->saveLayer(nullptr, &layer);
    open_layer(s);
}

void motu_sk_end_shadow(motu_sk_surface *s) {
    const auto layer = s->layers.back();
    s->layers.pop_back();
    if (!layer.shadow) return canvas(s)->restore();
    SkCanvas *k = canvas(s);
    // (None of it where this surface draws: another's rows, a clip.)
    const int reach = int(std::ceil(3 * layer.sigma)) + 2;
    const SkIPoint to = layer.origin + layer.offset;
    k->save();
    k->resetMatrix();
    if (!k->quickReject(SkRect::MakeXYWH(to.x() - reach, to.y() - reach, layer.caster->width() + 2 * reach, layer.caster->height() + 2 * reach))) {
        SkIPoint at;
        if (auto image = shadow_of(layer.caster, layer.color, layer.sigma, &at)) k->drawImage(image, to.x() + at.x(), to.y() + at.y());
    }
    k->restore();
}

motu_sk_typeface *motu_sk_typeface_file(const char *path, float css_weight, bool slanted) {
    static sk_sp<SkFontMgr> manager = SkFontMgr_New_Custom_Empty();
    auto stream = SkStream::MakeFromFile(path);
    if (!stream) return nullptr;
    SkFontArguments::VariationPosition::Coordinate weight = {SkSetFourByteTag('w', 'g', 'h', 't'), css_weight};
    SkFontArguments args;
    args.setVariationDesignPosition({&weight, 1});
    auto typeface = manager->makeFromStream(std::move(stream), args);
    if (!typeface) return nullptr;
    bool lacks = css_weight >= 600 && !typeface->isBold() && typeface->getVariationDesignParameters({}) <= 0
        && !strstr(path, "Emoji");
    // An app's own font stays as it is when it has no bold (the recording of memorize21, run 52244870549: a title
    // of one weight asked for `.heavy`).
    if (const char *brought = getenv("OPENSWIFTUI_FONTS"); lacks && brought && strstr(brought, path)) lacks = false;
    return new motu_sk_typeface{typeface, lacks, slanted && !typeface->isItalic()};
}

void motu_sk_typeface_free(motu_sk_typeface *t) { delete t; }

void motu_sk_draw_glyphs(motu_sk_surface *s, motu_sk_typeface *t, float size, int count, const uint16_t *glyphs,
                         const float *origins, const float color[4], float opacity) {
    if (count <= 0) return;
    SkFont font(t->typeface, size);
    font.setEmbolden(t->embolden);
    // As far as the open font's own italics lean (9.4°).
    if (t->slant) font.setSkewX(-0.1656f);
    font.setEdging(SkFont::Edging::kAntiAlias);
    font.setHinting(SkFontHinting::kNone);
    font.setSubpixel(false);
    font.setLinearMetrics(true);
    font.setEmbeddedBitmaps(false);
    SkTextBlobBuilder builder;
    const auto &run = builder.allocRunPos(font, count);
    for (int i = 0; i < count; i++) {
        run.glyphs[i] = glyphs[i];
        run.pos[2 * i] = origins[2 * i];
        run.pos[2 * i + 1] = origins[2 * i + 1];
    }
    SkPaint p;
    p.setAntiAlias(true);
    SkColor4f c = color4(color);
    c.fA *= opacity;
    p.setColor(c);
    // Glyph origins are device pixels: drawn without the point scale, inside the clips already set.
    SkCanvas *k = canvas(s);
    k->save();
    SkMatrix points = k->getTotalMatrix();
    if (points == SkMatrix::Concat(device(s), SkMatrix::Scale(s->scale, s->scale))) {
        k->setMatrix(device(s));
    } else {
        k->scale(1 / s->scale, 1 / s->scale);
    }
    k->drawTextBlob(builder.make(), 0, 0, p);
    k->restore();
}

}  // extern "C"

size_t motu_sk_encode_png(motu_sk_surface *s, int x, int y, int width, int height, bool alpha, uint8_t **out) {
    *out = nullptr;
    SkPixmap pixmap, rect;
    if (!s->surface->peekPixels(&pixmap)) return 0;
    if (!pixmap.extractSubset(&rect, SkIRect::MakeXYWH(x, y, width, height))) return 0;
    // Opaque: written as RGB, no alpha channel.
    SkPixmap opaque(rect.info().makeAlphaType(kOpaque_SkAlphaType), rect.addr(), rect.rowBytes());
    SkPngEncoder::Options options;
    options.fFilterFlags = SkPngEncoder::FilterFlag::kSub;
    options.fZLibLevel = 1;
    SkDynamicMemoryWStream stream;
    if (!SkPngEncoder::Encode(&stream, alpha ? rect : opaque, options)) return 0;
    size_t size = stream.bytesWritten();
    *out = static_cast<uint8_t *>(malloc(size));
    if (!*out) return 0;
    stream.copyTo(*out);
    return size;
}

void motu_sk_free(void *bytes) { free(bytes); }

void motu_sk_surface_clear(motu_sk_surface *s, const float background[4]) {
    s->layers.clear();
    SkCanvas *c = canvas(s);
    c->restoreToCount(1);
    c->resetMatrix();
    c->clear(color4(background));
    c->scale(s->scale, s->scale);
}

void motu_sk_begin_damage(motu_sk_surface *s, int x, int y, int width, int height, const float background[4]) {
    SkCanvas *c = canvas(s);
    c->save();
    // In points (the canvas is scaled), on whole device pixels: not antialiased.
    SkRect r = SkRect::MakeXYWH(x / s->scale, y / s->scale, width / s->scale, height / s->scale);
    c->clipRect(r, false);
    SkPaint paint;
    paint.setColor(color4(background));
    paint.setBlendMode(SkBlendMode::kSrc);
    c->drawRect(r, paint);
}

void motu_sk_end_damage(motu_sk_surface *s) { canvas(s)->restore(); }

#ifdef MOTU_SKIA_SVG
// Skia's text shaper asks for ICU only when it wraps text, which the SVG module does not: no ICU is linked.
namespace SkUnicodes::ICU { sk_sp<SkUnicode> Make() { return nullptr; } }
#endif

namespace {

#ifdef MOTU_SKIA_SVG
/// What an SVG's tag says of an attribute; empty when it says nothing.
static std::string_view svg_attribute(std::string_view tag, std::string_view name) {
    for (size_t at = 0; (at = tag.find(name, at)) != std::string_view::npos; at += name.size()) {
        size_t open = at + name.size();
        if (at == 0 || !std::isspace((unsigned char)tag[at - 1]) || open + 1 >= tag.size() || tag[open] != '=') continue;
        size_t close = tag.find(tag[open + 1], open + 2);
        if (close != std::string_view::npos) return tag.substr(open + 2, close - open - 2);
    }
    return {};
}

/// The room a shape's tag takes, in its own coordinates.
static std::optional<SkRect> svg_bounds(std::string_view tag) {
    auto number = [&](const char *name) { std::string v(svg_attribute(tag, name)); return v.empty() ? 0.f : std::strtof(v.c_str(), nullptr); };
    auto is = [&](std::string_view name) { return tag.substr(1, name.size()) == name && tag.size() > name.size() + 1 && std::isspace((unsigned char)tag[name.size() + 1]); };
    SkRect box;
    if (is("rect")) box = SkRect::MakeXYWH(number("x"), number("y"), number("width"), number("height"));
    else if (is("circle")) box = SkRect::MakeLTRB(number("cx") - number("r"), number("cy") - number("r"), number("cx") + number("r"), number("cy") + number("r"));
    else if (is("ellipse")) box = SkRect::MakeLTRB(number("cx") - number("rx"), number("cy") - number("ry"), number("cx") + number("rx"), number("cy") + number("ry"));
    else if (is("path")) {
        auto p = SkParsePath::FromSVGString(std::string(svg_attribute(tag, "d")).c_str());
        if (!p) return std::nullopt;
        box = p->computeTightBounds();
    } else return std::nullopt;
    if (box.isEmpty()) return std::nullopt;
    return box;
}

/// An SVG whose patterns are measured in the shape they fill (`patternContentUnits="objectBoundingBox"`, as drawing
/// programs write a shape filled with a photograph) in units of the drawing, which are the ones Skia's patterns know:
/// a pattern of its own for each shape.
static std::string svg_with_measured_patterns(std::string_view svg) {
    struct Pattern { std::string_view tag, content; };
    std::unordered_map<std::string, Pattern> patterns;
    for (size_t at = 0; (at = svg.find("<pattern", at)) != std::string_view::npos; at++) {
        size_t end = svg.find('>', at), close = end == std::string_view::npos ? end : svg.find("</pattern>", end);
        if (close == std::string_view::npos) break;
        auto tag = svg.substr(at, end - at);
        if (tag.ends_with("/") || svg_attribute(tag, "patternContentUnits") != "objectBoundingBox") continue;
        patterns[std::string(svg_attribute(tag, "id"))] = {tag, svg.substr(end + 1, close - end - 1)};
    }
    if (patterns.empty()) return std::string(svg);
    std::string out, made;
    size_t done = 0;
    int count = 0;
    for (size_t at = 0; (at = svg.find("url(#", at)) != std::string_view::npos; at++) {
        size_t close = svg.find(')', at), open = svg.rfind('<', at), end = svg.find('>', at);
        if (close == std::string_view::npos || open == std::string_view::npos || end == std::string_view::npos) break;
        auto found = patterns.find(std::string(svg.substr(at + 5, close - at - 5)));
        auto box = found == patterns.end() ? std::nullopt : svg_bounds(svg.substr(open, end - open));
        if (!box) continue;
        auto part = [&](const char *name, float otherwise) {
            std::string v(svg_attribute(found->second.tag, name));
            return v.empty() ? otherwise : std::strtof(v.c_str(), nullptr) * (v.back() == '%' ? .01f : 1.f);
        };
        std::string id = "motu-pattern-" + std::to_string(count++);
        float x = box->x() + part("x", 0) * box->width(), y = box->y() + part("y", 0) * box->height();
        auto text = [](float v) { char b[32]; std::snprintf(b, sizeof b, "%.6g", v); return std::string(b); };
        made += "<pattern id=\"" + id + "\" x=\"" + text(x) + "\" y=\"" + text(y) + "\" width=\"" + text(part("width", 0) * box->width())
            + "\" height=\"" + text(part("height", 0) * box->height()) + "\"><g transform=\"translate(" + text(x) + " " + text(y) + ") scale("
            + text(box->width()) + " " + text(box->height()) + ")\">" + std::string(found->second.content) + "</g></pattern>";
        out.append(svg.substr(done, at + 5 - done)).append(id);
        done = close;
    }
    out.append(svg.substr(done));
    if (size_t last = out.rfind("</svg>"); last != std::string::npos && !made.empty()) out.insert(last, "<defs>" + made + "</defs>");
    return out;
}
#endif

/// Each image file decoded once, to raster pixels, for every surface and thread: a photo drawn much smaller
/// than it is, only as large as it is drawn (a JPEG is decoded at eighths of its size, many times faster, and
/// each pixel is then the mean of those it stands for); decoded again if it is later drawn larger.
/// An SVG has no pixels of its own: it is drawn at the size asked for.
sk_sp<SkImage> decoded(const char *path, float width, float height) {
    static std::mutex lock;
    struct Decoded { sk_sp<SkImage> image; bool reduced; };
    static std::unordered_map<std::string, Decoded> images;
    std::lock_guard<std::mutex> guard(lock);
    static bool registered = [] {
        SkCodecs::Register(SkPngDecoder::Decoder());
        SkCodecs::Register(SkJpegDecoder::Decoder());
        SkCodecs::Register(SkWebpDecoder::Decoder());
        SkCodecs::Register(SkGifDecoder::Decoder());
        SkCodecs::Register(SkBmpDecoder::Decoder());
        SkCodecs::Register(SkIcoDecoder::Decoder());
        return true;
    }();
    (void)registered;
    auto found = images.find(path);
    if (found != images.end() && (!found->second.image || !found->second.reduced
                                  || (found->second.image->width() >= width && found->second.image->height() >= height))) {
        return found->second.image;
    }
    bool reduced = false;
    sk_sp<SkImage> image;
    auto data = SkData::MakeFromFileName(path);
#ifdef MOTU_SKIA_SVG
    if (data && std::string_view(path).ends_with(".svg")) {
        std::string text = svg_with_measured_patterns({static_cast<const char *>(data->data()), data->size()});
        SkMemoryStream stream(text.data(), text.size());
        int w = std::max(1, int(std::lround(width))), h = std::max(1, int(std::lround(height)));
        auto surface = SkSurfaces::Raster(SkImageInfo::MakeN32Premul(w, h));
        // A photograph inside the drawing is written in it (`data:`); nothing is fetched.
        auto inside = skresources::DataURIResourceProviderProxy::Make(nullptr);
        if (auto svg = SkSVGDOM::Builder().setResourceProvider(std::move(inside)).make(stream); svg && surface) {
            // Its own size maps onto the rect: `viewBox` maps itself, when it has one.
            SkSize own = svg->containerSize();
            if (svg->getRoot()->getViewBox().has_value() || own.isEmpty()) {
                svg->getRoot()->setWidth(SkSVGLength(w));
                svg->getRoot()->setHeight(SkSVGLength(h));
                svg->setContainerSize(SkSize::Make(w, h));
            } else {
                surface->getCanvas()->scale(w / own.width(), h / own.height());
            }
            svg->render(surface->getCanvas());
            image = surface->makeImageSnapshot();
            reduced = true;
        }
        data = nullptr;
    }
#endif
    if (data) {
        if (auto codec = SkCodec::MakeFromData(data)) {
            SkImageInfo info = codec->getInfo();
            // A photo stored on its side, by its Exif tag: the codec turns it upright, and is asked for it so.
            const bool turned = SkEncodedOriginSwapsWidthHeight(codec->getOrigin());
            if (turned) std::swap(width, height);
            for (int eighths = 1; eighths < 8; eighths++) {
                auto size = codec->getScaledDimensions(eighths / 8.f);
                if (size.width() >= width && size.height() >= height && size.width() < info.width()) {
                    info = info.makeDimensions(size);
                    reduced = true;
                    break;
                }
            }
            auto [img, result] = codec->getImage(turned ? info.makeWH(info.height(), info.width()) : info);
            if (img && result == SkCodec::kSuccess) image = img->makeRasterImage(nullptr);
        }
    }
    images[path] = {image, reduced};
    return image;
}

} // namespace

bool motu_sk_image_pixels(const char *path, int width, int height, uint8_t *out) {
    auto image = decoded(path, width, height);
    if (!image) return false;
    auto info = SkImageInfo::Make(width, height, kRGBA_8888_SkColorType, kPremul_SkAlphaType);
    auto surface = SkSurfaces::WrapPixels(info, out, size_t(width) * 4);
    if (!surface) return false;
    surface->getCanvas()->clear(SK_ColorTRANSPARENT);
    // Its own pixels where it is as large as asked, else the mean of those each stands for.
    const bool same = image->width() == width && image->height() == height;
    surface->getCanvas()->drawImageRect(image, SkRect::MakeIWH(width, height),
                                        same ? SkSamplingOptions() : SkSamplingOptions(SkFilterMode::kLinear, SkMipmapMode::kLinear));
    return true;
}

bool motu_sk_draw_image_file(motu_sk_surface *s, const char *path, float x, float y, float width, float height,
                             const float *tint, const float *tone, bool smooth, float opacity) {
    // The rect in device pixels, by the canvas's own transform.
    SkRect drawn = canvas(s)->getTotalMatrix().mapRect(SkRect::MakeXYWH(x, y, width, height));
    // One that cannot show is not read either.
    if (canvas(s)->quickReject(SkRect::MakeXYWH(x, y, width, height))) return true;
    auto image = decoded(path, drawn.width(), drawn.height());
    if (!image) return false;
    if (opacity <= 0 || width <= 0 || height <= 0) return true;
    SkPaint p;
    p.setAntiAlias(true);
    p.setAlphaf(opacity);
    if (tint) p.setColorFilter(SkColorFilters::Blend(color4(tint), nullptr, SkBlendMode::kSrcIn));
    if (tone) p.setColorFilter(SkColorFilters::Matrix(tone));
    canvas(s)->drawImageRect(image, SkRect::MakeXYWH(x, y, width, height),
                             SkSamplingOptions(smooth ? SkFilterMode::kLinear : SkFilterMode::kNearest, SkMipmapMode::kNone), &p);
    return true;
}
