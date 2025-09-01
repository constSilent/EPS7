// utils/Highlighter.js
.pragma library

// --- helpers ---
function htmlEscape(s) {
    s = (s || "").toString();
    return s.replace(/&/g,"&amp;").replace(/</g,"&lt;").replace(/>/g,"&gt;");
}
function span(m, style) { return '<span style="' + style + '">' + m + '</span>'; }

// Bazowe rozmiary w PX (Qt RichText często ignoruje %/em)
var SIZE_ALPHA_PX = 18;   // ~150% bazowego 12px
var SIZE_CTA_PX   = 25;
var SIZE_QRF_PX   = 25;
var SIZE_ROAM_PX   = 20;

// Autolink: http(s)://… oraz mumble://…
function linkify(t) {
    t = t.replace(/\b((?:https?:\/\/)[^\s<>"']+)/gi, function(_m, u){
        return '<a href="' + u + '">' + u + '</a>';
    });
    t = t.replace(/\b(mumble:\/\/[^\s<>"']+)/gi, function(_m, u){
        return '<a href="' + u + '">' + u + '</a>';
    });
    return t;
}

// Główna funkcja kolorująca
function colorizeContent(msg) {
    // 1) escape + \n -> <br>
    var t = htmlEscape(msg).replace(/\n/g, "<br>");

    // 2) autolink zanim dodamy kolejne <span> (żeby regexy nie trafiały w tagi)
    t = linkify(t);

    // 3) reguły specjalne
    // ALPHA — czerwone, bardzo grube, większe
    t = t.replace(/\balpha\b/gi, function(m) {
        return span(m.toUpperCase(), "color:#ffd34d; font-weight:900; font-size:" + SIZE_ALPHA_PX + "px");
    });

    t = t.replace(/\bgamma\b/gi, function(m) {
        return span(m.toUpperCase(), "color:#ffd34d; font-weight:900; font-size:" + SIZE_ALPHA_PX + "px");
    });

    t = t.replace(/\bgama\b/gi, function(m) {
        return span(m.toUpperCase(), "color:#ffd34d; font-weight:900; font-size:" + SIZE_ALPHA_PX + "px");
    });

    t = t.replace(/\bbeta\b/gi, function(m) {
        return span(m.toUpperCase(), "color:#ffd34d; font-weight:900; font-size:" + SIZE_ALPHA_PX + "px");
    });

    t = t.replace(/\broam\b/gi, function(m) {
        return span(m.toUpperCase(), "color:#58d68d; font-weight:900; font-size:" + SIZE_ROAM_PX + "px");
    });

    t = t.replace(/\broaming\b/gi, function(m) {
        return span(m.toUpperCase(), "color:#58d68d; font-weight:900; font-size:" + SIZE_ROAM_PX + "px");
    });

    // CTA — żółte, pogrubione, większe
    t = t.replace(/\bcta\b/gi, function(m) {
        return span(m.toUpperCase(), "color:#ff4444; font-weight:800; font-size:" + SIZE_CTA_PX + "px");
    });

    // Purple I..X / 1..10 — fiolet
    t = t.replace(/\bPurple\s+(?:[1-9]|10|I{1,3}|IV|V|VI|VII|VIII|IX|X)\b/gi,
                  function(m){ return span(m, "color:#b56bff;"); });

    // QRF — pomarańcz + pogrubienie
    
    t = t.replace(/\bqrf\b/gi, function(m) {
        return span(m.toUpperCase(), "color:#ff7d03; font-weight:800; font-size:" + SIZE_QRF_PX + "px");
    });

    // ASAP / NOW — czerwone, pogrubione (lekko większe)
    t = t.replace(/\bASAP\b/gi, function(m){
        return span(m, "color:#ff5555; font-weight:800; font-size:14px; font-style:italic;");
    });
    t = t.replace(/\bNOW\b/gi, function(m){
        return span(m, "color:#ff6666; font-weight:900; font-size:14px;");
    });

    // Godziny HH:MM (24h) — cyjan + bold
    t = t.replace(/\b(?:[01]?\d|2[0-3]):[0-5]\d\b/g, function(m){
        return span(m, "color:#00eaff; font-weight:bold;");
    });

    // Czas w minutach: 15m / 10 min / 5mins — cyjan + bold
    t = t.replace(/\b(\d+)\s*(?:m|min|mins)\b/gi, function(m){
        return span(m, "color:#00eaff; font-weight:bold;");
    });

    // 4) słowa-klucze (nagłówki) — białe + bold
    var kws = [
        /\bFC\b/gi,
        /\bFleet name\b/gi,
        /\bFormup\b/gi,
        /\bFormoup\b/gi,       // literówka też
        /\bLocation\b/gi,
        /\bFormup time\b/gi,
        /\bDuration\b/gi,
        /\bComms\b/gi,
        /\bShips\b/gi,
        /\bSRP\b/gi,
        /\bFleet\b/gi,
        /\bDetails\b/gi,
        /\bAdditional Information\b/gi
    ];
    for (var i = 0; i < kws.length; ++i) {
        t = t.replace(kws[i], function(m){
            return span(m, "color:#ffffff; font-weight:bold;");
        });
    }

    return t;
}
