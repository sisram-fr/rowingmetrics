import Toybox.Activity;
import Toybox.ActivityRecording;
import Toybox.Application.Properties;
import Toybox.Attention;
import Toybox.FitContributor;
import Toybox.Lang;
import Toybox.Sensor;
import Toybox.Timer;
import Toybox.WatchUi;

// Séance d'aviron en salle : capteurs, détection des coups, enregistrement FIT.
class RowingSession {

    const STATE_IDLE = 0;        // pas encore démarrée
    const STATE_RECORDING = 1;
    const STATE_PAUSED = 2;

    // Identifiants des champs FIT : doivent correspondre à resources/fit/fitcontributions.xml
    const FIT_STROKE_RATE = 0;
    const FIT_TOTAL_STROKES = 1;
    const FIT_LAP_STROKES = 2;
    const FIT_NATIVE_CADENCE = 4;   // champ « cadence » natif du message record

    // Type de séance (propriété activityType). En « aviron en salle », le firmware compte
    // aussi les coups et ses valeurs remplacent les nôtres dans Garmin Connect ; en « cardio »,
    // il ne compte rien et seules les valeurs de RowMetrics sont enregistrées.
    const TYPE_ROWING = 0;
    const TYPE_CARDIO = 1;

    var state as Number = STATE_IDLE;
    var totalStrokes as Number = 0;
    var lapStrokes as Number = 0;

    hidden var _detector as StrokeDetector;
    hidden var _session as ActivityRecording.Session? = null;
    hidden var _timer as Timer.Timer;
    hidden var _hr as Number? = null;
    hidden var _activeSec as Number = 0;   // secondes enregistrées avec une cadence > 0
    hidden var _rateSum as Number = 0;

    hidden var _fitRate as FitContributor.Field? = null;
    hidden var _fitTotal as FitContributor.Field? = null;
    hidden var _fitLap as FitContributor.Field? = null;

    function initialize() {
        var fs = 25;
        if (Sensor has :getMaxSampleRate) {
            var max = Sensor.getMaxSampleRate();
            if (max < fs) { fs = max; }
        }
        _detector = new StrokeDetector(fs, readSensitivity());

        Sensor.setEnabledSensors([Sensor.SENSOR_HEARTRATE]);
        Sensor.enableSensorEvents(method(:onSensor));
        try {
            Sensor.registerSensorDataListener(method(:onAccel), {
                :period => 1,
                :accelerometer => {:enabled => true, :sampleRate => fs}
            });
        } catch (e) {
            System.println("Accéléromètre indisponible : " + e.getErrorMessage());
        }

        _timer = new Timer.Timer();
        _timer.start(method(:onTick), 1000, true);
    }

    // ---- Capteurs ----------------------------------------------------------

    function onAccel(data as Sensor.SensorData) as Void {
        var accel = data.accelerometerData;
        if (accel == null) {
            return;
        }
        var xs = accel.x;
        var ys = accel.y;
        var zs = accel.z;
        var n = xs.size();
        if (ys.size() < n) { n = ys.size(); }
        if (zs.size() < n) { n = zs.size(); }
        for (var i = 0; i < n; i++) {
            var c = _detector.sample(xs[i], ys[i], zs[i]);
            if (c > 0 && state == STATE_RECORDING) {
                totalStrokes += c;
                lapStrokes += c;
            }
        }
    }

    function onSensor(info as Sensor.Info) as Void {
        _hr = info.heartRate;
    }

    // Appelé chaque seconde : statistiques, champs FIT, rafraîchissement de l'écran.
    function onTick() as Void {
        if (state == STATE_RECORDING) {
            var r = _detector.rate;
            if (r > 0) {
                _activeSec += 1;
                _rateSum += r;
            }
            if (_fitRate != null) { _fitRate.setData(r); }
            if (_fitTotal != null) { _fitTotal.setData(totalStrokes); }
            if (_fitLap != null) { _fitLap.setData(lapStrokes); }
        }
        WatchUi.requestUpdate();
    }

    // ---- Contrôle de la séance --------------------------------------------

    function start() as Void {
        if (_session == null) {
            var cardio = activityType() == TYPE_CARDIO;
            var session = ActivityRecording.createSession({
                :name => "RowMetrics",
                :sport => cardio ? Activity.SPORT_TRAINING : Activity.SPORT_ROWING,
                :subSport => cardio ? Activity.SUB_SPORT_CARDIO_TRAINING : Activity.SUB_SPORT_INDOOR_ROWING
            });
            _fitRate = session.createField("stroke_rate", FIT_STROKE_RATE, FitContributor.DATA_TYPE_UINT8,
                {:mesgType => FitContributor.MESG_TYPE_RECORD, :units => "spm", :nativeNum => FIT_NATIVE_CADENCE});
            _fitTotal = session.createField("total_strokes", FIT_TOTAL_STROKES, FitContributor.DATA_TYPE_UINT32,
                {:mesgType => FitContributor.MESG_TYPE_SESSION, :units => "strokes"});
            _fitLap = session.createField("lap_strokes", FIT_LAP_STROKES, FitContributor.DATA_TYPE_UINT32,
                {:mesgType => FitContributor.MESG_TYPE_LAP, :units => "strokes"});
            _session = session;
        }
        var s = _session as ActivityRecording.Session;
        s.start();
        state = STATE_RECORDING;
        vibrate(400);
    }

    function pause() as Void {
        if (_session != null && state == STATE_RECORDING) {
            (_session as ActivityRecording.Session).stop();
            state = STATE_PAUSED;
            vibrate(200);
        }
    }

    function lap() as Void {
        if (_session != null && state == STATE_RECORDING) {
            if (_fitLap != null) { _fitLap.setData(lapStrokes); }
            (_session as ActivityRecording.Session).addLap();
            lapStrokes = 0;
            vibrate(200);
        }
    }

    function save() as Void {
        if (_session != null) {
            var s = _session as ActivityRecording.Session;
            if (s.isRecording()) { s.stop(); }
            if (_fitTotal != null) { _fitTotal.setData(totalStrokes); }
            if (_fitLap != null) { _fitLap.setData(lapStrokes); }
            s.save();
            _session = null;
            vibrate(600);
        }
        state = STATE_IDLE;
    }

    function discard() as Void {
        if (_session != null) {
            var s = _session as ActivityRecording.Session;
            if (s.isRecording()) { s.stop(); }
            s.discard();
            _session = null;
        }
        state = STATE_IDLE;
    }

    // Fermeture de l'app : on ne perd pas une séance commencée.
    function shutdown() as Void {
        _timer.stop();
        if (state != STATE_IDLE) {
            save();
        }
        Sensor.unregisterSensorDataListener();
        Sensor.enableSensorEvents(null);
    }

    function reloadSettings() as Void {
        _detector.setSensitivity(readSensitivity());
    }

    // ---- Données affichées -------------------------------------------------

    function strokeRate() as Number {
        return _detector.rate;
    }

    function avgRate() as Number {
        return (_activeSec > 0) ? (_rateSum + _activeSec / 2) / _activeSec : 0;
    }

    function heartRate() as Number? {
        var info = Activity.getActivityInfo();
        if (info != null && info.currentHeartRate != null) {
            return info.currentHeartRate;
        }
        return _hr;
    }

    function calories() as Number? {
        if (state == STATE_IDLE) {
            return null;
        }
        var info = Activity.getActivityInfo();
        return (info != null) ? info.calories : null;
    }

    function timerMs() as Number {
        if (state == STATE_IDLE) {
            return 0;
        }
        var info = Activity.getActivityInfo();
        if (info != null && info.timerTime != null) {
            return info.timerTime as Number;
        }
        return 0;
    }

    // ---- Utilitaires -------------------------------------------------------

    hidden function readSensitivity() as Number {
        try {
            var v = Properties.getValue("sensitivity");
            if (v instanceof Number) {
                return v;
            }
        } catch (e) {
        }
        return 1;
    }

    function activityType() as Number {
        try {
            var v = Properties.getValue("activityType");
            if (v instanceof Number) {
                return v;
            }
        } catch (e) {
        }
        return TYPE_ROWING;
    }

    hidden function vibrate(ms as Number) as Void {
        if (Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(60, ms)]);
        }
    }
}
