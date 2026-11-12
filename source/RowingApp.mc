import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class RowingApp extends Application.AppBase {

    hidden var _session as RowingSession? = null;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
        _session = new RowingSession();
    }

    function onStop(state as Dictionary?) as Void {
        if (_session != null) {
            _session.shutdown();
        }
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        if (_session == null) {
            _session = new RowingSession();
        }
        var session = _session as RowingSession;
        return [new RowingView(session), new RowingDelegate(session)];
    }

    // Appelé quand l'utilisateur modifie les paramètres depuis Garmin Connect / Express.
    function onSettingsChanged() as Void {
        if (_session != null) {
            _session.reloadSettings();
        }
        WatchUi.requestUpdate();
    }
}
