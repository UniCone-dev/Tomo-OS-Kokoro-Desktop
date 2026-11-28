// Copyright (c) 2026 UniCone-dev <https://github.com/UniCone-dev>
// SPDX-License-Identifier: MIT
//
// tomosoft-settings - live settings for the TomoSoft application style.
// Writes ~/.config/tomosoftrc; every running application that uses the style reloads it instantly.
#include <QApplication>
#include <QCheckBox>
#include <QColorDialog>
#include <QComboBox>
#include <QFormLayout>
#include <QGroupBox>
#include <QHBoxLayout>
#include <QLabel>
#include <QLineEdit>
#include <QProgressBar>
#include <QPushButton>
#include <QRadioButton>
#include <QSlider>
#include <QSpinBox>
#include <QStyleFactory>
#include <QTabWidget>
#include <QTimer>
#include <QToolButton>
#include <QVBoxLayout>
#include <functional>
#include <vector>

#include "TomoConfig.h"

namespace {
struct Preset
{
    QString name;
    bool autoAccent;
    QColor accent;
    int radius, depth, softness, contrast;
};

const std::vector<Preset> &presets()
{
    static const std::vector<Preset> p = {
        {QObject::tr("Soft - follows the colour scheme"), true, QColor(), 12, 55, 50, 50},
        {QObject::tr("Mint"), false, QColor("#7fd0b0"), 12, 55, 50, 50},
        {QObject::tr("Sakura"), false, QColor("#f4a6ba"), 14, 55, 55, 50},
        {QObject::tr("Lavender"), false, QColor("#a597f2"), 14, 55, 55, 50},
        {QObject::tr("Sky"), false, QColor("#6fb4ee"), 12, 55, 50, 50},
        {QObject::tr("Crisp and compact"), true, QColor(), 6, 25, 20, 60},
        {QObject::tr("Extra soft and round"), true, QColor(), 20, 80, 80, 45},
    };
    return p;
}
} // namespace

class SettingsWindow : public QWidget
{
public:
    SettingsWindow()
    {
        setWindowTitle(tr("TomoSoft Style Settings"));
        m_cfg = TomoConfig::load();
        m_saveTimer.setSingleShot(true);
        m_saveTimer.setInterval(150);
        connect(&m_saveTimer, &QTimer::timeout, this, [this]() { m_cfg.save(); });

        auto *root = new QHBoxLayout(this);
        auto *left = new QVBoxLayout;
        root->addLayout(left, 1);

        auto *form = new QFormLayout;
        left->addLayout(form);

        m_preset = new QComboBox;
        m_preset->addItem(tr("Custom"));
        for (const Preset &p : presets())
            m_preset->addItem(p.name);
        form->addRow(tr("Preset"), m_preset);

        m_follow = new QCheckBox(tr("Accent follows the colour scheme"));
        m_follow->setChecked(m_cfg.autoAccent);
        m_accentBtn = new QPushButton(tr("Choose accent colour..."));
        form->addRow(m_follow);
        form->addRow(tr("Accent"), m_accentBtn);
        updateAccentButton();

        addSlider(form, tr("Roundness"), 0, 24, m_cfg.radius, [this](int v) { m_cfg.radius = v; });
        addSlider(form, tr("Depth"), 0, 100, m_cfg.depth, [this](int v) { m_cfg.depth = v; });
        addSlider(form, tr("Shadow softness"), 0, 100, m_cfg.softness, [this](int v) { m_cfg.softness = v; });
        addSlider(form, tr("Contrast"), 0, 100, m_cfg.contrast, [this](int v) { m_cfg.contrast = v; });
        addSlider(form, tr("Menu / tooltip opacity"), 30, 100, m_cfg.menuOpacity, [this](int v) { m_cfg.menuOpacity = v; });
        addSlider(form, tr("Scroll bar width"), 6, 20, m_cfg.scrollbarWidth, [this](int v) { m_cfg.scrollbarWidth = v; });
        addSlider(form, tr("Control height"), 28, 48, m_cfg.controlHeight, [this](int v) { m_cfg.controlHeight = v; });
        addSlider(form, tr("Spacing"), 2, 14, m_cfg.spacing, [this](int v) { m_cfg.spacing = v; });
        addSlider(form, tr("Animation duration (ms)"), 60, 600, m_cfg.animationSpeed, [this](int v) { m_cfg.animationSpeed = v; });

        m_anim = new QCheckBox(tr("Animations"));
        m_anim->setChecked(m_cfg.animations);
        m_glow = new QCheckBox(tr("Soft accent glow"));
        m_glow->setChecked(m_cfg.glow);
        form->addRow(m_anim);
        form->addRow(m_glow);

        auto *reset = new QPushButton(tr("Reset to defaults"));
        left->addWidget(reset);
        left->addStretch(1);
        auto *hint = new QLabel(tr("Changes apply live to every application that uses the TomoSoft style.\n"
                                   "Menu opacity needs a compositor (KWin has one by default)."));
        hint->setWordWrap(true);
        left->addWidget(hint);

        root->addWidget(buildPreview(), 1);

        connect(m_preset, qOverload<int>(&QComboBox::activated), this, [this](int i) { applyPreset(i - 1); });
        connect(m_follow, &QCheckBox::toggled, this, [this](bool on) {
            m_cfg.autoAccent = on;
            changed();
        });
        connect(m_accentBtn, &QPushButton::clicked, this, [this]() {
            const QColor c = QColorDialog::getColor(m_cfg.accent, this, tr("Accent colour"));
            if (c.isValid()) {
                m_cfg.accent = c;
                m_cfg.autoAccent = false;
                m_follow->setChecked(false);
                changed();
            }
        });
        connect(m_anim, &QCheckBox::toggled, this, [this](bool on) {
            m_cfg.animations = on;
            changed();
        });
        connect(m_glow, &QCheckBox::toggled, this, [this](bool on) {
            m_cfg.glow = on;
            changed();
        });
        connect(reset, &QPushButton::clicked, this, [this]() {
            m_cfg = TomoConfig();
            syncControls();
            changed();
        });

        auto *tick = new QTimer(this);
        connect(tick, &QTimer::timeout, this, [this]() { m_progress->setValue((m_progress->value() + 1) % 101); });
        tick->start(60);
        resize(900, 640);
    }

private:
    void changed()
    {
        m_cfg.clamp();
        updateAccentButton();
        m_saveTimer.start();
    }

    void updateAccentButton()
    {
        m_accentBtn->setEnabled(!m_cfg.autoAccent);
        m_accentBtn->setStyleSheet(QString()); // keep the style's own look
        m_accentBtn->setText(m_cfg.autoAccent ? tr("(from the colour scheme)") : m_cfg.accent.name());
    }

    void addSlider(QFormLayout *form, const QString &label, int lo, int hi, int value, std::function<void(int)> setter)
    {
        auto *row = new QWidget;
        auto *h = new QHBoxLayout(row);
        h->setContentsMargins(0, 0, 0, 0);
        auto *s = new QSlider(Qt::Horizontal);
        s->setRange(lo, hi);
        s->setValue(value);
        auto *num = new QLabel(QString::number(value));
        num->setMinimumWidth(32);
        h->addWidget(s, 1);
        h->addWidget(num);
        form->addRow(label, row);
        m_sliders.push_back({s, num});
        m_setters.push_back(setter);
        const int idx = int(m_sliders.size()) - 1;
        connect(s, &QSlider::valueChanged, this, [this, idx, num](int v) {
            num->setText(QString::number(v));
            m_setters[std::size_t(idx)](v);
            m_preset->setCurrentIndex(0);
            changed();
        });
    }

    void syncControls()
    {
        const int values[] = {m_cfg.radius, m_cfg.depth, m_cfg.softness, m_cfg.contrast, m_cfg.menuOpacity,
                              m_cfg.scrollbarWidth, m_cfg.controlHeight, m_cfg.spacing, m_cfg.animationSpeed};
        for (std::size_t i = 0; i < m_sliders.size() && i < 9; ++i) {
            QSignalBlocker b(m_sliders[i].first);
            m_sliders[i].first->setValue(values[i]);
            m_sliders[i].second->setText(QString::number(values[i]));
        }
        QSignalBlocker b1(m_follow), b2(m_anim), b3(m_glow);
        m_follow->setChecked(m_cfg.autoAccent);
        m_anim->setChecked(m_cfg.animations);
        m_glow->setChecked(m_cfg.glow);
    }

    void applyPreset(int index)
    {
        if (index < 0 || index >= int(presets().size()))
            return;
        const Preset &p = presets()[std::size_t(index)];
        m_cfg.autoAccent = p.autoAccent;
        if (!p.autoAccent)
            m_cfg.accent = p.accent;
        m_cfg.radius = p.radius;
        m_cfg.depth = p.depth;
        m_cfg.softness = p.softness;
        m_cfg.contrast = p.contrast;
        syncControls();
        changed();
    }

    QWidget *buildPreview()
    {
        auto *box = new QGroupBox(tr("Preview"));
        auto *v = new QVBoxLayout(box);

        auto *row1 = new QHBoxLayout;
        auto *b1 = new QPushButton(tr("Button"));
        auto *b2 = new QPushButton(tr("Default"));
        b2->setDefault(true);
        auto *b3 = new QPushButton(tr("Checkable"));
        b3->setCheckable(true);
        b3->setChecked(true);
        auto *b4 = new QToolButton;
        b4->setText(tr("Flat"));
        b4->setAutoRaise(true);
        row1->addWidget(b1);
        row1->addWidget(b2);
        row1->addWidget(b3);
        row1->addWidget(b4);
        v->addLayout(row1);

        auto *row2 = new QHBoxLayout;
        auto *c1 = new QCheckBox(tr("Check"));
        c1->setChecked(true);
        auto *c2 = new QCheckBox(tr("Off"));
        auto *r1 = new QRadioButton(tr("Radio"));
        r1->setChecked(true);
        auto *r2 = new QRadioButton(tr("Other"));
        row2->addWidget(c1);
        row2->addWidget(c2);
        row2->addWidget(r1);
        row2->addWidget(r2);
        v->addLayout(row2);

        auto *sl = new QSlider(Qt::Horizontal);
        sl->setValue(40);
        v->addWidget(sl);
        m_progress = new QProgressBar;
        m_progress->setTextVisible(false);
        v->addWidget(m_progress);
        auto *busy = new QProgressBar;
        busy->setRange(0, 0);
        busy->setTextVisible(false);
        v->addWidget(busy);

        auto *edit = new QLineEdit;
        edit->setPlaceholderText(tr("Type something..."));
        v->addWidget(edit);
        auto *combo = new QComboBox;
        combo->addItems({tr("First choice"), tr("Second choice"), tr("Third choice")});
        v->addWidget(combo);
        auto *spin = new QSpinBox;
        spin->setValue(7);
        v->addWidget(spin);

        auto *tabs = new QTabWidget;
        tabs->addTab(new QLabel(tr("  A soft, animated tab page.")), tr("General"));
        tabs->addTab(new QLabel(tr("  Hover and click things to see the motion.")), tr("Motion"));
        v->addWidget(tabs, 1);
        return box;
    }

    TomoConfig m_cfg;
    QTimer m_saveTimer;
    QComboBox *m_preset = nullptr;
    QCheckBox *m_follow = nullptr;
    QCheckBox *m_anim = nullptr;
    QCheckBox *m_glow = nullptr;
    QPushButton *m_accentBtn = nullptr;
    QProgressBar *m_progress = nullptr;
    std::vector<std::pair<QSlider *, QLabel *>> m_sliders;
    std::vector<std::function<void(int)>> m_setters;
};

int main(int argc, char **argv)
{
    QApplication app(argc, argv);
    QApplication::setApplicationName(QStringLiteral("tomosoft-settings"));
    QApplication::setApplicationDisplayName(QObject::tr("TomoSoft Style Settings"));
    bool styleFound = false;
    if (QStyleFactory::keys().contains(QStringLiteral("tomosoft"), Qt::CaseInsensitive)) {
        QApplication::setStyle(QStyleFactory::create(QStringLiteral("tomosoft")));
        styleFound = true;
    }
    SettingsWindow w;
    if (!styleFound)
        w.setWindowTitle(w.windowTitle() + QObject::tr("  (style plugin not found - preview uses the default style)"));
    w.show();
    return app.exec();
}
