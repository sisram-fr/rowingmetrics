import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.UserProfile;
import Toybox.WatchUi;

// Écran principal de la séance.
//   [icône TEMPS]        libellé (START avant le départ, PAUSE en pause)
//   12:34                temps (avant le départ : type de séance, AVIRON ou CARDIO)
//   [icône COUPS/MIN]    libellé
//   28                   cadence (grande police)
//   [FC]    | [COUPS]    grille 2 x 2
//   142     | 245
//   [MOY]   | [KCAL]
//   27      | 85
class RowingView extends WatchUi.View {

    // Icônes (dessinées en vectoriel pour s'adapter à toutes les résolutions)
    const ICON_TIME = 0;
    const ICON_RATE = 1;
    const ICON_HR = 2;
    const ICON_STROKES = 3;
    const ICON_AVG = 4;
    const ICON_KCAL = 5;

    const LABEL_FONT = Graphics.FONT_XTINY;
    const COLOR_LABEL = Graphics.COLOR_LT_GRAY;
    const COLOR_ACCENT = 0x1E88E5;
    const COLOR_KCAL = Graphics.COLOR_ORANGE;
    const COLOR_START = Graphics.COLOR_GREEN;
    const COLOR_PAUSE = Graphics.COLOR_ORANGE;

    // Couples (police de la cadence, police des autres valeurs), du plus grand au plus petit.
    // On garde le premier dont la hauteur totale tient à l'écran.
    hidden var _fontPairs as Array<Array<Graphics.FontDefinition> >;
    hidden var _fallbackFonts as Array<Graphics.FontDefinition>;

    hidden var _s as RowingSession;
    hidden var _hrZones as Array<Number>? = null;
    hidden var _isRound as Boolean;

    hidden var _lblTime as String;
    hidden var _lblStart as String;
    hidden var _lblPaused as String;
    hidden var _lblRate as String;
    hidden var _lblHr as String;
    hidden var _lblStrokes as String;
    hidden var _lblAvg as String;
    hidden var _lblKcal as String;
    hidden var _typeRowing as String;
    hidden var _typeCardio as String;

    function initialize(session as RowingSession) {
        View.initialize();
        _s = session;

        _fontPairs = [
            [Graphics.FONT_NUMBER_THAI_HOT, Graphics.FONT_NUMBER_MILD],
            [Graphics.FONT_NUMBER_HOT, Graphics.FONT_NUMBER_MILD],
            [Graphics.FONT_NUMBER_MEDIUM, Graphics.FONT_MEDIUM],
            [Graphics.FONT_NUMBER_MILD, Graphics.FONT_SMALL],
            [Graphics.FONT_MEDIUM, Graphics.FONT_TINY]
        ];
        _fallbackFonts = [Graphics.FONT_NUMBER_THAI_HOT, Graphics.FONT_NUMBER_HOT,
                          Graphics.FONT_NUMBER_MEDIUM, Graphics.FONT_NUMBER_MILD,
                          Graphics.FONT_MEDIUM, Graphics.FONT_SMALL, Graphics.FONT_TINY,
                          Graphics.FONT_XTINY];

        _isRound = System.getDeviceSettings().screenShape == System.SCREEN_SHAPE_ROUND;

        try {
            _hrZones = UserProfile.getHeartRateZones(UserProfile.HR_ZONE_SPORT_GENERIC);
        } catch (e) {
            _hrZones = null;
        }

        _lblTime = WatchUi.loadResource(Rez.Strings.LabelTime) as String;
        _lblStart = WatchUi.loadResource(Rez.Strings.LabelStart) as String;
        _lblPaused = WatchUi.loadResource(Rez.Strings.LabelPaused) as String;
        _lblRate = WatchUi.loadResource(Rez.Strings.LabelRate) as String;
        _lblHr = WatchUi.loadResource(Rez.Strings.LabelHr) as String;
        _lblStrokes = WatchUi.loadResource(Rez.Strings.LabelStrokes) as String;
        _lblAvg = WatchUi.loadResource(Rez.Strings.LabelAvgRate) as String;
        _lblKcal = WatchUi.loadResource(Rez.Strings.LabelCalories) as String;
        _typeRowing = WatchUi.loadResource(Rez.Strings.TypeShortRowing) as String;
        _typeCardio = WatchUi.loadResource(Rez.Strings.TypeShortCardio) as String;
    }

    function onUpdate(dc as Dc) as Void {
        var fg = Graphics.COLOR_WHITE;
        dc.setColor(fg, Graphics.COLOR_BLACK);
        dc.clear();

        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;

        var lblH = dc.getFontHeight(LABEL_FONT);
        var avail = _isRound ? h * 0.90 : h * 0.96;

        // Choix du couple de polices le plus grand qui tient en hauteur.
        var bigF = _fontPairs[_fontPairs.size() - 1][0];
        var valF = _fontPairs[_fontPairs.size() - 1][1];
        for (var i = 0; i < _fontPairs.size(); i++) {
            var bh = dc.getFontHeight(_fontPairs[i][0]);
            var vh = dc.getFontHeight(_fontPairs[i][1]);
            if (lblH * 4 + vh * 3 + bh <= avail) {
                bigF = _fontPairs[i][0];
                valF = _fontPairs[i][1];
                break;
            }
        }
        var bigH = dc.getFontHeight(bigF);
        var valH = dc.getFontHeight(valF);
        var total = lblH * 4 + valH * 3 + bigH;

        var y = (h - total) / 2;

        // Temps (le libellé indique aussi l'état de la séance)
        var timeLbl = _lblTime;
        var timeCol = COLOR_LABEL;
        if (_s.state == _s.STATE_IDLE) {
            timeLbl = _lblStart;
            timeCol = COLOR_START;
        } else if (_s.state == _s.STATE_PAUSED) {
            timeLbl = _lblPaused;
            timeCol = COLOR_PAUSE;
        }
        drawLabel(dc, cx, y, y + lblH, rowWidth(dc, y, y + lblH) * 0.9, ICON_TIME, timeLbl, timeCol, timeCol);
        y += lblH;
        if (_s.state == _s.STATE_IDLE) {
            // Avant le départ, le temps (0:00) est remplacé par le type de séance.
            var typeTxt = (_s.activityType() == _s.TYPE_CARDIO) ? _typeCardio : _typeRowing;
            drawValue(dc, cx, y, y + valH, rowWidth(dc, y, y + valH) * 0.9, typeTxt, Graphics.FONT_MEDIUM, COLOR_LABEL);
        } else {
            drawValue(dc, cx, y, y + valH, rowWidth(dc, y, y + valH) * 0.9, formatTime(_s.timerMs()), valF, fg);
        }
        y += valH;

        // Cadence instantanée
        drawLabel(dc, cx, y, y + lblH, w * 0.8, ICON_RATE, _lblRate, COLOR_ACCENT, COLOR_LABEL);
        y += lblH;
        drawValue(dc, cx, y, y + bigH, w * 0.8, rateText(_s.strokeRate()), bigF, fg);
        y += bigH;

        // Grille 2 x 2
        var gridTop = y;
        var row1Bot = gridTop + lblH + valH;
        var row2Bot = row1Bot + lblH + valH;
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        var lw = rowWidth(dc, gridTop, gridTop);
        dc.drawLine(cx - lw / 2 + 4, gridTop, cx + lw / 2 - 4, gridTop);
        lw = rowWidth(dc, row1Bot, row1Bot);
        dc.drawLine(cx - lw / 2 + 4, row1Bot, cx + lw / 2 - 4, row1Bot);
        dc.drawLine(cx, gridTop, cx, row2Bot);

        var hr = _s.heartRate();
        var kcal = _s.calories();
        drawRow(dc, gridTop, lblH, valH, valF,
                ICON_HR, _lblHr, (hr != null) ? hr.toString() : "--", hrColor(hr, fg), hrColor(hr, Graphics.COLOR_RED),
                ICON_STROKES, _lblStrokes, _s.totalStrokes.toString(), fg, COLOR_ACCENT);
        drawRow(dc, row1Bot, lblH, valH, valF,
                ICON_AVG, _lblAvg, rateText(_s.avgRate()), fg, COLOR_ACCENT,
                ICON_KCAL, _lblKcal, (kcal != null) ? kcal.toString() : "--", fg, COLOR_KCAL);
    }

    // Une ligne de la grille : deux cellules (icône + libellé, puis valeur).
    hidden function drawRow(dc as Dc, yTop as Numeric, lblH as Numeric, valH as Numeric,
                            valF as Graphics.FontDefinition,
                            iconL as Number, lblL as String, valL as String, colL as Number, iconColL as Number,
                            iconR as Number, lblR as String, valR as String, colR as Number, iconColR as Number) as Void {
        var cx = dc.getWidth() / 2;
        var yMid = yTop + lblH;
        var yBot = yMid + valH;
        // La largeur visible varie avec la hauteur sur un écran rond : on la calcule
        // séparément pour la ligne des libellés et pour celle des valeurs.
        var lblW = rowWidth(dc, yTop, yMid) / 2 - 8;
        var valW = rowWidth(dc, yMid, yBot) / 2 - 8;
        // La valeur est centrée sous son libellé ; sa largeur est limitée par le bord
        // arrondi (côté extérieur) et par la ligne de séparation (côté intérieur).
        var half = (lblW / 2 < valW - lblW / 2) ? lblW / 2 : valW - lblW / 2;
        var maxValW = (half > 0) ? 2 * half : valW;
        var xL = cx - lblW / 2 - 4;
        var xR = cx + lblW / 2 + 4;

        drawLabel(dc, xL, yTop, yMid, lblW, iconL, lblL, iconColL, COLOR_LABEL);
        drawLabel(dc, xR, yTop, yMid, lblW, iconR, lblR, iconColR, COLOR_LABEL);
        drawValue(dc, xL, yMid, yBot, maxValW, valL, valF, colL);
        drawValue(dc, xR, yMid, yBot, maxValW, valR, valF, colR);
    }

    // Icône + libellé centrés. Si le libellé ne tient pas, l'icône reste seule :
    // la donnée est toujours identifiable.
    hidden function drawLabel(dc as Dc, x as Numeric, yTop as Numeric, yBot as Numeric, maxW as Numeric,
                              icon as Number, text as String, iconColor as Number, textColor as Number) as Void {
        var y = (yTop + yBot) / 2;
        var s = (yBot - yTop) * 0.62;
        var gap = s * 0.4;
        var tw = dc.getTextWidthInPixels(text, LABEL_FONT);
        if (s + gap + tw <= maxW) {
            var x0 = x - (s + gap + tw) / 2;
            drawIcon(dc, icon, x0 + s / 2, y, s, iconColor);
            dc.setColor(textColor, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x0 + s + gap, y, LABEL_FONT, text,
                        Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        } else {
            drawIcon(dc, icon, x, y, s, iconColor);
        }
    }

    // Valeur centrée, avec la police demandée ou une plus petite si elle ne tient pas.
    hidden function drawValue(dc as Dc, x as Numeric, yTop as Numeric, yBot as Numeric, maxW as Numeric,
                              text as String, font as Graphics.FontDefinition, color as Number) as Void {
        var maxH = yBot - yTop;
        var chosen = _fallbackFonts[_fallbackFonts.size() - 1];
        var start = _fallbackFonts.indexOf(font);
        if (start < 0) {
            start = 0;
        }
        for (var i = start; i < _fallbackFonts.size(); i++) {
            var dims = dc.getTextDimensions(text, _fallbackFonts[i]);
            if (dims[0] <= maxW && dims[1] <= maxH) {
                chosen = _fallbackFonts[i];
                break;
            }
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, (yTop + yBot) / 2, chosen, text,
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // ---- Icônes -----------------------------------------------------------

    // Dessine une icône de taille s centrée en (x, y).
    hidden function drawIcon(dc as Dc, kind as Number, x as Numeric, y as Numeric,
                             s as Numeric, color as Number) as Void {
        var r = s / 2.0;
        var pen = (s / 9.0 + 0.5).toNumber();
        if (pen < 1) { pen = 1; }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(pen);

        if (kind == ICON_TIME) {
            // Chronomètre
            dc.drawCircle(x, y + r * 0.15, r * 0.78);
            dc.fillRectangle(x - r * 0.2, y - r, r * 0.4, r * 0.22);
            dc.drawLine(x, y + r * 0.15, x, y - r * 0.38);
            dc.drawLine(x, y + r * 0.15, x + r * 0.38, y + r * 0.15);
        } else if (kind == ICON_RATE) {
            // Métronome
            var a = [x - r * 0.6, y + r * 0.95];
            var b = [x + r * 0.6, y + r * 0.95];
            var c = [x + r * 0.22, y - r * 0.95];
            var d = [x - r * 0.22, y - r * 0.95];
            dc.drawLine(a[0], a[1], b[0], b[1]);
            dc.drawLine(b[0], b[1], c[0], c[1]);
            dc.drawLine(c[0], c[1], d[0], d[1]);
            dc.drawLine(d[0], d[1], a[0], a[1]);
            dc.drawLine(x, y + r * 0.55, x + r * 0.6, y - r * 0.7);
        } else if (kind == ICON_HR) {
            // Cœur
            dc.fillCircle(x - r * 0.47, y - r * 0.28, r * 0.5);
            dc.fillCircle(x + r * 0.47, y - r * 0.28, r * 0.5);
            dc.fillPolygon([[x - r * 0.95, y - r * 0.12], [x + r * 0.95, y - r * 0.12], [x, y + r * 0.9]]);
        } else if (kind == ICON_STROKES) {
            // Rame : manche + pelle
            dc.drawLine(x - r * 0.9, y + r * 0.9, x + r * 0.1, y - r * 0.1);
            dc.fillPolygon([[x - r * 0.05, y - r * 0.25], [x + r * 0.4, y - r * 0.95],
                            [x + r * 0.95, y - r * 0.4], [x + r * 0.25, y + r * 0.05]]);
        } else if (kind == ICON_AVG) {
            // Symbole moyenne (Ø)
            dc.drawCircle(x, y, r * 0.62);
            dc.drawLine(x - r * 0.85, y + r * 0.85, x + r * 0.85, y - r * 0.85);
        } else if (kind == ICON_KCAL) {
            // Flamme
            dc.fillPolygon([
                [x, y - r], [x + r * 0.45, y - r * 0.35], [x + r * 0.7, y + r * 0.2],
                [x + r * 0.55, y + r * 0.7], [x, y + r], [x - r * 0.55, y + r * 0.7],
                [x - r * 0.7, y + r * 0.2], [x - r * 0.35, y - r * 0.15], [x - r * 0.2, y - r * 0.55]
            ]);
        }
        dc.setPenWidth(1);
    }

    // ---- Utilitaires ------------------------------------------------------

    // Largeur réellement visible entre yTop et yBot : sur un écran rond, c'est la corde
    // du cercle au bord de la bande le plus éloigné du centre.
    hidden function rowWidth(dc as Dc, yTop as Numeric, yBot as Numeric) as Float {
        var w = dc.getWidth().toFloat();
        if (!_isRound) {
            return w;
        }
        var r = w / 2;
        var cy = dc.getHeight() / 2.0;
        var d1 = (yTop - cy).abs();
        var d2 = (yBot - cy).abs();
        var d = (d1 > d2) ? d1 : d2;
        if (d >= r) {
            return 0.0;
        }
        return 2 * Math.sqrt(r * r - d * d).toFloat();
    }

    hidden function rateText(rate as Number) as String {
        return (rate > 0) ? rate.toString() : "--";
    }

    hidden function formatTime(ms as Number) as String {
        var s = ms / 1000;
        var hours = s / 3600;
        var mins = (s % 3600) / 60;
        var secs = s % 60;
        if (hours > 0) {
            return hours + ":" + mins.format("%02d") + ":" + secs.format("%02d");
        }
        return mins + ":" + secs.format("%02d");
    }

    // Couleur selon la zone cardiaque de l'utilisateur.
    // _hrZones = [min Z1, max Z1, max Z2, max Z3, max Z4, max Z5]
    hidden function hrColor(hr as Number?, fallback as Number) as Number {
        var z = _hrZones;
        if (hr == null || z == null || z.size() < 6) {
            return fallback;
        }
        if (hr <= z[1]) { return Graphics.COLOR_LT_GRAY; }   // Z1
        if (hr <= z[2]) { return Graphics.COLOR_BLUE; }      // Z2
        if (hr <= z[3]) { return Graphics.COLOR_GREEN; }     // Z3
        if (hr <= z[4]) { return Graphics.COLOR_ORANGE; }    // Z4
        return Graphics.COLOR_RED;                           // Z5
    }
}
