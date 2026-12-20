import Toybox.Application;
import Toybox.Application.Properties;
import Toybox.Application.Storage;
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
        // Première ouverture (ou première depuis l'ajout du réglage) : on demande le type de séance.
        if (!(Storage.getValue("activityTypeAsked") instanceof Boolean)) {
            return [buildActivityTypeMenu(), new ActivityTypeDelegate(session, true)];
        }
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

function buildActivityTypeMenu() as WatchUi.Menu2 {
    var current = 0;
    try {
        var v = Properties.getValue("activityType");
        if (v instanceof Number) { current = v; }
    } catch (e) {
    }
    var menu = new WatchUi.Menu2({:title => Rez.Strings.TypeTitle, :focus => (current == 1) ? 1 : 0});
    menu.addItem(new WatchUi.MenuItem(Rez.Strings.TypeRowing, Rez.Strings.TypeRowingSub, 0, null));
    menu.addItem(new WatchUi.MenuItem(Rez.Strings.TypeCardio, Rez.Strings.TypeCardioSub, 1, null));
    return menu;
}

// Choix du type de séance.
//  - premier lancement (firstRun) : posé une seule fois, puis ouverture de l'écran de séance ;
//  - ensuite : depuis l'écran de départ (MENU / appui long sur UP), retour à l'écran de départ.
// BACK garde le réglage actuel (aviron par défaut). Aussi modifiable dans les paramètres (Garmin Connect).
class ActivityTypeDelegate extends WatchUi.Menu2InputDelegate {

    hidden var _s as RowingSession;
    hidden var _firstRun as Boolean;

    function initialize(session as RowingSession, firstRun as Boolean) {
        Menu2InputDelegate.initialize();
        _s = session;
        _firstRun = firstRun;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        Properties.setValue("activityType", item.getId() as Number);
        done();
    }

    function onBack() as Void {
        done();
    }

    hidden function done() as Void {
        Storage.setValue("activityTypeAsked", true);
        if (_firstRun) {
            WatchUi.switchToView(new RowingView(_s), new RowingDelegate(_s), WatchUi.SLIDE_LEFT);
        } else {
            WatchUi.popView(WatchUi.SLIDE_DOWN);
        }
    }
}
