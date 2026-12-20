import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Boutons, selon les conventions des activités Garmin :
//  - START  : démarrer / mettre en pause / reprendre
//  - BACK   : nouveau tour pendant l'enregistrement, menu en pause, quitter avant le départ
//  - MENU   : (appui long sur UP) choix du type de séance, avant le départ seulement
class RowingDelegate extends WatchUi.BehaviorDelegate {

    hidden var _s as RowingSession;

    function initialize(session as RowingSession) {
        BehaviorDelegate.initialize();
        _s = session;
    }

    function onSelect() as Boolean {
        if (_s.state == _s.STATE_IDLE) {
            _s.start();
        } else if (_s.state == _s.STATE_RECORDING) {
            _s.pause();
            pushPauseMenu(_s);
        } else {
            _s.start();
        }
        WatchUi.requestUpdate();
        return true;
    }

    function onBack() as Boolean {
        if (_s.state == _s.STATE_RECORDING) {
            _s.lap();
            WatchUi.requestUpdate();
            return true;
        }
        if (_s.state == _s.STATE_PAUSED) {
            pushPauseMenu(_s);
            return true;
        }
        return false;   // avant le départ : quitte l'app
    }

    function onMenu() as Boolean {
        if (_s.state == _s.STATE_IDLE) {
            WatchUi.pushView(buildActivityTypeMenu(), new ActivityTypeDelegate(_s, false), WatchUi.SLIDE_UP);
            return true;
        }
        return false;
    }
}

function pushPauseMenu(session as RowingSession) as Void {
    var menu = new WatchUi.Menu2({:title => "RowMetrics"});
    menu.addItem(new WatchUi.MenuItem(Rez.Strings.MenuResume, null, :resume, null));
    menu.addItem(new WatchUi.MenuItem(Rez.Strings.MenuSave, null, :save, null));
    menu.addItem(new WatchUi.MenuItem(Rez.Strings.MenuDiscard, null, :discard, null));
    WatchUi.pushView(menu, new PauseMenuDelegate(session), WatchUi.SLIDE_UP);
}

// Menu affiché en pause : Reprendre / Enregistrer / Supprimer.
class PauseMenuDelegate extends WatchUi.Menu2InputDelegate {

    hidden var _s as RowingSession;

    function initialize(session as RowingSession) {
        Menu2InputDelegate.initialize();
        _s = session;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id == :resume) {
            _s.start();
            WatchUi.popView(WatchUi.SLIDE_DOWN);
        } else if (id == :save) {
            _s.save();
            System.exit();
        } else if (id == :discard) {
            var msg = WatchUi.loadResource(Rez.Strings.ConfirmDiscard) as String;
            WatchUi.pushView(new WatchUi.Confirmation(msg), new DiscardDelegate(_s), WatchUi.SLIDE_IMMEDIATE);
        }
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_DOWN);   // reste en pause
    }
}

class DiscardDelegate extends WatchUi.ConfirmationDelegate {

    hidden var _s as RowingSession;

    function initialize(session as RowingSession) {
        ConfirmationDelegate.initialize();
        _s = session;
    }

    function onResponse(response as WatchUi.Confirm) as Boolean {
        if (response == WatchUi.CONFIRM_YES) {
            _s.discard();
            System.exit();
        }
        return true;
    }
}
