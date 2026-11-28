// Copyright (c) 2026 UniCone-dev <https://github.com/UniCone-dev>
// SPDX-License-Identifier: MIT
//
// TomoSoft - a soft neumorphic, animated Qt6 widget style (see TomoSoftStyle.h).
//
// How it paints: every raised element is a body (surface colour, faint gradient) over two blurred
// shadows - a light one up-left and a dark one down-right. Pressed/checked elements and input fields
// are "inset": the same two shadows are drawn inside the shape. Shadows are rendered once into a
// pixmap (cached by size/colours) and then only cross-faded, so hover/press animations stay cheap.
#include "TomoSoftStyle.h"
#include "BoxBlur.h"

#include <QAbstractButton>
#include <QAbstractItemView>
#include <QAbstractSpinBox>
#include <QApplication>
#include <QComboBox>
#include <QDir>
#include <QFileInfo>
#include <QFileSystemWatcher>
#include <QGroupBox>
#include <QHash>
#include <QLineEdit>
#include <QMenu>
#include <QPainter>
#include <QPainterPath>
#include <QPixmapCache>
#include <QPointer>
#include <QProgressBar>
#include <QScrollBar>
#include <QSlider>
#include <QStyleOption>
#include <QTabBar>
#include <QTime>
#include <QVariantAnimation>
#include <QtMath>

#include <vector>

namespace {

enum AnimKind { Hover = 0, Press = 1, Focus = 2, Check = 3 };

QColor mix(const QColor &a, const QColor &b, qreal t)
{
    t = qBound(0.0, t, 1.0);
    auto lerp = [t](qreal x, qreal y) { return qBound(0.0, x + (y - x) * t, 1.0); };
    return QColor::fromRgbF(lerp(a.redF(), b.redF()), lerp(a.greenF(), b.greenF()), lerp(a.blueF(), b.blueF()),
                            lerp(a.alphaF(), b.alphaF()));
}

QColor withAlpha(QColor c, qreal a)
{
    c.setAlphaF(qBound(0.0, a, 1.0));
    return c;
}

inline int shadowPad(int dist, int blur)
{
    return dist + 3 * blur;
}

} // namespace

// ------------------------------------------------------------------------------------------------
// private types

struct TomoSoftStyle::Tones
{
    QColor surface, hi, lo, text, accent, accentText, field, base;
    bool dark = false;
    qreal k = 0.5;         // depth 0..1
    qreal contrast = 1.0;  // 0.55 .. 1.45
};

struct TomoSoftStyle::Anims
{
    struct Entry
    {
        QPointer<QWidget> widget;
        QVariantAnimation *anim = nullptr;
        qreal value = 0.0;
        bool target = false;
    };
    QHash<quintptr, Entry *> map;
};

// ------------------------------------------------------------------------------------------------
// construction, live configuration

TomoSoftStyle::TomoSoftStyle()
    : QProxyStyle(QStringLiteral("fusion"))
{
    m_anims = new Anims;
    m_cfg = TomoConfig::load();

    m_reloadTimer.setSingleShot(true);
    m_reloadTimer.setInterval(120);
    connect(&m_reloadTimer, &QTimer::timeout, this, &TomoSoftStyle::reloadConfig);

    m_watcher = new QFileSystemWatcher(this);
    const QFileInfo fi(TomoConfig::path());
    if (fi.exists())
        m_watcher->addPath(fi.filePath());
    if (QDir(fi.absolutePath()).exists())
        m_watcher->addPath(fi.absolutePath());
    auto rewatch = [this]() {
        m_reloadTimer.start();
        const QFileInfo f(TomoConfig::path());
        if (f.exists() && !m_watcher->files().contains(f.filePath()))
            m_watcher->addPath(f.filePath());
    };
    connect(m_watcher, &QFileSystemWatcher::fileChanged, this, rewatch);
    connect(m_watcher, &QFileSystemWatcher::directoryChanged, this, rewatch);
}

TomoSoftStyle::~TomoSoftStyle()
{
    if (m_anims) {
        const auto entries = m_anims->map.values();
        for (Anims::Entry *e : entries)
            delete e; // the QVariantAnimation objects are children of the style and die with it
        delete m_anims;
    }
}

void TomoSoftStyle::reloadConfig()
{
    const TomoConfig n = TomoConfig::load();
    if (n == m_cfg)
        return; // some other file in the directory changed
    m_cfg = n;
    QPixmapCache::clear();
    if (qobject_cast<QApplication *>(QCoreApplication::instance())) {
        const QWidgetList all = QApplication::allWidgets();
        for (QWidget *w : all) {
            w->updateGeometry();
            w->update();
        }
    }
}

void TomoSoftStyle::polish(QPalette &palette)
{
    QProxyStyle::polish(palette);
    if (!m_cfg.autoAccent) {
        palette.setColor(QPalette::Highlight, m_cfg.accent);
        palette.setColor(QPalette::HighlightedText, m_cfg.accent.lightnessF() > 0.62 ? QColor(30, 34, 48) : QColor(Qt::white));
    }
}

void TomoSoftStyle::polish(QWidget *w)
{
    QProxyStyle::polish(w);
    if (qobject_cast<QAbstractButton *>(w) || qobject_cast<QComboBox *>(w) || qobject_cast<QAbstractSpinBox *>(w)
        || qobject_cast<QSlider *>(w) || qobject_cast<QScrollBar *>(w) || qobject_cast<QTabBar *>(w)
        || qobject_cast<QLineEdit *>(w) || qobject_cast<QGroupBox *>(w))
        w->setAttribute(Qt::WA_Hover, true);
    if (auto *view = qobject_cast<QAbstractItemView *>(w))
        view->viewport()->setAttribute(Qt::WA_Hover, true);
    if (qobject_cast<QScrollBar *>(w))
        w->setAttribute(Qt::WA_OpaquePaintEvent, false);
    if (qobject_cast<QMenu *>(w) || w->inherits("QTipLabel"))
        w->setAttribute(Qt::WA_TranslucentBackground, true);
}

void TomoSoftStyle::unpolish(QWidget *w)
{
    if (qobject_cast<QAbstractButton *>(w) || qobject_cast<QComboBox *>(w) || qobject_cast<QAbstractSpinBox *>(w)
        || qobject_cast<QSlider *>(w) || qobject_cast<QScrollBar *>(w) || qobject_cast<QTabBar *>(w)
        || qobject_cast<QLineEdit *>(w) || qobject_cast<QGroupBox *>(w))
        w->setAttribute(Qt::WA_Hover, false);
    if (auto *view = qobject_cast<QAbstractItemView *>(w))
        view->viewport()->setAttribute(Qt::WA_Hover, false);
    QProxyStyle::unpolish(w);
}

// ------------------------------------------------------------------------------------------------
// colours, animation, geometry

TomoSoftStyle::Tones TomoSoftStyle::tones(const QPalette &pal, const QColor &surfaceOverride) const
{
    Tones t;
    t.surface = surfaceOverride.isValid() ? surfaceOverride : pal.color(QPalette::Window);
    t.base = pal.color(QPalette::Base);
    t.text = pal.color(QPalette::WindowText);
    t.dark = t.surface.lightnessF() < 0.5;
    t.k = m_cfg.depth / 100.0;
    t.contrast = 0.55 + 0.9 * (m_cfg.contrast / 100.0);
    t.accent = m_cfg.autoAccent ? pal.color(QPalette::Highlight) : m_cfg.accent;
    t.accentText = t.accent.lightnessF() > 0.62 ? QColor(30, 34, 48) : QColor(255, 255, 255);
    t.field = mix(t.surface, t.base, 0.55);
    if (t.dark) {
        t.hi = mix(t.surface, QColor(255, 255, 255), 0.25);
        t.lo = QColor(0, 0, 0);
    } else {
        t.hi = QColor(255, 255, 255);
        qreal h = t.surface.hslHueF();
        if (h < 0.0)
            h = 0.62; // grey surface: use a cool blue shadow
        const qreal s = t.surface.hslSaturationF();
        const qreal l = t.surface.lightnessF();
        t.lo = QColor::fromHslF(h, qBound(0.0, s * 0.8 + 0.10, 1.0), qBound(0.0, l * 0.68, 1.0));
    }
    return t;
}

qreal TomoSoftStyle::animValue(const QWidget *w, int kind, bool target) const
{
    const qreal goal = target ? 1.0 : 0.0;
    if (!w || !m_cfg.animations)
        return goal;
    const quintptr key = reinterpret_cast<quintptr>(w) | quintptr(kind & 7);
    Anims::Entry *e = m_anims->map.value(key, nullptr);
    if (!e) {
        TomoSoftStyle *self = const_cast<TomoSoftStyle *>(this);
        e = new Anims::Entry;
        e->widget = const_cast<QWidget *>(w);
        e->value = goal;
        e->target = target;
        e->anim = new QVariantAnimation(self);
        e->anim->setEasingCurve(QEasingCurve::InOutQuad);
        QObject::connect(e->anim, &QVariantAnimation::valueChanged, e->anim, [e](const QVariant &v) {
            e->value = v.toDouble();
            if (e->widget)
                e->widget->update();
        });
        QObject::connect(w, &QObject::destroyed, self, [self, key]() {
            Anims::Entry *x = self->m_anims->map.take(key);
            if (x) {
                delete x->anim;
                delete x;
            }
        });
        m_anims->map.insert(key, e);
        return goal; // first sight: no animation
    }
    if (e->target != target) {
        e->target = target;
        e->anim->stop();
        e->anim->setStartValue(e->value);
        e->anim->setEndValue(goal);
        e->anim->setDuration(qMax(1, int(m_cfg.animationSpeed * qAbs(goal - e->value))));
        e->anim->start();
    }
    return e->value;
}

qreal TomoSoftStyle::shadowDistance(qreal scale) const
{
    return qMax(1.0, (1.5 + 3.5 * m_cfg.depth / 100.0) * scale);
}

qreal TomoSoftStyle::shadowBlur(qreal scale) const
{
    return qMax(1.0, (1.5 + 5.0 * m_cfg.softness / 100.0) * scale);
}

int TomoSoftStyle::shadowMargin(qreal scale) const
{
    return qCeil(shadowDistance(scale) * 0.5 + shadowBlur(scale) * 0.6);
}

qreal TomoSoftStyle::radiusFor(const QRect &r, qreal factor) const
{
    return qMax<qreal>(0.0, qMin<qreal>(m_cfg.radius * factor, qMin(r.width(), r.height()) / 2.0));
}

// ------------------------------------------------------------------------------------------------
// painting helpers

QPixmap TomoSoftStyle::shadowPixmap(const QSize &size, qreal radius, int dist, int blur, const Tones &t, bool inset, qreal dpr) const
{
    const QString key = QStringLiteral("tomosoft:%1x%2:%3:%4:%5:%6:%7:%8:%9:%10")
                            .arg(size.width())
                            .arg(size.height())
                            .arg(radius, 0, 'f', 1)
                            .arg(dist)
                            .arg(blur)
                            .arg(inset ? 1 : 0)
                            .arg(t.hi.rgba(), 0, 16)
                            .arg(t.lo.rgba(), 0, 16)
                            .arg(int(t.k * 100.0) + int(t.contrast * 1000.0))
                            .arg(dpr, 0, 'f', 2);
    QPixmap cached;
    if (QPixmapCache::find(key, &cached))
        return cached;

    const int P = qRound(shadowPad(dist, blur) * dpr);
    const int D = qRound(dist * dpr);
    const int B = qMax(1, qRound(blur * dpr));
    const int W = qMax(1, qRound(size.width() * dpr));
    const int H = qMax(1, qRound(size.height() * dpr));
    const qreal R = radius * dpr;
    const QSize tot(W + 2 * P, H + 2 * P);

    const qreal hiA = (t.dark ? 0.10 + 0.34 * t.k : 0.40 + 0.60 * t.k) * t.contrast;
    const qreal loA = (t.dark ? 0.40 + 0.40 * t.k : 0.20 + 0.38 * t.k) * t.contrast;
    const QColor hiC = withAlpha(t.hi, hiA);
    const QColor loC = withAlpha(t.lo, loA);

    // One blurred shadow layer: the shape (raised) or its complement (inset), moved by (ox, oy).
    auto makeLayer = [&](qreal ox, qreal oy, const QColor &color) -> QImage {
        QImage m(tot, QImage::Format_ARGB32_Premultiplied);
        QPainter mp;
        if (!inset) {
            m.fill(Qt::transparent);
            mp.begin(&m);
            mp.setRenderHint(QPainter::Antialiasing, true);
            mp.setPen(Qt::NoPen);
            mp.setBrush(Qt::white);
            mp.drawRoundedRect(QRectF(P + ox, P + oy, W, H), R, R);
            mp.end();
        } else {
            m.fill(Qt::white);
            mp.begin(&m);
            mp.setRenderHint(QPainter::Antialiasing, true);
            mp.setPen(Qt::NoPen);
            mp.setBrush(Qt::black);
            mp.setCompositionMode(QPainter::CompositionMode_Clear);
            mp.drawRoundedRect(QRectF(P + ox, P + oy, W, H), R, R);
            mp.end();
        }
        const int w = tot.width();
        const int h = tot.height();
        std::vector<float> a(std::size_t(w) * std::size_t(h));
        for (int y = 0; y < h; ++y) {
            const QRgb *line = reinterpret_cast<const QRgb *>(m.constScanLine(y));
            for (int x = 0; x < w; ++x)
                a[std::size_t(y) * w + x] = qAlpha(line[x]) / 255.0f;
        }
        tomo::boxBlur(a, w, h, B);
        QImage out(tot, QImage::Format_ARGB32_Premultiplied);
        for (int y = 0; y < h; ++y) {
            QRgb *line = reinterpret_cast<QRgb *>(out.scanLine(y));
            for (int x = 0; x < w; ++x) {
                const int al = qBound(0, int(a[std::size_t(y) * w + x] * color.alpha() + 0.5f), 255);
                line[x] = qPremultiply(qRgba(color.red(), color.green(), color.blue(), al));
            }
        }
        return out;
    };

    QPixmap pm;
    if (!inset) {
        QImage result(tot, QImage::Format_ARGB32_Premultiplied);
        result.fill(Qt::transparent);
        QPainter rp(&result);
        rp.drawImage(0, 0, makeLayer(D, D, loC));   // dark shadow down-right
        rp.drawImage(0, 0, makeLayer(-D, -D, hiC)); // light shadow up-left
        rp.end();
        pm = QPixmap::fromImage(result);
    } else {
        QImage result(QSize(W, H), QImage::Format_ARGB32_Premultiplied);
        result.fill(Qt::transparent);
        QPainter rp(&result);
        rp.setRenderHint(QPainter::Antialiasing, true);
        QPainterPath clip;
        clip.addRoundedRect(QRectF(0, 0, W, H), R, R);
        rp.setClipPath(clip);
        rp.drawImage(-P, -P, makeLayer(D, D, loC));   // dark inner shadow, top-left edges
        rp.drawImage(-P, -P, makeLayer(-D, -D, hiC)); // light inner glow, bottom-right edges
        rp.end();
        pm = QPixmap::fromImage(result);
    }
    pm.setDevicePixelRatio(dpr);
    QPixmapCache::insert(key, pm);
    return pm;
}

void TomoSoftStyle::paintRaised(QPainter *p, const QRect &r, qreal radius, const Tones &t, qreal amount, qreal scale, qreal lift) const
{
    if (r.width() < 4 || r.height() < 4)
        return;
    p->save();
    p->setRenderHint(QPainter::Antialiasing, true);
    if (amount > 0.01) {
        const qreal dpr = p->device()->devicePixelRatioF();
        const int dist = qMax(1, qRound(shadowDistance(scale)));
        const int blur = qMax(1, qRound(shadowBlur(scale)));
        const int pad = shadowPad(dist, blur);
        const QPixmap pm = shadowPixmap(r.size(), radius, dist, blur, t, false, dpr);
        const qreal op = p->opacity();
        p->setOpacity(op * qBound(0.0, amount, 1.0));
        p->drawPixmap(r.topLeft() - QPoint(pad, pad), pm);
        p->setOpacity(op);
    }
    const qreal l = qBound(0.0, lift, 1.0);
    const QColor c1 = mix(t.surface, t.hi, (t.dark ? 0.10 : 0.30) * (0.6 + 0.8 * l));
    const QColor c2 = mix(t.surface, t.lo, t.dark ? 0.12 : 0.07);
    QLinearGradient g(QPointF(r.topLeft()), QPointF(r.bottomRight()));
    g.setColorAt(0.0, c1);
    g.setColorAt(1.0, c2);
    p->setPen(QPen(withAlpha(t.lo, t.dark ? 0.16 : 0.08), 1.0));
    p->setBrush(g);
    p->drawRoundedRect(QRectF(r).adjusted(0.5, 0.5, -0.5, -0.5), radius, radius);
    p->restore();
}

void TomoSoftStyle::paintInset(QPainter *p, const QRect &r, qreal radius, const Tones &t, qreal amount, qreal scale, const QColor &fill) const
{
    if (r.width() < 4 || r.height() < 4)
        return;
    p->save();
    p->setRenderHint(QPainter::Antialiasing, true);
    p->setPen(Qt::NoPen);
    if (fill.alpha() > 0) {
        p->setBrush(fill);
        p->drawRoundedRect(QRectF(r), radius, radius);
    }
    if (amount > 0.01) {
        const qreal dpr = p->device()->devicePixelRatioF();
        const int dist = qMax(1, qRound(shadowDistance(scale)));
        const int blur = qMax(1, qRound(shadowBlur(scale)));
        const QPixmap pm = shadowPixmap(r.size(), radius, dist, blur, t, true, dpr);
        const qreal op = p->opacity();
        p->setOpacity(op * qBound(0.0, amount, 1.0));
        p->drawPixmap(r.topLeft(), pm);
        p->setOpacity(op);
    }
    p->restore();
}

void TomoSoftStyle::paintGlow(QPainter *p, const QRectF &r, qreal radius, const QColor &color, qreal amount) const
{
    if (amount <= 0.01)
        return;
    p->save();
    p->setRenderHint(QPainter::Antialiasing, true);
    p->setBrush(Qt::NoBrush);
    for (int i = 1; i <= 4; ++i) {
        const qreal grow = i * 1.2;
        p->setPen(QPen(withAlpha(color, amount * 0.20 / i), 1.8));
        p->drawRoundedRect(r.adjusted(-grow, -grow, grow, grow), radius + grow, radius + grow);
    }
    p->restore();
}

void TomoSoftStyle::paintArrow(QPainter *p, const QRect &r, Qt::ArrowType dir, const QColor &color, qreal width) const
{
    const qreal s = qMin(r.width(), r.height());
    const QPointF c = QRectF(r).center();
    const qreal a = s * 0.28;
    QPainterPath path;
    switch (dir) {
    case Qt::UpArrow:
        path.moveTo(c.x() - a, c.y() + a / 2);
        path.lineTo(c.x(), c.y() - a / 2);
        path.lineTo(c.x() + a, c.y() + a / 2);
        break;
    case Qt::LeftArrow:
        path.moveTo(c.x() + a / 2, c.y() - a);
        path.lineTo(c.x() - a / 2, c.y());
        path.lineTo(c.x() + a / 2, c.y() + a);
        break;
    case Qt::RightArrow:
        path.moveTo(c.x() - a / 2, c.y() - a);
        path.lineTo(c.x() + a / 2, c.y());
        path.lineTo(c.x() - a / 2, c.y() + a);
        break;
    default: // down
        path.moveTo(c.x() - a, c.y() - a / 2);
        path.lineTo(c.x(), c.y() + a / 2);
        path.lineTo(c.x() + a, c.y() - a / 2);
        break;
    }
    p->save();
    p->setRenderHint(QPainter::Antialiasing, true);
    p->setBrush(Qt::NoBrush);
    p->setPen(QPen(color, width, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
    p->drawPath(path);
    p->restore();
}

void TomoSoftStyle::paintButtonBody(QPainter *p, const QStyleOption *opt, const QWidget *w, bool flat, bool isDefault, qreal scale) const
{
    const Tones t = tones(opt->palette);
    const bool enabled = opt->state & State_Enabled;
    const bool sunken = opt->state & State_Sunken;
    const bool on = opt->state & State_On;
    const bool hover = enabled && (opt->state & State_MouseOver);
    const bool kbFocus = enabled && (opt->state & State_HasFocus) && (opt->state & State_KeyboardFocusChange);
    const qreal h = animValue(w, Hover, hover);
    const qreal pr = animValue(w, Press, sunken);
    const qreal ck = animValue(w, Check, on);
    const qreal f = animValue(w, Focus, kbFocus);
    const qreal pressed = qMax(pr, ck);

    const int m = shadowMargin(scale);
    const QRect body = opt->rect.adjusted(m, m, -m, -m);
    const qreal rad = radiusFor(body);

    p->save();
    p->setRenderHint(QPainter::Antialiasing, true);
    p->setClipRect(opt->rect);
    if (!enabled)
        p->setOpacity(0.5);

    if (flat) {
        if (h > 0.01 || pressed > 0.01) {
            p->setPen(Qt::NoPen);
            p->setBrush(withAlpha(t.text, 0.07 * h + 0.10 * pressed));
            p->drawRoundedRect(QRectF(body), rad, rad);
        }
    } else {
        paintRaised(p, body, rad, t, 1.0 - pressed, scale, h);
        if (pressed > 0.01) {
            QColor fill = mix(t.field, t.accent, 0.16 * ck);
            fill.setAlphaF(qBound(0.0, pressed, 1.0));
            paintInset(p, body, rad, t, pressed, scale, fill);
        }
        if (isDefault && enabled) {
            p->setPen(QPen(withAlpha(t.accent, 0.55), 1.5));
            p->setBrush(Qt::NoBrush);
            p->drawRoundedRect(QRectF(body).adjusted(0.75, 0.75, -0.75, -0.75), rad, rad);
        }
        if (m_cfg.glow && ck > 0.01)
            paintGlow(p, body, rad, t.accent, 0.5 * ck);
    }
    if (f > 0.01) {
        p->setPen(QPen(withAlpha(t.accent, 0.85 * f), 1.5));
        p->setBrush(Qt::NoBrush);
        p->drawRoundedRect(QRectF(body).adjusted(-0.5, -0.5, 0.5, 0.5), rad, rad);
        if (m_cfg.glow)
            paintGlow(p, body, rad, t.accent, 0.6 * f);
    }
    p->restore();
}

void TomoSoftStyle::paintSlider(QPainter *p, const QStyleOptionSlider *s, const QWidget *w) const
{
    const Tones t = tones(s->palette);
    const bool enabled = s->state & State_Enabled;
    const bool horiz = s->orientation == Qt::Horizontal;
    const QRect grooveRect = subControlRect(CC_Slider, s, SC_SliderGroove, w);
    const QRect handleRect = subControlRect(CC_Slider, s, SC_SliderHandle, w);
    const bool pressedHandle = (s->state & State_Sunken) && (s->activeSubControls & SC_SliderHandle);
    const bool hover = enabled && ((s->state & State_MouseOver) || pressedHandle);
    const bool kbFocus = enabled && (s->state & State_HasFocus) && (s->state & State_KeyboardFocusChange);
    const qreal h = animValue(w, Hover, hover);
    const qreal pr = animValue(w, Press, pressedHandle);
    const qreal f = animValue(w, Focus, kbFocus);

    const int th = 8;
    const QRect groove = horiz ? QRect(grooveRect.left(), grooveRect.center().y() - th / 2, grooveRect.width(), th)
                               : QRect(grooveRect.center().x() - th / 2, grooveRect.top(), th, grooveRect.height());

    p->save();
    p->setRenderHint(QPainter::Antialiasing, true);
    if (!enabled)
        p->setOpacity(0.5);

    // tick marks
    if (s->tickPosition != QSlider::NoTicks && s->maximum > s->minimum) {
        const int interval = s->tickInterval > 0 ? s->tickInterval : qMax(1, s->pageStep);
        const int handleLen = horiz ? handleRect.width() : handleRect.height();
        const int span = (horiz ? grooveRect.width() : grooveRect.height()) - handleLen;
        p->setPen(QPen(withAlpha(t.text, 0.35), 1.0));
        int count = 0;
        for (int v = s->minimum; v <= s->maximum && count < 300; v += interval, ++count) {
            const int pos = sliderPositionFromValue(s->minimum, s->maximum, v, qMax(1, span), s->upsideDown) + handleLen / 2;
            if (horiz) {
                const int x = grooveRect.left() + pos;
                if (s->tickPosition & QSlider::TicksAbove)
                    p->drawLine(x, groove.top() - 5, x, groove.top() - 9);
                if (s->tickPosition & QSlider::TicksBelow)
                    p->drawLine(x, groove.bottom() + 5, x, groove.bottom() + 9);
            } else {
                const int y = grooveRect.top() + pos;
                if (s->tickPosition & QSlider::TicksAbove)
                    p->drawLine(groove.left() - 5, y, groove.left() - 9, y);
                if (s->tickPosition & QSlider::TicksBelow)
                    p->drawLine(groove.right() + 5, y, groove.right() + 9, y);
            }
        }
    }

    // groove (inset) and the filled part
    paintInset(p, groove, th / 2.0, t, 1.0, 0.45, t.field);
    QRect fill;
    const QPoint hc = handleRect.center();
    if (horiz) {
        fill = s->upsideDown ? QRect(hc.x(), groove.top(), groove.right() - hc.x() + 1, th)
                             : QRect(groove.left(), groove.top(), hc.x() - groove.left() + 1, th);
    } else {
        fill = s->upsideDown ? QRect(groove.left(), groove.top(), th, hc.y() - groove.top() + 1)
                             : QRect(groove.left(), hc.y(), th, groove.bottom() - hc.y() + 1);
    }
    if (fill.width() > 2 && fill.height() > 2) {
        QLinearGradient g(QPointF(fill.topLeft()), horiz ? QPointF(fill.topRight()) : QPointF(fill.bottomLeft()));
        g.setColorAt(0.0, mix(t.accent, QColor(255, 255, 255), 0.25));
        g.setColorAt(1.0, t.accent);
        p->setPen(Qt::NoPen);
        p->setBrush(g);
        p->drawRoundedRect(QRectF(fill).adjusted(1, 1, -1, -1), th / 2.0, th / 2.0);
        if (m_cfg.glow)
            paintGlow(p, QRectF(fill).adjusted(1, 1, -1, -1), th / 2.0, t.accent, 0.35 + 0.3 * h);
    }

    // handle (raised knob with an accent dot)
    const int side = qMin(handleRect.width(), handleRect.height());
    const QRect hr(hc - QPoint(side / 2, side / 2), QSize(side, side));
    const int m = shadowMargin(0.6);
    QRect body = hr.adjusted(m, m, -m, -m);
    body.adjust(-int(h), -int(h), int(h), int(h));
    paintRaised(p, body, body.width() / 2.0, t, 1.0 - 0.5 * pr, 0.6, h);
    const qreal dot = body.width() * (0.16 + 0.04 * h);
    p->setPen(Qt::NoPen);
    p->setBrush(withAlpha(t.accent, 0.55 + 0.45 * h));
    p->drawEllipse(QRectF(body).center(), dot, dot);
    if (m_cfg.glow && h > 0.01)
        paintGlow(p, body, body.width() / 2.0, t.accent, 0.5 * h);
    if (f > 0.01) {
        p->setPen(QPen(withAlpha(t.accent, 0.85 * f), 1.5));
        p->setBrush(Qt::NoBrush);
        p->drawEllipse(QRectF(body).adjusted(-1.5, -1.5, 1.5, 1.5));
    }
    p->restore();
}

QRect TomoSoftStyle::scrollBarRect(const QStyleOptionSlider *s, SubControl sc) const
{
    const bool horiz = s->orientation == Qt::Horizontal;
    const QRect r = s->rect;
    const int length = horiz ? r.width() : r.height();
    const int range = s->maximum - s->minimum;
    int sliderLen = length;
    if (range > 0) {
        sliderLen = int((qint64(s->pageStep) * length) / (range + s->pageStep));
        sliderLen = qMax(sliderLen, qMin(32, length));
        sliderLen = qMin(sliderLen, length);
    }
    const int pos = range > 0 ? sliderPositionFromValue(s->minimum, s->maximum, s->sliderPosition, length - sliderLen, s->upsideDown) : 0;
    const QRect slider = horiz ? QRect(r.x() + pos, r.y(), sliderLen, r.height()) : QRect(r.x(), r.y() + pos, r.width(), sliderLen);
    switch (sc) {
    case SC_ScrollBarGroove:
        return r;
    case SC_ScrollBarSlider:
        return slider;
    case SC_ScrollBarSubPage:
        return horiz ? QRect(r.x(), r.y(), pos, r.height()) : QRect(r.x(), r.y(), r.width(), pos);
    case SC_ScrollBarAddPage:
        return horiz ? QRect(slider.right() + 1, r.y(), qMax(0, length - pos - sliderLen), r.height())
                     : QRect(r.x(), slider.bottom() + 1, r.width(), qMax(0, length - pos - sliderLen));
    default:
        return QRect(); // no arrow buttons
    }
}

void TomoSoftStyle::paintScrollBar(QPainter *p, const QStyleOptionSlider *s, const QWidget *w) const
{
    const Tones t = tones(s->palette);
    const bool enabled = s->state & State_Enabled;
    const bool horiz = s->orientation == Qt::Horizontal;
    const QRect groove = scrollBarRect(s, SC_ScrollBarGroove);
    const QRect slider = scrollBarRect(s, SC_ScrollBarSlider);
    const bool onSlider = (s->activeSubControls & SC_ScrollBarSlider);
    const bool hover = enabled && ((s->state & State_MouseOver) || onSlider);
    const bool pressed = enabled && onSlider && (s->state & State_Sunken);
    const qreal h = animValue(w, Hover, hover);
    const qreal pr = animValue(w, Press, pressed);

    const int extent = horiz ? groove.height() : groove.width();
    const qreal thin = qMax(4.0, extent * 0.45);
    const qreal thick = qMax(thin, extent - 2.0);
    const qreal th = thin + (thick - thin) * h;

    p->save();
    p->setRenderHint(QPainter::Antialiasing, true);
    p->setPen(Qt::NoPen);
    if (!enabled)
        p->setOpacity(0.4);
    if (h > 0.01) {
        p->setBrush(withAlpha(t.text, 0.06 * h));
        const qreal gt = thick;
        const QRectF g = horiz ? QRectF(groove.x(), groove.center().y() - gt / 2.0, groove.width(), gt)
                               : QRectF(groove.center().x() - gt / 2.0, groove.y(), gt, groove.height());
        p->drawRoundedRect(g, gt / 2.0, gt / 2.0);
    }
    const QRectF sr = horiz ? QRectF(slider.x() + 1, slider.center().y() - th / 2.0, slider.width() - 2, th)
                            : QRectF(slider.center().x() - th / 2.0, slider.y() + 1, th, slider.height() - 2);
    QColor c = mix(withAlpha(t.text, 0.28 + 0.22 * h), withAlpha(t.accent, 0.95), pr);
    p->setBrush(c);
    p->drawRoundedRect(sr, th / 2.0, th / 2.0);
    p->restore();
}

void TomoSoftStyle::paintMenuItem(QPainter *p, const QStyleOption *opt, const QWidget *w) const
{
    const auto *mi = qstyleoption_cast<const QStyleOptionMenuItem *>(opt);
    if (!mi)
        return;
    const Tones t = tones(opt->palette);
    const bool enabled = mi->state & State_Enabled;
    const bool selected = enabled && (mi->state & State_Selected);

    p->save();
    p->setRenderHint(QPainter::Antialiasing, true);

    if (mi->menuItemType == QStyleOptionMenuItem::Separator) {
        const int y = mi->rect.center().y();
        p->setPen(withAlpha(t.text, 0.16));
        p->drawLine(mi->rect.left() + 14, y, mi->rect.right() - 14, y);
        p->restore();
        return;
    }

    const QRect r = mi->rect.adjusted(4, 2, -4, -2);
    if (selected) {
        p->setPen(Qt::NoPen);
        p->setBrush(withAlpha(t.accent, 0.24));
        const qreal rad = radiusFor(r, 0.7);
        p->drawRoundedRect(QRectF(r), rad, rad);
    }

    const bool checkable = mi->checkType != QStyleOptionMenuItem::NotCheckable;
    const bool hasIconCol = checkable || mi->maxIconWidth > 0;
    const int iconSize = pixelMetric(PM_SmallIconSize, opt, w);
    int x = r.left() + 10;
    const QColor textColor = enabled ? t.text : withAlpha(t.text, 0.40);

    if (checkable && mi->checked) {
        const QRect cr(x, r.center().y() - 6, 12, 12);
        QPainterPath tick;
        tick.moveTo(cr.left() + 1.5, cr.center().y());
        tick.lineTo(cr.left() + 4.8, cr.bottom() - 2.5);
        tick.lineTo(cr.right() - 0.5, cr.top() + 2.5);
        p->setPen(QPen(enabled ? t.accent : withAlpha(t.accent, 0.4), 2.0, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
        p->setBrush(Qt::NoBrush);
        p->drawPath(tick);
    } else if (!mi->icon.isNull()) {
        const QIcon::Mode mode = enabled ? (selected ? QIcon::Active : QIcon::Normal) : QIcon::Disabled;
        const QPixmap pix = mi->icon.pixmap(QSize(iconSize, iconSize), mode, mi->checked ? QIcon::On : QIcon::Off);
        p->drawPixmap(QRect(x, r.center().y() - iconSize / 2, iconSize, iconSize), pix);
    }
    if (hasIconCol)
        x += qMax(mi->maxIconWidth, 16) + 10;

    QString text = mi->text;
    QString shortcut;
    const int tab = text.indexOf(QLatin1Char('\t'));
    if (tab >= 0) {
        shortcut = text.mid(tab + 1);
        text = text.left(tab);
    }
    QFont font = mi->font;
    if (mi->menuItemType == QStyleOptionMenuItem::DefaultItem)
        font.setBold(true);
    p->setFont(font);
    p->setPen(textColor);

    int flags = Qt::AlignVCenter | Qt::AlignLeft | Qt::TextDontClip | Qt::TextSingleLine;
    flags |= styleHint(SH_UnderlineShortcut, opt, w) ? Qt::TextShowMnemonic : Qt::TextHideMnemonic;
    const int rightPad = mi->menuItemType == QStyleOptionMenuItem::SubMenu ? 28 : 10;
    p->drawText(QRect(x, r.top(), r.right() - rightPad - x, r.height()), flags, text);
    if (!shortcut.isEmpty()) {
        p->setPen(withAlpha(textColor, 0.65));
        p->drawText(QRect(x, r.top(), r.right() - rightPad - x, r.height()), Qt::AlignVCenter | Qt::AlignRight | Qt::TextSingleLine, shortcut);
    }
    if (mi->menuItemType == QStyleOptionMenuItem::SubMenu)
        paintArrow(p, QRect(r.right() - 22, r.center().y() - 7, 14, 14), Qt::RightArrow, textColor);
    p->restore();
}

// ------------------------------------------------------------------------------------------------
// primitives

void TomoSoftStyle::drawPrimitive(PrimitiveElement element, const QStyleOption *opt, QPainter *p, const QWidget *w) const
{
    switch (element) {
    case PE_FrameFocusRect:
        return; // focus is shown by the accent ring of each control

    case PE_PanelButtonCommand: {
        const auto *b = qstyleoption_cast<const QStyleOptionButton *>(opt);
        const bool flat = b && (b->features & QStyleOptionButton::Flat);
        const bool def = b && (b->features & QStyleOptionButton::DefaultButton);
        paintButtonBody(p, opt, w, flat, def, 1.0);
        return;
    }
    case PE_PanelButtonTool:
        paintButtonBody(p, opt, w, opt->state & State_AutoRaise, false, 0.7);
        return;

    case PE_IndicatorArrowUp:
    case PE_IndicatorArrowDown:
    case PE_IndicatorArrowLeft:
    case PE_IndicatorArrowRight:
    case PE_IndicatorSpinUp:
    case PE_IndicatorSpinDown: {
        Qt::ArrowType d = Qt::DownArrow;
        if (element == PE_IndicatorArrowUp || element == PE_IndicatorSpinUp)
            d = Qt::UpArrow;
        else if (element == PE_IndicatorArrowLeft)
            d = Qt::LeftArrow;
        else if (element == PE_IndicatorArrowRight)
            d = Qt::RightArrow;
        const QColor c = withAlpha(opt->palette.color(QPalette::WindowText), (opt->state & State_Enabled) ? 0.75 : 0.35);
        paintArrow(p, opt->rect, d, c);
        return;
    }

    case PE_IndicatorCheckBox:
    case PE_IndicatorRadioButton: {
        const Tones t = tones(opt->palette);
        const bool radio = element == PE_IndicatorRadioButton;
        const bool enabled = opt->state & State_Enabled;
        const bool checked = opt->state & State_On;
        const bool partial = opt->state & State_NoChange;
        const qreal ck = animValue(w, Check, checked || partial);
        const qreal h = animValue(w, Hover, enabled && (opt->state & State_MouseOver));
        const int side = qMin(opt->rect.width(), opt->rect.height());
        const int m = shadowMargin(0.55);
        QRect body(opt->rect.center() - QPoint(side / 2, side / 2), QSize(side, side));
        body.adjust(m, m, -m, -m);
        const qreal rad = radio ? body.width() / 2.0 : qMin<qreal>(m_cfg.radius * 0.4, body.width() / 2.5);
        p->save();
        p->setRenderHint(QPainter::Antialiasing, true);
        if (!enabled)
            p->setOpacity(0.5);
        paintInset(p, body, rad, t, 1.0, 0.55, t.field);
        if (ck > 0.01) {
            const QRectF inner = QRectF(body).adjusted(3, 3, -3, -3);
            const QRectF scaled = QRectF(inner.center().x() - inner.width() * ck / 2.0, inner.center().y() - inner.height() * ck / 2.0,
                                         inner.width() * ck, inner.height() * ck);
            p->setPen(Qt::NoPen);
            p->setBrush(t.accent);
            if (radio) {
                p->drawEllipse(scaled);
            } else {
                p->drawRoundedRect(scaled, rad * 0.7, rad * 0.7);
                p->setPen(QPen(t.accentText, 2.0, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
                p->setBrush(Qt::NoBrush);
                QPainterPath mark;
                if (partial) {
                    mark.moveTo(scaled.left() + scaled.width() * 0.25, scaled.center().y());
                    mark.lineTo(scaled.right() - scaled.width() * 0.25, scaled.center().y());
                } else {
                    mark.moveTo(scaled.left() + scaled.width() * 0.24, scaled.top() + scaled.height() * 0.53);
                    mark.lineTo(scaled.left() + scaled.width() * 0.43, scaled.top() + scaled.height() * 0.72);
                    mark.lineTo(scaled.left() + scaled.width() * 0.77, scaled.top() + scaled.height() * 0.32);
                }
                p->drawPath(mark);
            }
            if (m_cfg.glow)
                paintGlow(p, body, rad, t.accent, 0.45 * ck);
        }
        if (h > 0.01) {
            p->setPen(QPen(withAlpha(t.accent, 0.45 * h), 1.2));
            p->setBrush(Qt::NoBrush);
            p->drawRoundedRect(QRectF(body).adjusted(0.5, 0.5, -0.5, -0.5), rad, rad);
        }
        if ((opt->state & State_HasFocus) && (opt->state & State_KeyboardFocusChange)) {
            p->setPen(QPen(withAlpha(t.accent, 0.85), 1.5));
            p->setBrush(Qt::NoBrush);
            p->drawRoundedRect(QRectF(body).adjusted(-1.5, -1.5, 1.5, 1.5), rad + 1.5, rad + 1.5);
        }
        p->restore();
        return;
    }

    case PE_FrameLineEdit:
        return; // PE_PanelLineEdit paints the whole field

    case PE_PanelLineEdit: {
        const auto *f = qstyleoption_cast<const QStyleOptionFrame *>(opt);
        if (f && f->lineWidth == 0)
            return;
        if (w && w->parentWidget()
            && (qobject_cast<const QComboBox *>(w->parentWidget()) || qobject_cast<const QAbstractSpinBox *>(w->parentWidget())))
            return; // the parent control draws the field
        const Tones t = tones(opt->palette);
        const bool enabled = opt->state & State_Enabled;
        const qreal fo = animValue(w, Focus, enabled && (opt->state & State_HasFocus));
        const QRect body = opt->rect.adjusted(3, 3, -3, -3);
        const qreal rad = radiusFor(body, 0.9);
        p->save();
        p->setRenderHint(QPainter::Antialiasing, true);
        if (!enabled)
            p->setOpacity(0.55);
        paintInset(p, body, rad, t, 1.0, 0.7, t.field);
        if (fo > 0.01) {
            p->setPen(QPen(withAlpha(t.accent, 0.75 * fo), 1.5));
            p->setBrush(Qt::NoBrush);
            p->drawRoundedRect(QRectF(body).adjusted(0.5, 0.5, -0.5, -0.5), rad, rad);
            if (m_cfg.glow)
                paintGlow(p, body, rad, t.accent, 0.5 * fo);
        }
        p->restore();
        return;
    }

    case PE_Frame: {
        const Tones t = tones(opt->palette);
        p->save();
        p->setRenderHint(QPainter::Antialiasing, true);
        p->setBrush(Qt::NoBrush);
        const bool focus = (opt->state & State_HasFocus) && (opt->state & State_Enabled);
        p->setPen(QPen(focus ? withAlpha(t.accent, 0.7) : withAlpha(t.lo, t.dark ? 0.55 : 0.30), 1.0));
        const qreal rad = qMin<qreal>(m_cfg.radius * 0.5, 8.0);
        p->drawRoundedRect(QRectF(opt->rect).adjusted(0.5, 0.5, -0.5, -0.5), rad, rad);
        p->restore();
        return;
    }
    case PE_FrameGroupBox: {
        const Tones t = tones(opt->palette);
        p->save();
        p->setRenderHint(QPainter::Antialiasing, true);
        p->setBrush(Qt::NoBrush);
        p->setPen(QPen(withAlpha(t.lo, t.dark ? 0.55 : 0.30), 1.0));
        p->drawRoundedRect(QRectF(opt->rect).adjusted(0.5, 0.5, -0.5, -0.5), m_cfg.radius * 0.7, m_cfg.radius * 0.7);
        p->restore();
        return;
    }
    case PE_FrameTabWidget: {
        const Tones t = tones(opt->palette);
        p->save();
        p->setRenderHint(QPainter::Antialiasing, true);
        p->setBrush(Qt::NoBrush);
        p->setPen(QPen(withAlpha(t.lo, t.dark ? 0.55 : 0.30), 1.0));
        p->drawRoundedRect(QRectF(opt->rect).adjusted(0.5, 0.5, -0.5, -0.5), m_cfg.radius * 0.6, m_cfg.radius * 0.6);
        p->restore();
        return;
    }
    case PE_FrameTabBarBase:
        return;

    case PE_PanelMenu: {
        const Tones t = tones(opt->palette);
        p->save();
        p->setRenderHint(QPainter::Antialiasing, true);
        p->setPen(Qt::NoPen);
        QColor bg = t.surface;
        bg.setAlphaF(m_cfg.menuOpacity / 100.0);
        p->setBrush(bg);
        const qreal rad = qMin<qreal>(m_cfg.radius, 12.0);
        p->drawRoundedRect(QRectF(opt->rect), rad, rad);
        p->restore();
        return;
    }
    case PE_FrameMenu: {
        const Tones t = tones(opt->palette);
        p->save();
        p->setRenderHint(QPainter::Antialiasing, true);
        p->setBrush(Qt::NoBrush);
        p->setPen(QPen(withAlpha(t.lo, t.dark ? 0.65 : 0.32), 1.0));
        const qreal rad = qMin<qreal>(m_cfg.radius, 12.0);
        p->drawRoundedRect(QRectF(opt->rect).adjusted(0.5, 0.5, -0.5, -0.5), rad, rad);
        p->restore();
        return;
    }
    case PE_PanelTipLabel: {
        QColor bg = opt->palette.color(QPalette::ToolTipBase);
        bg.setAlphaF(m_cfg.menuOpacity / 100.0);
        const Tones t = tones(opt->palette, opt->palette.color(QPalette::ToolTipBase));
        p->save();
        p->setRenderHint(QPainter::Antialiasing, true);
        p->setPen(QPen(withAlpha(t.lo, t.dark ? 0.65 : 0.32), 1.0));
        p->setBrush(bg);
        const qreal rad = qMin<qreal>(m_cfg.radius * 0.8, 10.0);
        p->drawRoundedRect(QRectF(opt->rect).adjusted(0.5, 0.5, -0.5, -0.5), rad, rad);
        p->restore();
        return;
    }

    case PE_PanelItemViewItem: {
        const auto *vi = qstyleoption_cast<const QStyleOptionViewItem *>(opt);
        const bool selected = opt->state & State_Selected;
        const bool hover = (opt->state & State_MouseOver) && (opt->state & State_Enabled);
        if (!selected && !hover) {
            QProxyStyle::drawPrimitive(element, opt, p, w); // alternate rows / background brushes
            return;
        }
        const Tones t = tones(opt->palette);
        p->save();
        p->setRenderHint(QPainter::Antialiasing, true);
        if (vi && vi->backgroundBrush.style() != Qt::NoBrush)
            p->fillRect(opt->rect, vi->backgroundBrush);
        p->setPen(Qt::NoPen);
        const QRect r = opt->rect.adjusted(1, 1, -1, -1);
        const qreal rad = radiusFor(r, 0.5);
        if (selected) {
            QColor c = (opt->state & State_Active) ? t.accent : mix(t.accent, QColor(128, 128, 128), 0.55);
            p->setBrush(c);
        } else {
            p->setBrush(withAlpha(t.text, 0.07));
        }
        p->drawRoundedRect(QRectF(r), rad, rad);
        p->restore();
        return;
    }

    default:
        break;
    }
    QProxyStyle::drawPrimitive(element, opt, p, w);
}

// ------------------------------------------------------------------------------------------------
// controls

void TomoSoftStyle::drawControl(ControlElement element, const QStyleOption *opt, QPainter *p, const QWidget *w) const
{
    switch (element) {
    case CE_PushButtonBevel: {
        const auto *b = qstyleoption_cast<const QStyleOptionButton *>(opt);
        if (!b)
            break;
        drawPrimitive(PE_PanelButtonCommand, opt, p, w);
        if (b->features & QStyleOptionButton::HasMenu) {
            const int m = shadowMargin(1.0);
            const QRect ar(opt->rect.right() - m - 22, opt->rect.center().y() - 8, 16, 16);
            paintArrow(p, ar, Qt::DownArrow, withAlpha(opt->palette.color(QPalette::ButtonText), 0.75));
        }
        return;
    }

    case CE_TabBarTabShape: {
        const auto *tab = qstyleoption_cast<const QStyleOptionTab *>(opt);
        if (!tab)
            break;
        const Tones t = tones(opt->palette);
        const bool enabled = opt->state & State_Enabled;
        const bool selected = opt->state & State_Selected;
        const qreal sel = animValue(w, Check, selected);
        const qreal h = animValue(w, Hover, enabled && (opt->state & State_MouseOver) && !selected);
        const QRect r = tab->rect.adjusted(3, 3, -3, -3);
        const qreal rad = radiusFor(r, 0.9);
        p->save();
        p->setRenderHint(QPainter::Antialiasing, true);
        if (!enabled)
            p->setOpacity(0.5);
        if (sel > 0.01) {
            const qreal op = p->opacity();
            p->setOpacity(op * sel);
            paintRaised(p, r, rad, t, 1.0, 0.6, 0.5);
            p->setOpacity(op);
            const bool vertical = tab->shape == QTabBar::RoundedWest || tab->shape == QTabBar::RoundedEast
                || tab->shape == QTabBar::TriangularWest || tab->shape == QTabBar::TriangularEast;
            p->setPen(Qt::NoPen);
            p->setBrush(withAlpha(t.accent, 0.9 * sel));
            if (vertical)
                p->drawRoundedRect(QRectF(r.left() + 3, r.center().y() - 10, 3, 20), 1.5, 1.5);
            else
                p->drawRoundedRect(QRectF(r.center().x() - 10, r.bottom() - 4, 20, 3), 1.5, 1.5);
        }
        if (h > 0.01) {
            p->setPen(Qt::NoPen);
            p->setBrush(withAlpha(t.text, 0.07 * h));
            p->drawRoundedRect(QRectF(r), rad, rad);
        }
        p->restore();
        return;
    }

    case CE_MenuItem:
        paintMenuItem(p, opt, w);
        return;

    case CE_MenuBarItem: {
        const auto *mi = qstyleoption_cast<const QStyleOptionMenuItem *>(opt);
        if (!mi)
            break;
        const Tones t = tones(opt->palette);
        const bool enabled = mi->state & State_Enabled;
        const bool active = enabled && (mi->state & (State_Selected | State_Sunken));
        p->save();
        p->setRenderHint(QPainter::Antialiasing, true);
        if (active) {
            const QRect r = mi->rect.adjusted(2, 2, -2, -2);
            p->setPen(Qt::NoPen);
            p->setBrush(withAlpha(t.accent, 0.24));
            const qreal rad = radiusFor(r, 0.7);
            p->drawRoundedRect(QRectF(r), rad, rad);
        }
        p->restore();
        int flags = Qt::AlignCenter | Qt::TextDontClip | Qt::TextSingleLine;
        flags |= styleHint(SH_UnderlineShortcut, opt, w) ? Qt::TextShowMnemonic : Qt::TextHideMnemonic;
        drawItemText(p, mi->rect, flags, mi->palette, enabled, mi->text, QPalette::WindowText);
        return;
    }

    case CE_ProgressBarGroove: {
        const auto *pb = qstyleoption_cast<const QStyleOptionProgressBar *>(opt);
        if (!pb)
            break;
        const Tones t = tones(opt->palette);
        const bool horiz = pb->state & State_Horizontal || pb->orientation == Qt::Horizontal;
        const int th = pb->textVisible ? 16 : 8;
        const QRect r = horiz ? QRect(opt->rect.x(), opt->rect.center().y() - th / 2, opt->rect.width(), th)
                              : QRect(opt->rect.center().x() - th / 2, opt->rect.y(), th, opt->rect.height());
        p->save();
        if (!(opt->state & State_Enabled))
            p->setOpacity(0.5);
        paintInset(p, r, th / 2.0, t, 1.0, th > 8 ? 0.6 : 0.45, t.field);
        p->restore();
        return;
    }
    case CE_ProgressBarContents: {
        const auto *pb = qstyleoption_cast<const QStyleOptionProgressBar *>(opt);
        if (!pb)
            break;
        const Tones t = tones(opt->palette);
        const bool horiz = pb->state & State_Horizontal || pb->orientation == Qt::Horizontal;
        const int th = pb->textVisible ? 16 : 8;
        const QRect whole = w ? w->rect() : opt->rect;
        const QRect g = horiz ? QRect(whole.x(), whole.center().y() - th / 2, whole.width(), th)
                              : QRect(whole.center().x() - th / 2, whole.y(), th, whole.height());
        const bool busy = pb->minimum == 0 && pb->maximum == 0;
        const qreal frac = busy ? 0.3
                                : (pb->maximum > pb->minimum ? qBound(0.0, qreal(pb->progress - pb->minimum) / qreal(pb->maximum - pb->minimum), 1.0) : 0.0);
        if (frac <= 0.0)
            return;
        const int len = horiz ? g.width() : g.height();
        const int fillLen = qMax(th, int(len * frac));
        qreal offset = 0.0;
        if (busy) {
            const qreal phase = (QTime::currentTime().msecsSinceStartOfDay() % 1400) / 1400.0;
            offset = phase * (len + fillLen) - fillLen;
            if (w)
                QTimer::singleShot(30, const_cast<QWidget *>(w), qOverload<>(&QWidget::update));
        } else if (pb->invertedAppearance != !horiz) {
            offset = len - fillLen; // right-to-left (horizontal inverted) or top-to-bottom (vertical inverted)
        }
        QRectF fr;
        if (horiz)
            fr = QRectF(g.x() + offset, g.y(), fillLen, th);
        else
            fr = QRectF(g.x(), g.y() + (busy ? offset : (pb->invertedAppearance ? 0 : len - fillLen)), th, fillLen);
        p->save();
        p->setRenderHint(QPainter::Antialiasing, true);
        p->setClipRect(QRectF(g).adjusted(0, 0, 0, 0));
        if (!(opt->state & State_Enabled))
            p->setOpacity(0.5);
        QLinearGradient grad(fr.topLeft(), horiz ? fr.topRight() : fr.bottomLeft());
        grad.setColorAt(0.0, mix(t.accent, QColor(255, 255, 255), 0.30));
        grad.setColorAt(1.0, t.accent);
        p->setPen(Qt::NoPen);
        p->setBrush(grad);
        const QRectF body = fr.adjusted(1, 1, -1, -1);
        p->drawRoundedRect(body, th / 2.0 - 1, th / 2.0 - 1);
        if (m_cfg.glow)
            paintGlow(p, body, th / 2.0 - 1, t.accent, 0.4);
        p->restore();
        return;
    }

    case CE_HeaderSection: {
        const Tones t = tones(opt->palette);
        const bool hover = (opt->state & State_MouseOver) && (opt->state & State_Enabled);
        const qreal h = animValue(w, Hover, hover);
        p->save();
        p->fillRect(opt->rect, mix(t.surface, t.hi, (t.dark ? 0.06 : 0.35) * (0.4 + 0.6 * h)));
        p->setPen(withAlpha(t.lo, t.dark ? 0.55 : 0.28));
        p->drawLine(opt->rect.bottomLeft(), opt->rect.bottomRight());
        p->drawLine(opt->rect.topRight() + QPoint(0, 6), opt->rect.bottomRight() - QPoint(0, 6));
        p->restore();
        return;
    }

    default:
        break;
    }
    QProxyStyle::drawControl(element, opt, p, w);
}

// ------------------------------------------------------------------------------------------------
// complex controls

void TomoSoftStyle::drawComplexControl(ComplexControl cc, const QStyleOptionComplex *opt, QPainter *p, const QWidget *w) const
{
    switch (cc) {
    case CC_Slider: {
        const auto *s = qstyleoption_cast<const QStyleOptionSlider *>(opt);
        if (!s)
            break;
        paintSlider(p, s, w);
        return;
    }
    case CC_ScrollBar: {
        const auto *s = qstyleoption_cast<const QStyleOptionSlider *>(opt);
        if (!s)
            break;
        paintScrollBar(p, s, w);
        return;
    }
    case CC_ComboBox: {
        const auto *cb = qstyleoption_cast<const QStyleOptionComboBox *>(opt);
        if (!cb)
            break;
        const Tones t = tones(opt->palette);
        const bool enabled = opt->state & State_Enabled;
        const bool open = (opt->state & State_On) || (opt->state & State_Sunken);
        const qreal h = animValue(w, Hover, enabled && (opt->state & State_MouseOver));
        const qreal pr = animValue(w, Press, open);
        const qreal fo = animValue(w, Focus, enabled && (opt->state & State_HasFocus));
        p->save();
        p->setRenderHint(QPainter::Antialiasing, true);
        if (!enabled)
            p->setOpacity(0.55);
        if (cb->frame) {
            if (cb->editable) {
                const QRect body = opt->rect.adjusted(3, 3, -3, -3);
                const qreal rad = radiusFor(body, 0.9);
                paintInset(p, body, rad, t, 1.0, 0.7, t.field);
                if (fo > 0.01) {
                    p->setPen(QPen(withAlpha(t.accent, 0.75 * fo), 1.5));
                    p->setBrush(Qt::NoBrush);
                    p->drawRoundedRect(QRectF(body).adjusted(0.5, 0.5, -0.5, -0.5), rad, rad);
                    if (m_cfg.glow)
                        paintGlow(p, body, rad, t.accent, 0.5 * fo);
                }
            } else {
                const int m = shadowMargin(1.0);
                const QRect body = opt->rect.adjusted(m, m, -m, -m);
                const qreal rad = radiusFor(body);
                paintRaised(p, body, rad, t, 1.0 - pr, 1.0, h);
                if (pr > 0.01)
                    paintInset(p, body, rad, t, pr, 1.0, withAlpha(t.field, pr));
                if (fo > 0.01 && (opt->state & State_KeyboardFocusChange)) {
                    p->setPen(QPen(withAlpha(t.accent, 0.85 * fo), 1.5));
                    p->setBrush(Qt::NoBrush);
                    p->drawRoundedRect(QRectF(body).adjusted(-0.5, -0.5, 0.5, 0.5), rad, rad);
                }
            }
        }
        const QRect ar = subControlRect(CC_ComboBox, opt, SC_ComboBoxArrow, w);
        paintArrow(p, QRect(ar.center() - QPoint(8, 8), QSize(16, 16)), Qt::DownArrow,
                   mix(withAlpha(t.text, 0.75), t.accent, h * 0.6));
        p->restore();
        return;
    }
    case CC_SpinBox: {
        const auto *sb = qstyleoption_cast<const QStyleOptionSpinBox *>(opt);
        if (!sb)
            break;
        const Tones t = tones(opt->palette);
        const bool enabled = opt->state & State_Enabled;
        const qreal fo = animValue(w, Focus, enabled && (opt->state & State_HasFocus));
        p->save();
        p->setRenderHint(QPainter::Antialiasing, true);
        if (!enabled)
            p->setOpacity(0.55);
        if (sb->frame) {
            const QRect body = opt->rect.adjusted(3, 3, -3, -3);
            const qreal rad = radiusFor(body, 0.9);
            paintInset(p, body, rad, t, 1.0, 0.7, t.field);
            if (fo > 0.01) {
                p->setPen(QPen(withAlpha(t.accent, 0.75 * fo), 1.5));
                p->setBrush(Qt::NoBrush);
                p->drawRoundedRect(QRectF(body).adjusted(0.5, 0.5, -0.5, -0.5), rad, rad);
                if (m_cfg.glow)
                    paintGlow(p, body, rad, t.accent, 0.5 * fo);
            }
        }
        if (sb->buttonSymbols != QAbstractSpinBox::NoButtons) {
            const bool upOn = (sb->activeSubControls & SC_SpinBoxUp) && (sb->state & State_Sunken);
            const bool downOn = (sb->activeSubControls & SC_SpinBoxDown) && (sb->state & State_Sunken);
            const QRect up = subControlRect(CC_SpinBox, opt, SC_SpinBoxUp, w);
            const QRect down = subControlRect(CC_SpinBox, opt, SC_SpinBoxDown, w);
            const bool canUp = sb->stepEnabled & QAbstractSpinBox::StepUpEnabled;
            const bool canDown = sb->stepEnabled & QAbstractSpinBox::StepDownEnabled;
            paintArrow(p, QRect(up.center() - QPoint(6, 6), QSize(12, 12)), Qt::UpArrow,
                       upOn ? t.accent : withAlpha(t.text, canUp ? 0.75 : 0.25));
            paintArrow(p, QRect(down.center() - QPoint(6, 6), QSize(12, 12)), Qt::DownArrow,
                       downOn ? t.accent : withAlpha(t.text, canDown ? 0.75 : 0.25));
        }
        p->restore();
        return;
    }
    default:
        break;
    }
    QProxyStyle::drawComplexControl(cc, opt, p, w);
}

QRect TomoSoftStyle::subControlRect(ComplexControl cc, const QStyleOptionComplex *opt, SubControl sc, const QWidget *w) const
{
    switch (cc) {
    case CC_ScrollBar:
        if (const auto *s = qstyleoption_cast<const QStyleOptionSlider *>(opt))
            return scrollBarRect(s, sc);
        break;
    case CC_ComboBox: {
        QRect r = QProxyStyle::subControlRect(cc, opt, sc, w);
        if (sc == SC_ComboBoxEditField)
            r.adjust(8, 0, -2, 0);
        else if (sc == SC_ComboBoxArrow)
            r.adjust(0, 0, -4, 0);
        return r;
    }
    case CC_SpinBox: {
        QRect r = QProxyStyle::subControlRect(cc, opt, sc, w);
        if (sc == SC_SpinBoxEditField)
            r.adjust(8, 0, 0, 0);
        return r;
    }
    default:
        break;
    }
    return QProxyStyle::subControlRect(cc, opt, sc, w);
}

QRect TomoSoftStyle::subElementRect(SubElement element, const QStyleOption *opt, const QWidget *w) const
{
    if (element == SE_LineEditContents) {
        const auto *f = qstyleoption_cast<const QStyleOptionFrame *>(opt);
        if (f && f->lineWidth > 0)
            return opt->rect.adjusted(12, 3, -12, -3);
    }
    return QProxyStyle::subElementRect(element, opt, w);
}

// ------------------------------------------------------------------------------------------------
// sizes and metrics

QSize TomoSoftStyle::sizeFromContents(ContentsType type, const QStyleOption *opt, const QSize &size, const QWidget *w) const
{
    const int ch = m_cfg.controlHeight;
    switch (type) {
    case CT_PushButton: {
        const auto *b = qstyleoption_cast<const QStyleOptionButton *>(opt);
        const int m = shadowMargin(1.0);
        QSize s = size;
        s.rwidth() += 2 * m + 24;
        if (b && (b->features & QStyleOptionButton::HasMenu))
            s.rwidth() += 16;
        s.setHeight(qMax(s.height() + 2 * m + 8, ch));
        if (b && !b->text.isEmpty())
            s.setWidth(qMax(s.width(), 72));
        return s;
    }
    case CT_ToolButton: {
        const int m = shadowMargin(0.7);
        return QSize(size.width() + 2 * m + 8, qMax(size.height() + 2 * m + 6, ch - 6));
    }
    case CT_ComboBox: {
        QSize s = QProxyStyle::sizeFromContents(type, opt, size, w);
        s.rwidth() += 16;
        s.setHeight(qMax(s.height(), ch));
        return s;
    }
    case CT_LineEdit:
    case CT_SpinBox: {
        QSize s = QProxyStyle::sizeFromContents(type, opt, size, w);
        s.rwidth() += 8;
        s.setHeight(qMax(s.height(), ch));
        return s;
    }
    case CT_TabBarTab: {
        QSize s = QProxyStyle::sizeFromContents(type, opt, size, w);
        const auto *tab = qstyleoption_cast<const QStyleOptionTab *>(opt);
        const bool vertical = tab && (tab->shape == QTabBar::RoundedWest || tab->shape == QTabBar::RoundedEast
                                      || tab->shape == QTabBar::TriangularWest || tab->shape == QTabBar::TriangularEast);
        return vertical ? s + QSize(12, 24) : s + QSize(24, 12);
    }
    case CT_HeaderSection: {
        QSize s = QProxyStyle::sizeFromContents(type, opt, size, w);
        return s + QSize(8, 8);
    }
    case CT_ProgressBar: {
        const auto *pb = qstyleoption_cast<const QStyleOptionProgressBar *>(opt);
        QSize s = QProxyStyle::sizeFromContents(type, opt, size, w);
        if (pb && pb->orientation == Qt::Horizontal)
            s.setHeight(qMax(s.height(), pb->textVisible ? 20 : 12));
        return s;
    }
    case CT_MenuItem: {
        const auto *mi = qstyleoption_cast<const QStyleOptionMenuItem *>(opt);
        if (!mi)
            break;
        if (mi->menuItemType == QStyleOptionMenuItem::Separator)
            return QSize(size.width(), 10);
        const QFontMetrics fm(mi->font);
        QString text = mi->text;
        QString shortcut;
        const int tab = text.indexOf(QLatin1Char('\t'));
        if (tab >= 0) {
            shortcut = text.mid(tab + 1);
            text = text.left(tab);
        }
        const bool hasIconCol = mi->checkType != QStyleOptionMenuItem::NotCheckable || mi->maxIconWidth > 0;
        int wd = 8 + 10 + (hasIconCol ? qMax(mi->maxIconWidth, 16) + 10 : 0) + fm.horizontalAdvance(text);
        if (!shortcut.isEmpty())
            wd += 28 + fm.horizontalAdvance(shortcut);
        wd += mi->menuItemType == QStyleOptionMenuItem::SubMenu ? 32 : 14;
        return QSize(wd, qMax(30, fm.height() + 14));
    }
    default:
        break;
    }
    return QProxyStyle::sizeFromContents(type, opt, size, w);
}

int TomoSoftStyle::pixelMetric(PixelMetric metric, const QStyleOption *opt, const QWidget *w) const
{
    switch (metric) {
    case PM_ScrollBarExtent:
        return m_cfg.scrollbarWidth + 2;
    case PM_ScrollBarSliderMin:
        return 32;
    case PM_SliderThickness:
    case PM_SliderControlThickness:
    case PM_SliderLength:
        return 24;
    case PM_IndicatorWidth:
    case PM_IndicatorHeight:
    case PM_ExclusiveIndicatorWidth:
    case PM_ExclusiveIndicatorHeight:
        return 24;
    case PM_CheckBoxLabelSpacing:
    case PM_RadioButtonLabelSpacing:
        return 6;
    case PM_DefaultFrameWidth:
        return 2;
    case PM_MenuPanelWidth:
        return 1;
    case PM_MenuHMargin:
    case PM_MenuVMargin:
        return 6;
    case PM_ToolTipLabelFrameWidth:
        return 6;
    case PM_ButtonShiftHorizontal:
    case PM_ButtonShiftVertical:
        return 0;
    case PM_LayoutHorizontalSpacing:
    case PM_LayoutVerticalSpacing:
        return m_cfg.spacing;
    case PM_TabBarTabShiftHorizontal:
    case PM_TabBarTabShiftVertical:
        return 0;
    default:
        break;
    }
    return QProxyStyle::pixelMetric(metric, opt, w);
}

int TomoSoftStyle::styleHint(StyleHint hint, const QStyleOption *opt, const QWidget *w, QStyleHintReturn *ret) const
{
    switch (hint) {
    case SH_ComboBox_Popup:
        return 0;
    case SH_ItemView_ShowDecorationSelected:
        return 1;
    case SH_ScrollBar_LeftClickAbsolutePosition:
        return 1;
    case SH_Slider_AbsoluteSetButtons:
        return Qt::LeftButton;
    case SH_ToolTipLabel_Opacity:
        return 255; // the tooltip panel handles its own opacity
    default:
        break;
    }
    return QProxyStyle::styleHint(hint, opt, w, ret);
}
