import Toybox.Lang;
import Toybox.Math;

// Détection des coups de rame à partir de l'accéléromètre du poignet.
//
// Principe (prototype validé : scratch detector_sim.py) :
//  1. Chaque axe est filtré : passe-bas ~4 Hz (bruit), puis on retire la gravité
//     avec une moyenne lente ~0,15 Hz. Il reste le mouvement du bras.
//  2. On suit l'axe qui bouge le plus (énergie sur ~3 s) : c'est l'axe du
//     va-et-vient des mains, quelle que soit l'orientation de la montre.
//  3. Un coup = un passage sous -seuil puis au-dessus de +seuil (hystérésis),
//     au moins 1 s après le précédent (max 60 coups/min). Le seuil s'adapte à
//     l'amplitude du geste, avec un minimum pour ignorer le bruit au repos.
//  4. Un mouvement isolé n'est pas compté : un coup n'est validé que si un autre
//     suit dans les 6 s. Le premier coup d'une série est compté a posteriori.
class StrokeDetector {

    var rate as Number = 0;              // coups/min (moyenne des 4 derniers intervalles)

    hidden var _fs as Number;            // fréquence d'échantillonnage (Hz)
    hidden var _aLp as Float;
    hidden var _aBase as Float;
    hidden var _aE as Float;
    hidden var _k as Float = 0.6;
    hidden var _minThr as Float = 60.0;  // mG

    hidden var _lp as Array<Float> = [0.0, 0.0, 0.0] as Array<Float>;
    hidden var _base as Array<Float> = [0.0, 0.0, 0.0] as Array<Float>;
    hidden var _e as Array<Float> = [0.0, 0.0, 0.0] as Array<Float>;
    hidden var _hp as Array<Float> = [0.0, 0.0, 0.0] as Array<Float>;
    hidden var _started as Boolean = false;

    hidden var _axis as Number = 0;
    hidden var _armed as Boolean = false;
    hidden var _pending as Boolean = false;
    hidden var _n as Number = 0;         // index de l'échantillon courant
    hidden var _last as Number = -1;     // index du dernier coup détecté
    hidden var _minGap as Number;        // 1 s en échantillons
    hidden var _maxGap as Number;        // 6 s en échantillons
    hidden var _intervals as Array<Number> = [] as Array<Number>;

    function initialize(fs as Number, sensitivity as Number) {
        _fs = fs;
        var dt = 1.0 / fs;
        var rcLp = 1.0 / (2 * Math.PI * 4.0);
        var rcBase = 1.0 / (2 * Math.PI * 0.15);
        _aLp = (dt / (rcLp + dt)).toFloat();
        _aBase = (dt / (rcBase + dt)).toFloat();
        _aE = (1.0 / (fs * 3)).toFloat();
        _minGap = fs;
        _maxGap = fs * 6;
        setSensitivity(sensitivity);
    }

    // 0 = faible, 1 = normale, 2 = élevée
    function setSensitivity(sensitivity as Number) as Void {
        if (sensitivity == 0) {
            _k = 0.8; _minThr = 90.0;
        } else if (sensitivity == 2) {
            _k = 0.45; _minThr = 40.0;
        } else {
            _k = 0.6; _minThr = 60.0;
        }
    }

    // Traite un échantillon (mG). Renvoie le nombre de coups validés : 0, 1 ou 2
    // (2 quand le premier coup d'une série est confirmé en même temps).
    function sample(x as Number, y as Number, z as Number) as Number {
        _n += 1;
        if (!_started) {
            _lp[0] = x.toFloat(); _lp[1] = y.toFloat(); _lp[2] = z.toFloat();
            _base[0] = _lp[0]; _base[1] = _lp[1]; _base[2] = _lp[2];
            _started = true;
        }
        filter(0, x.toFloat());
        filter(1, y.toFloat());
        filter(2, z.toFloat());

        // Axe dominant, avec hystérésis pour éviter de basculer sans cesse.
        var best = 0;
        if (_e[1] > _e[best]) { best = 1; }
        if (_e[2] > _e[best]) { best = 2; }
        if (best != _axis && _e[best] > 1.5 * _e[_axis]) {
            _axis = best;
            _armed = false;
        }

        var s = _hp[_axis];
        var thr = _k * Math.sqrt(_e[_axis]).toFloat();
        if (thr < _minThr) { thr = _minThr; }

        var counted = 0;
        if (s < -thr) {
            _armed = true;
        } else if (s > thr && _armed && (_last < 0 || _n - _last >= _minGap)) {
            _armed = false;
            if (_last >= 0 && _n - _last <= _maxGap) {
                if (_pending) {
                    counted += 1;
                    _pending = false;
                }
                counted += 1;
                _intervals.add(_n - _last);
                if (_intervals.size() > 4) {
                    _intervals = _intervals.slice(1, null);
                }
            } else {
                _pending = true;
                _intervals = [] as Array<Number>;
            }
            _last = _n;
        }

        if (_last >= 0 && _n - _last > _maxGap) {
            _intervals = [] as Array<Number>;
            _pending = false;
        }
        updateRate();
        return counted;
    }

    hidden function filter(i as Number, v as Float) as Void {
        _lp[i] += _aLp * (v - _lp[i]);
        _base[i] += _aBase * (_lp[i] - _base[i]);
        _hp[i] = _lp[i] - _base[i];
        _e[i] += _aE * (_hp[i] * _hp[i] - _e[i]);
    }

    hidden function updateRate() as Void {
        var count = _intervals.size();
        if (count == 0) {
            rate = 0;
            return;
        }
        var sum = 0;
        for (var i = 0; i < count; i++) {
            sum += _intervals[i];
        }
        rate = (60.0 * _fs * count / sum + 0.5).toNumber();
    }
}
