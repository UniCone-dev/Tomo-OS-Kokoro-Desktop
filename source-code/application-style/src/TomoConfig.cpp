// Copyright (c) 2026 UniCone-dev <https://github.com/UniCone-dev>
// SPDX-License-Identifier: MIT
#include "TomoConfig.h"

#include <QSettings>
#include <QStandardPaths>
#include <QtGlobal>

QString TomoConfig::path()
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + QStringLiteral("/tomosoftrc");
}

void TomoConfig::clamp()
{
    radius = qBound(0, radius, 24);
    depth = qBound(0, depth, 100);
    softness = qBound(0, softness, 100);
    contrast = qBound(0, contrast, 100);
    menuOpacity = qBound(30, menuOpacity, 100);
    scrollbarWidth = qBound(6, scrollbarWidth, 20);
    controlHeight = qBound(28, controlHeight, 48);
    spacing = qBound(2, spacing, 14);
    animationSpeed = qBound(60, animationSpeed, 600);
    if (!accent.isValid())
        accent = QColor(QStringLiteral("#7fd0b0"));
}

TomoConfig TomoConfig::load()
{
    TomoConfig c;
    QSettings s(path(), QSettings::IniFormat);
    s.beginGroup(QStringLiteral("General"));
    const QString acc = s.value(QStringLiteral("Accent"), QStringLiteral("auto")).toString().trimmed();
    if (acc.isEmpty() || acc.compare(QLatin1String("auto"), Qt::CaseInsensitive) == 0) {
        c.autoAccent = true;
    } else {
        const QColor col(acc);
        c.autoAccent = !col.isValid();
        if (col.isValid())
            c.accent = col;
    }
    c.radius = s.value(QStringLiteral("Radius"), c.radius).toInt();
    c.depth = s.value(QStringLiteral("Depth"), c.depth).toInt();
    c.softness = s.value(QStringLiteral("Softness"), c.softness).toInt();
    c.contrast = s.value(QStringLiteral("Contrast"), c.contrast).toInt();
    c.menuOpacity = s.value(QStringLiteral("MenuOpacity"), c.menuOpacity).toInt();
    c.scrollbarWidth = s.value(QStringLiteral("ScrollbarWidth"), c.scrollbarWidth).toInt();
    c.controlHeight = s.value(QStringLiteral("ControlHeight"), c.controlHeight).toInt();
    c.spacing = s.value(QStringLiteral("Spacing"), c.spacing).toInt();
    c.animations = s.value(QStringLiteral("Animations"), c.animations).toBool();
    c.animationSpeed = s.value(QStringLiteral("AnimationSpeed"), c.animationSpeed).toInt();
    c.glow = s.value(QStringLiteral("Glow"), c.glow).toBool();
    s.endGroup();
    c.clamp();
    return c;
}

void TomoConfig::save() const
{
    QSettings s(path(), QSettings::IniFormat);
    s.beginGroup(QStringLiteral("General"));
    s.setValue(QStringLiteral("Accent"), autoAccent ? QStringLiteral("auto") : accent.name());
    s.setValue(QStringLiteral("Radius"), radius);
    s.setValue(QStringLiteral("Depth"), depth);
    s.setValue(QStringLiteral("Softness"), softness);
    s.setValue(QStringLiteral("Contrast"), contrast);
    s.setValue(QStringLiteral("MenuOpacity"), menuOpacity);
    s.setValue(QStringLiteral("ScrollbarWidth"), scrollbarWidth);
    s.setValue(QStringLiteral("ControlHeight"), controlHeight);
    s.setValue(QStringLiteral("Spacing"), spacing);
    s.setValue(QStringLiteral("Animations"), animations);
    s.setValue(QStringLiteral("AnimationSpeed"), animationSpeed);
    s.setValue(QStringLiteral("Glow"), glow);
    s.endGroup();
    s.sync();
}

bool TomoConfig::operator==(const TomoConfig &o) const
{
    return autoAccent == o.autoAccent && accent == o.accent && radius == o.radius && depth == o.depth
        && softness == o.softness && contrast == o.contrast && menuOpacity == o.menuOpacity
        && scrollbarWidth == o.scrollbarWidth && controlHeight == o.controlHeight && spacing == o.spacing
        && animations == o.animations && animationSpeed == o.animationSpeed && glow == o.glow;
}
