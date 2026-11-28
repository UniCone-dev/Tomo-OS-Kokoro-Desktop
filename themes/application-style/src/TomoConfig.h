// Copyright (c) 2026 UniCone-dev <https://github.com/UniCone-dev>
// SPDX-License-Identifier: MIT
#pragma once
#include <QColor>
#include <QString>

// All user-adjustable values of the TomoSoft style. Stored in ~/.config/tomosoftrc (INI) and
// reloaded live by the style whenever the file changes.
struct TomoConfig
{
    bool autoAccent = true;          // accent follows the colour scheme (Highlight colour)
    QColor accent = QColor(QStringLiteral("#7fd0b0"));   // used when autoAccent is false
    int radius = 12;                 // corner roundness, 0 (square) .. 24
    int depth = 55;                  // neumorphic depth 0..100
    int softness = 50;               // shadow blur 0..100
    int contrast = 50;               // shadow/highlight strength 0..100
    int menuOpacity = 100;           // menus + tooltips, 30..100 (needs a compositor)
    int scrollbarWidth = 10;         // 6..20
    int controlHeight = 36;          // buttons, fields, combo boxes 28..48
    int spacing = 6;                 // layout spacing 2..14
    bool animations = true;
    int animationSpeed = 160;        // ms, 60..600
    bool glow = true;                // soft accent glow on focus / checked / slider

    static QString path();
    static TomoConfig load();
    void save() const;
    void clamp();
    bool operator==(const TomoConfig &o) const;
    bool operator!=(const TomoConfig &o) const { return !(*this == o); }
};
