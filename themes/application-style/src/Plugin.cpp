// Copyright (c) 2026 UniCone-dev <https://github.com/UniCone-dev>
// SPDX-License-Identifier: MIT
#include <QStylePlugin>

#include "TomoSoftStyle.h"

class TomoSoftStylePlugin : public QStylePlugin
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QStyleFactoryInterface_iid FILE "tomosoft.json")
public:
    QStyle *create(const QString &key) override
    {
        if (key.compare(QLatin1String("tomosoft"), Qt::CaseInsensitive) == 0)
            return new TomoSoftStyle;
        return nullptr;
    }
};

#include "Plugin.moc"
