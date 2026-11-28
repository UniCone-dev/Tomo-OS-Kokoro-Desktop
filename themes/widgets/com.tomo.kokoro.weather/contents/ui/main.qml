import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "Kokoro.js" as K

PlasmoidItem {
    id: root

    // The black box fix: do not let Plasma paint its own (dark) frame behind the card.
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    width: 262
    height: 250
    Layout.minimumWidth: 190
    Layout.minimumHeight: 170
    Layout.preferredWidth: 262
    Layout.preferredHeight: 250

    readonly property var cfg: plasmoid.configuration
    readonly property var loc: (cfg.localeOverride && cfg.localeOverride.length > 0) ? Qt.locale(cfg.localeOverride) : Qt.locale()
    readonly property string lang: K.langOf(loc)
    readonly property var tr: K.ui(lang)
    readonly property var names: K.weatherNames(lang)
    readonly property real sc: (cfg.autoScale ? Math.max(0.55, Math.min(card.contentW / 232, card.contentH / 214)) : 1.0) * cfg.fontScale / 100.0
    readonly property string family: cfg.fontFamily.length > 0 ? cfg.fontFamily : Qt.application.font.family
    readonly property color txt: cfg.textColor

    // data
    property string cityLabel: ""
    property string statusKey: ""            // "", loading, offline, notFound, setCity
    property bool hasData: false
    property real temp: 0
    property real feels: 0
    property real low: 0
    property real high: 0
    property real hum: 0
    property real windSp: 0
    property int idx: 3
    property bool isDay: true
    property string updatedTime: ""
    property var forecast: []
    property int requestId: 0

    readonly property string reloadKey: [cfg.city, cfg.latitude, cfg.longitude, cfg.useManualCoords,
                                         cfg.temperatureUnit, cfg.windUnit, cfg.localizeCityName, lang].join("|")
    onReloadKeyChanged: debounce.restart()

    function unitSuffix() { return cfg.showDegreeUnit ? (cfg.temperatureUnit === 1 ? "°F" : "°C") : "°"; }
    function fmtTemp(v) { return Math.round(v) + unitSuffix(); }
    function windUnitText() { return ["km/h", "m/s", "mph", "kn"][cfg.windUnit] || "km/h"; }
    function windApi() { return ["kmh", "ms", "mph", "kn"][cfg.windUnit] || "kmh"; }

    readonly property var stats: {
        var a = [];
        if (!hasData) return a;
        if (cfg.showLow) a.push({v: fmtTemp(low), l: tr.low});
        if (cfg.showHigh) a.push({v: fmtTemp(high), l: tr.high});
        if (cfg.showHumidity) a.push({v: Math.round(hum) + "%", l: tr.humidity});
        if (cfg.showWind) a.push({v: Math.round(windSp) + " " + windUnitText(), l: tr.wind});
        return a;
    }

    readonly property string headline: {
        if (statusKey === "setCity") return tr.setCity;
        if (statusKey === "notFound") return tr.notFound;
        return cityLabel.length > 0 ? cityLabel : String(cfg.city);
    }
    readonly property string conditionText: hasData ? names[idx] : (statusKey === "loading" ? tr.loading : (statusKey === "offline" ? tr.offline : ""))

    function getJson(url, cb) {
        var xhr = new XMLHttpRequest();
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            if (xhr.status >= 200 && xhr.status < 300) {
                try { cb(JSON.parse(xhr.responseText), null); } catch (e) { cb(null, "parse"); }
            } else {
                cb(null, "http");
            }
        };
        xhr.open("GET", url);
        xhr.send();
    }

    function reload() {
        var id = ++requestId;
        var city = String(cfg.city).trim();
        if (cfg.useManualCoords) {
            var latT = String(cfg.latitude).trim(), lonT = String(cfg.longitude).trim();
            var la = Number(latT), lo = Number(lonT);
            if (latT === "" || lonT === "" || isNaN(la) || isNaN(lo) || Math.abs(la) > 90 || Math.abs(lo) > 180) {
                statusKey = "setCity"; hasData = false; return;
            }
            cityLabel = city;
            fetchWeather(la, lo, id);
            return;
        }
        if (city === "") { statusKey = "setCity"; hasData = false; return; }
        statusKey = "loading";
        var parts = city.split(",");
        var name = parts[0].trim();
        var qual = parts.slice(1).join(",").trim().toLowerCase();
        var url = "https://geocoding-api.open-meteo.com/v1/search?name=" + encodeURIComponent(name)
                + "&count=10&language=" + lang + "&format=json";
        getJson(url, function (data, err) {
            if (id !== root.requestId) return;
            if (err) { root.statusKey = "offline"; return; }
            var res = data.results || [];
            if (res.length === 0) { root.statusKey = "notFound"; root.hasData = false; return; }
            var pick = res[0];
            if (qual !== "") {
                for (var i = 0; i < res.length; i++) {
                    var hay = ((res[i].country || "") + " " + (res[i].admin1 || "") + " " + (res[i].country_code || "")).toLowerCase();
                    if (hay.indexOf(qual) >= 0) { pick = res[i]; break; }
                }
            }
            root.cityLabel = cfg.localizeCityName ? pick.name : name;
            root.fetchWeather(pick.latitude, pick.longitude, id);
        });
    }

    function fetchWeather(lat, lon, id) {
        var url = "https://api.open-meteo.com/v1/forecast?latitude=" + lat + "&longitude=" + lon
                + "&current=temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m,is_day"
                + "&daily=weather_code,temperature_2m_max,temperature_2m_min"
                + "&temperature_unit=" + (cfg.temperatureUnit === 1 ? "fahrenheit" : "celsius")
                + "&wind_speed_unit=" + windApi() + "&forecast_days=7&timezone=auto";
        getJson(url, function (data, err) {
            if (id !== root.requestId) return;
            if (err || !data.current) { root.statusKey = root.hasData ? "" : "offline"; return; }
            var c = data.current, d = data.daily;
            root.temp = c.temperature_2m;
            root.feels = c.apparent_temperature;
            root.hum = c.relative_humidity_2m;
            root.windSp = c.wind_speed_10m;
            root.idx = K.wmoIndex(Number(c.weather_code));
            root.isDay = c.is_day === 1;
            if (d && d.temperature_2m_min) { root.low = d.temperature_2m_min[0]; root.high = d.temperature_2m_max[0]; }
            var f = [];
            if (d && d.time) {
                for (var i = 1; i < d.time.length && f.length < cfg.forecastDays; i++)
                    f.push({date: new Date(d.time[i] + "T12:00:00"), idx: K.wmoIndex(Number(d.weather_code[i])),
                            hi: d.temperature_2m_max[i], lo: d.temperature_2m_min[i]});
            }
            root.forecast = f;
            root.updatedTime = root.loc.toString(new Date(), root.loc.timeFormat(Locale.ShortFormat));
            root.hasData = true;
            root.statusKey = "";
        });
    }

    Timer { id: debounce; interval: 500; repeat: false; onTriggered: root.reload() }
    Timer {
        interval: Math.max(5, Number(cfg.refreshMinutes) || 15) * 60000
        running: true
        repeat: true
        onTriggered: root.reload()
    }
    Component.onCompleted: reload()

    GlassCard {
        id: card
        anchors.fill: parent
        baseColor: cfg.backgroundColor
        gradientColor: cfg.backgroundColor2
        gradientEnabled: cfg.useGradient
        gradientDirection: cfg.gradientDirection
        fillOpacity: cfg.opacity / 100.0
        radius: cfg.cornerRadius
        borderWidth: cfg.borderWidth
        borderColor: cfg.borderColor
        borderOpacity: cfg.borderOpacity / 100.0
        shadowEnabled: cfg.shadowEnabled
        shadowStrength: cfg.shadowStrength / 100.0
        shineStyle: cfg.shineStyle
        shineStrength: cfg.shineStrength / 100.0

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: cfg.padding * root.sc
            spacing: 3 * root.sc

            Text {
                Layout.fillWidth: true
                text: root.headline
                color: root.txt
                font.family: root.family
                font.pixelSize: Math.round(14 * root.sc)
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                style: cfg.textShadow ? Text.Raised : Text.Normal
                styleColor: Qt.rgba(0, 0, 0, 0.35)
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8 * root.sc
                WeatherIcon {
                    Layout.preferredWidth: 50 * root.sc
                    Layout.preferredHeight: 50 * root.sc
                    size: 50 * root.sc
                    idx: root.idx
                    isDay: root.isDay
                    style: cfg.iconStyle
                    opacity: root.hasData ? 1.0 : 0.45
                }
                Item { Layout.fillWidth: true }
                ColumnLayout {
                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                    spacing: 0
                    Text {
                        Layout.alignment: Qt.AlignRight
                        text: root.hasData ? root.fmtTemp(root.temp) : "--°"
                        color: root.txt
                        font.family: root.family
                        font.pixelSize: Math.round(44 * root.sc)
                        font.weight: Font.Bold
                        style: cfg.textShadow ? Text.Raised : Text.Normal
                        styleColor: Qt.rgba(0, 0, 0, 0.35)
                    }
                    Text {
                        Layout.alignment: Qt.AlignRight
                        text: root.conditionText
                        color: root.txt
                        opacity: 0.85
                        font.family: root.family
                        font.pixelSize: Math.round(13 * root.sc)
                        font.weight: Font.DemiBold
                    }
                }
            }

            Text {
                visible: cfg.showFeelsLike && root.hasData
                Layout.alignment: Qt.AlignRight
                text: root.tr.feels + " " + root.fmtTemp(root.feels)
                color: root.txt
                opacity: 0.7
                font.family: root.family
                font.pixelSize: Math.round(11 * root.sc)
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 2 * root.sc
                Layout.preferredHeight: 1
                color: Qt.rgba(root.txt.r, root.txt.g, root.txt.b, 0.22)
            }

            RowLayout {
                visible: root.stats.length > 0
                Layout.fillWidth: true
                Repeater {
                    model: root.stats
                    delegate: ColumnLayout {
                        id: statCol
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        spacing: 0
                        Text {
                            Layout.fillWidth: true
                            text: statCol.modelData.v
                            color: root.txt
                            font.family: root.family
                            font.pixelSize: Math.round(14 * root.sc)
                            font.weight: Font.DemiBold
                            horizontalAlignment: statCol.index === 0 ? Text.AlignLeft : (statCol.index === root.stats.length - 1 ? Text.AlignRight : Text.AlignHCenter)
                        }
                        Text {
                            Layout.fillWidth: true
                            text: statCol.modelData.l
                            color: root.txt
                            opacity: 0.68
                            font.family: root.family
                            font.pixelSize: Math.round(10 * root.sc)
                            horizontalAlignment: statCol.index === 0 ? Text.AlignLeft : (statCol.index === root.stats.length - 1 ? Text.AlignRight : Text.AlignHCenter)
                        }
                    }
                }
            }

            RowLayout {
                visible: cfg.showForecast && root.hasData && root.forecast.length > 0
                Layout.fillWidth: true
                Layout.topMargin: 4 * root.sc
                Repeater {
                    model: root.forecast
                    delegate: ColumnLayout {
                        id: fcCol
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 0
                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: root.loc.toString(fcCol.modelData.date, "ddd")
                            color: root.txt
                            opacity: 0.75
                            font.family: root.family
                            font.pixelSize: Math.round(10 * root.sc)
                        }
                        WeatherIcon {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: 24 * root.sc
                            Layout.preferredHeight: 24 * root.sc
                            size: 24 * root.sc
                            idx: fcCol.modelData.idx
                            isDay: true
                            style: cfg.iconStyle
                        }
                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: Math.round(fcCol.modelData.hi) + "° / " + Math.round(fcCol.modelData.lo) + "°"
                            color: root.txt
                            font.family: root.family
                            font.pixelSize: Math.round(10 * root.sc)
                        }
                    }
                }
            }

            Item { Layout.fillHeight: true }

            RowLayout {
                Layout.fillWidth: true
                visible: cfg.showAttribution || (cfg.showUpdated && root.updatedTime.length > 0)
                Text {
                    visible: cfg.showAttribution
                    text: "Open-Meteo"
                    color: root.txt
                    opacity: 0.45
                    font.pixelSize: Math.round(8 * root.sc)
                }
                Item { Layout.fillWidth: true }
                Text {
                    visible: cfg.showUpdated && root.updatedTime.length > 0
                    text: K.updatedText(root.lang, root.updatedTime)
                    color: root.txt
                    opacity: 0.55
                    font.family: root.family
                    font.pixelSize: Math.round(9 * root.sc)
                }
            }
        }
    }
}
