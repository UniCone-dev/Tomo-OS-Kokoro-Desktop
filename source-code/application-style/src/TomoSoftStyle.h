// Copyright (c) 2026 UniCone-dev <https://github.com/UniCone-dev>
// SPDX-License-Identifier: MIT
//
// TomoSoft - a soft neumorphic, animated Qt6 widget style.
// Built on QProxyStyle(Fusion): layout/behaviour come from Fusion, the painting is ours.
#pragma once
#include <QPixmap>
#include <QProxyStyle>
#include <QStyleOption>
#include <QTimer>

#include "TomoConfig.h"

class QFileSystemWatcher;

class TomoSoftStyle : public QProxyStyle
{
    Q_OBJECT
public:
    TomoSoftStyle();
    ~TomoSoftStyle() override;

    using QProxyStyle::polish;
    using QProxyStyle::unpolish;
    void polish(QPalette &palette) override;
    void polish(QWidget *widget) override;
    void unpolish(QWidget *widget) override;

    void drawPrimitive(PrimitiveElement element, const QStyleOption *option, QPainter *painter,
                       const QWidget *widget = nullptr) const override;
    void drawControl(ControlElement element, const QStyleOption *option, QPainter *painter,
                     const QWidget *widget = nullptr) const override;
    void drawComplexControl(ComplexControl control, const QStyleOptionComplex *option, QPainter *painter,
                            const QWidget *widget = nullptr) const override;
    QRect subControlRect(ComplexControl control, const QStyleOptionComplex *option, SubControl subControl,
                         const QWidget *widget = nullptr) const override;
    QRect subElementRect(SubElement element, const QStyleOption *option, const QWidget *widget = nullptr) const override;
    QSize sizeFromContents(ContentsType type, const QStyleOption *option, const QSize &size,
                           const QWidget *widget = nullptr) const override;
    int pixelMetric(PixelMetric metric, const QStyleOption *option = nullptr, const QWidget *widget = nullptr) const override;
    int styleHint(StyleHint hint, const QStyleOption *option = nullptr, const QWidget *widget = nullptr,
                  QStyleHintReturn *returnData = nullptr) const override;

private:
    struct Tones;
    struct Anims;

    void reloadConfig();
    Tones tones(const QPalette &pal, const QColor &surfaceOverride = QColor()) const;
    qreal animValue(const QWidget *widget, int kind, bool target) const;

    // geometry helpers
    qreal shadowDistance(qreal scale) const;
    qreal shadowBlur(qreal scale) const;
    int shadowMargin(qreal scale) const;
    qreal radiusFor(const QRect &r, qreal factor = 1.0) const;

    // painting helpers
    QPixmap shadowPixmap(const QSize &size, qreal radius, int dist, int blur, const Tones &t, bool inset, qreal dpr) const;
    void paintRaised(QPainter *p, const QRect &r, qreal radius, const Tones &t, qreal amount, qreal scale, qreal lift) const;
    void paintInset(QPainter *p, const QRect &r, qreal radius, const Tones &t, qreal amount, qreal scale, const QColor &fill) const;
    void paintGlow(QPainter *p, const QRectF &r, qreal radius, const QColor &color, qreal amount) const;
    void paintArrow(QPainter *p, const QRect &r, Qt::ArrowType dir, const QColor &color, qreal width = 1.8) const;
    void paintButtonBody(QPainter *p, const QStyleOption *opt, const QWidget *w, bool flat, bool isDefault, qreal scale) const;
    void paintSlider(QPainter *p, const QStyleOptionSlider *s, const QWidget *w) const;
    void paintScrollBar(QPainter *p, const QStyleOptionSlider *s, const QWidget *w) const;
    QRect scrollBarRect(const QStyleOptionSlider *s, SubControl sc) const;
    void paintMenuItem(QPainter *p, const QStyleOption *opt, const QWidget *w) const;

    TomoConfig m_cfg;
    QFileSystemWatcher *m_watcher = nullptr;
    QTimer m_reloadTimer;
    Anims *m_anims = nullptr;
};
