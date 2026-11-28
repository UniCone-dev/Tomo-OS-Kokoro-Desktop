.pragma library

// ---------------------------------------------------------------- locale helpers
function langOf(loc) {
    var n = (loc && loc.name) ? String(loc.name) : "en";
    var l = n.split(/[_.@-]/)[0].toLowerCase();
    if (!l || l === "c" || l === "posix")
        l = "en";
    return l;
}

// Compact date with weekday, in the order that is natural for the language
// (ja: 2026年11月13日(金)  -  like the reference desktop)
function compactDatePattern(lang) {
    if (lang === "ja") return "yyyy年M月d日(ddd)";
    if (lang === "zh") return "yyyy年M月d日 ddd";
    if (lang === "ko") return "yyyy년 M월 d일 (ddd)";
    return "d MMMM yyyy (ddd)";
}

var LOCALES = [
    ["System default", ""],
    ["English (India)", "en_IN"], ["English (US)", "en_US"], ["English (UK)", "en_GB"],
    ["हिन्दी (Hindi)", "hi_IN"], ["日本語 (Japanese)", "ja_JP"], ["中文 (Chinese)", "zh_CN"],
    ["한국어 (Korean)", "ko_KR"], ["Español", "es_ES"], ["Français", "fr_FR"], ["Deutsch", "de_DE"],
    ["Português (Brasil)", "pt_BR"], ["Русский", "ru_RU"], ["Italiano", "it_IT"],
    ["বাংলা (Bengali)", "bn_IN"], ["தமிழ் (Tamil)", "ta_IN"], ["मराठी (Marathi)", "mr_IN"],
    ["ગુજરાતી (Gujarati)", "gu_IN"], ["ਪੰਜਾਬੀ (Punjabi)", "pa_IN"], ["اردو (Urdu)", "ur_PK"],
    ["العربية (Arabic)", "ar_SA"], ["Türkçe", "tr_TR"], ["Bahasa Indonesia", "id_ID"],
    ["Nederlands", "nl_NL"], ["Polski", "pl_PL"], ["Tiếng Việt", "vi_VN"], ["ไทย", "th_TH"]
];

// ---------------------------------------------------------------- weather texts
// order: clear, mostly clear, partly cloudy, overcast, fog, drizzle, rain, snow, rain showers, snow showers, thunderstorm
var WX = {
    en: ["Clear sky", "Mostly clear", "Partly cloudy", "Overcast", "Fog", "Drizzle", "Rain", "Snow", "Rain showers", "Snow showers", "Thunderstorm"],
    ja: ["快晴", "晴れ", "薄曇り", "曇り", "霧", "霧雨", "雨", "雪", "にわか雨", "にわか雪", "雷雨"],
    hi: ["साफ़ आसमान", "अधिकतर साफ़", "आंशिक बादल", "घने बादल", "कोहरा", "बूंदाबांदी", "बारिश", "बर्फ़बारी", "बौछारें", "बर्फ़ की बौछारें", "आंधी-तूफ़ान"],
    es: ["Despejado", "Mayormente despejado", "Parcialmente nublado", "Nublado", "Niebla", "Llovizna", "Lluvia", "Nieve", "Chubascos", "Nevadas", "Tormenta"],
    fr: ["Ciel dégagé", "Plutôt dégagé", "Partiellement nuageux", "Couvert", "Brouillard", "Bruine", "Pluie", "Neige", "Averses", "Averses de neige", "Orage"],
    de: ["Klar", "Überwiegend klar", "Teilweise bewölkt", "Bedeckt", "Nebel", "Nieselregen", "Regen", "Schnee", "Regenschauer", "Schneeschauer", "Gewitter"],
    pt: ["Céu limpo", "Predominantemente limpo", "Parcialmente nublado", "Nublado", "Neblina", "Garoa", "Chuva", "Neve", "Pancadas de chuva", "Pancadas de neve", "Trovoada"],
    ru: ["Ясно", "Малооблачно", "Переменная облачность", "Пасмурно", "Туман", "Морось", "Дождь", "Снег", "Ливень", "Снегопад", "Гроза"],
    zh: ["晴", "大部晴朗", "多云", "阴", "雾", "毛毛雨", "雨", "雪", "阵雨", "阵雪", "雷暴"],
    ko: ["맑음", "대체로 맑음", "구름 조금", "흐림", "안개", "이슬비", "비", "눈", "소나기", "소낙눈", "뇌우"],
    it: ["Sereno", "Prevalentemente sereno", "Parzialmente nuvoloso", "Coperto", "Nebbia", "Pioviggine", "Pioggia", "Neve", "Rovesci", "Rovesci di neve", "Temporale"]
};

// keys: low, high, humidity, wind, feels, updated, setCity, loading, offline, notFound
var UI = {
    en: {low: "Low", high: "High", humidity: "Humidity", wind: "Wind", feels: "Feels like", updated: "Updated", setCity: "Set your city", loading: "Updating…", offline: "Offline", notFound: "City not found"},
    ja: {low: "最低", high: "最高", humidity: "湿度", wind: "風速", feels: "体感", updated: "更新", setCity: "都市を設定", loading: "更新中…", offline: "オフライン", notFound: "都市が見つかりません"},
    hi: {low: "न्यूनतम", high: "अधिकतम", humidity: "आर्द्रता", wind: "हवा", feels: "महसूस", updated: "अपडेट", setCity: "अपना शहर चुनें", loading: "अपडेट हो रहा है…", offline: "ऑफ़लाइन", notFound: "शहर नहीं मिला"},
    es: {low: "Mín.", high: "Máx.", humidity: "Humedad", wind: "Viento", feels: "Sensación", updated: "Actualizado", setCity: "Elige tu ciudad", loading: "Actualizando…", offline: "Sin conexión", notFound: "Ciudad no encontrada"},
    fr: {low: "Min", high: "Max", humidity: "Humidité", wind: "Vent", feels: "Ressenti", updated: "Mis à jour", setCity: "Choisissez une ville", loading: "Mise à jour…", offline: "Hors ligne", notFound: "Ville introuvable"},
    de: {low: "Min", high: "Max", humidity: "Feuchte", wind: "Wind", feels: "Gefühlt", updated: "Aktualisiert", setCity: "Stadt festlegen", loading: "Aktualisiere…", offline: "Offline", notFound: "Stadt nicht gefunden"},
    pt: {low: "Mín.", high: "Máx.", humidity: "Umidade", wind: "Vento", feels: "Sensação", updated: "Atualizado", setCity: "Defina a cidade", loading: "Atualizando…", offline: "Offline", notFound: "Cidade não encontrada"},
    ru: {low: "Мин.", high: "Макс.", humidity: "Влажность", wind: "Ветер", feels: "Ощущается", updated: "Обновлено", setCity: "Укажите город", loading: "Обновление…", offline: "Нет сети", notFound: "Город не найден"},
    zh: {low: "最低", high: "最高", humidity: "湿度", wind: "风速", feels: "体感", updated: "更新", setCity: "设置城市", loading: "更新中…", offline: "离线", notFound: "未找到城市"},
    ko: {low: "최저", high: "최고", humidity: "습도", wind: "풍속", feels: "체감", updated: "업데이트", setCity: "도시를 설정하세요", loading: "업데이트 중…", offline: "오프라인", notFound: "도시를 찾을 수 없음"},
    it: {low: "Min", high: "Max", humidity: "Umidità", wind: "Vento", feels: "Percepita", updated: "Aggiornato", setCity: "Imposta la città", loading: "Aggiornamento…", offline: "Offline", notFound: "Città non trovata"}
};

// notes: placeholder, saved, unsaved, saveError, loaded
var NOTES = {
    en: {placeholder: "Write a note here…", saved: "Saved", unsaved: "Unsaved changes", saveError: "Could not save", loaded: "Loaded"},
    ja: {placeholder: "ここにメモを書く…", saved: "保存しました", unsaved: "未保存の変更", saveError: "保存できませんでした", loaded: "読み込みました"},
    hi: {placeholder: "यहाँ नोट लिखें…", saved: "सेव हो गया", unsaved: "बिना सेव किए बदलाव", saveError: "सेव नहीं हो सका", loaded: "लोड हो गया"},
    es: {placeholder: "Escribe una nota aquí…", saved: "Guardado", unsaved: "Cambios sin guardar", saveError: "No se pudo guardar", loaded: "Cargado"},
    fr: {placeholder: "Écrivez une note ici…", saved: "Enregistré", unsaved: "Modifications non enregistrées", saveError: "Échec de l’enregistrement", loaded: "Chargé"},
    de: {placeholder: "Notiz hier schreiben…", saved: "Gespeichert", unsaved: "Ungespeicherte Änderungen", saveError: "Speichern fehlgeschlagen", loaded: "Geladen"},
    pt: {placeholder: "Escreva uma nota aqui…", saved: "Salvo", unsaved: "Alterações não salvas", saveError: "Não foi possível salvar", loaded: "Carregado"},
    ru: {placeholder: "Напишите заметку…", saved: "Сохранено", unsaved: "Есть несохранённые изменения", saveError: "Не удалось сохранить", loaded: "Загружено"},
    zh: {placeholder: "在这里写笔记…", saved: "已保存", unsaved: "有未保存的更改", saveError: "保存失败", loaded: "已载入"},
    ko: {placeholder: "여기에 메모를 쓰세요…", saved: "저장됨", unsaved: "저장되지 않은 변경", saveError: "저장할 수 없음", loaded: "불러옴"},
    it: {placeholder: "Scrivi una nota qui…", saved: "Salvato", unsaved: "Modifiche non salvate", saveError: "Impossibile salvare", loaded: "Caricato"}
};

function weatherNames(lang) { return WX[lang] || WX.en; }
function ui(lang) { return UI[lang] || UI.en; }
function notesText(lang) { return NOTES[lang] || NOTES.en; }

function wmoIndex(c) {
    if (c === 0) return 0;
    if (c === 1) return 1;
    if (c === 2) return 2;
    if (c === 3) return 3;
    if (c === 45 || c === 48) return 4;
    if (c >= 51 && c <= 57) return 5;
    if (c >= 61 && c <= 67) return 6;
    if (c >= 71 && c <= 77) return 7;
    if (c >= 80 && c <= 82) return 8;
    if (c >= 85 && c <= 86) return 9;
    if (c >= 95) return 10;
    return 2;
}

var EMOJI = ["☀️", "🌤️", "⛅", "☁️", "🌫️", "🌦️", "🌧️", "🌨️", "🌦️", "🌨️", "⛈️"];
var EMOJI_NIGHT = ["🌙", "🌙", "☁️", "☁️", "🌫️", "🌦️", "🌧️", "🌨️", "🌦️", "🌨️", "⛈️"];
var ICONS = ["weather-clear", "weather-few-clouds", "weather-clouds", "weather-overcast", "weather-fog",
             "weather-showers-scattered", "weather-showers", "weather-snow", "weather-showers-scattered",
             "weather-snow-scattered", "weather-storm"];
var ICONS_NIGHT = ["weather-clear-night", "weather-few-clouds-night", "weather-clouds-night", "weather-overcast", "weather-fog",
                   "weather-showers-scattered-night", "weather-showers-night", "weather-snow-night", "weather-showers-scattered-night",
                   "weather-snow-scattered-night", "weather-storm-night"];

function emojiFor(idx, isDay) { return (isDay ? EMOJI : EMOJI_NIGHT)[idx]; }
function iconFor(idx, isDay) { return (isDay ? ICONS : ICONS_NIGHT)[idx]; }

// East-Asian languages put the label after the time ("15:05 更新"), others before ("Updated 15:05")
function updatedText(lang, timeStr) {
    var t = ui(lang).updated;
    return (lang === "ja" || lang === "zh" || lang === "ko") ? (timeStr + " " + t) : (t + " " + timeStr);
}

// ---------------------------------------------------------------- notes / shell helpers
function utf8Bytes(str) {
    var out = [];
    for (var i = 0; i < str.length; i++) {
        var c = str.charCodeAt(i);
        if (c >= 0xD800 && c <= 0xDBFF && i + 1 < str.length) {
            var d = str.charCodeAt(i + 1);
            if (d >= 0xDC00 && d <= 0xDFFF) {
                c = 0x10000 + ((c - 0xD800) << 10) + (d - 0xDC00);
                i++;
            }
        }
        if (c < 0x80) out.push(c);
        else if (c < 0x800) out.push(0xC0 | (c >> 6), 0x80 | (c & 63));
        else if (c < 0x10000) out.push(0xE0 | (c >> 12), 0x80 | ((c >> 6) & 63), 0x80 | (c & 63));
        else out.push(0xF0 | (c >> 18), 0x80 | ((c >> 12) & 63), 0x80 | ((c >> 6) & 63), 0x80 | (c & 63));
    }
    return out;
}

function base64(str) {
    var T = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    var b = utf8Bytes(String(str));
    var s = "";
    for (var i = 0; i < b.length; i += 3) {
        var n = (b[i] << 16) | ((b[i + 1] || 0) << 8) | (b[i + 2] || 0);
        s += T.charAt((n >> 18) & 63) + T.charAt((n >> 12) & 63)
           + (i + 1 < b.length ? T.charAt((n >> 6) & 63) : "=")
           + (i + 2 < b.length ? T.charAt(n & 63) : "=");
    }
    return s;
}

// Quote a path for /bin/sh; a leading "~" becomes "$HOME".
function shq(path) {
    var p = String(path);
    if (p === "~") return "\"$HOME\"";
    var prefix = "";
    if (p.indexOf("~/") === 0) {
        prefix = "\"$HOME\"";
        p = p.slice(1);
    }
    return prefix + "'" + p.replace(/'/g, "'\\''") + "'";
}

function urlToPath(u) {
    var s = String(u).replace(/^file:\/\//, "");
    try { return decodeURIComponent(s); } catch (e) { return s; }
}
