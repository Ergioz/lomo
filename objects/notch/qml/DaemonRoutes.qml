// Which panel handles which tagged daemon reply. One table for the shell, the
// e2e harness and the UI kit gallery's mock daemon, so a new reply type is
// routed in one place. Both functions return true when the reply was handled.
pragma Singleton
import QtQuick

QtObject {
    // Replies the clock panel (and its Wellbeing state) handles.
    function routeClock(snap, clock) {
        switch (snap.type) {
        case "searchResults": clock.onSearchResults(snap); return true;
        case "places": clock.onPlaces(snap); return true;
        case "placesSearch": clock.onPlacesSearch(snap); return true;
        case "weather": clock.onWeather(snap); return true;
        case "calendarEvents": clock.onCalendarEvents(snap); return true;
        case "calendarResult": clock.onCalendarResult(snap); return true;
        case "tasks": clock.onTasks(snap); return true;
        case "focusHistory": clock.wellbeing.onFocusHistory(snap); return true;
        case "focusLogged": clock.wellbeing.onFocusLogged(snap); return true;
        case "screenTime": clock.wellbeing.onScreenTime(snap); return true;
        case "wellbeingRules": clock.wellbeing.onWellbeingRules(snap); return true;
        }
        return false;
    }

    // Every reply the island's panels handle.
    function routeIsland(snap, island) {
        if (routeClock(snap, island.clockPanel)) return true;
        switch (snap.type) {
        case "themeList": island.themePanel.onThemeList(snap); return true;
        case "themeActionResult": island.themePanel.onThemeActionResult(snap); return true;
        case "themePickedFiles": island.themePanel.onThemePickedFiles(snap); return true;
        case "displayState": island.display.onDisplayState(snap); return true;
        case "vpnStatus": island.batteryPanel.onVpnStatus(snap); return true;
        case "vpnCountries": island.batteryPanel.onVpnCountries(snap); return true;
        case "vpnCities": island.batteryPanel.onVpnCities(snap); return true;
        case "vpnGroups": island.batteryPanel.onVpnGroups(snap); return true;
        case "vpnSettings": island.batteryPanel.onVpnSettings(snap); return true;
        case "vpnAccount": island.batteryPanel.onVpnAccount(snap); return true;
        case "wifiProfile": island.batteryPanel.onWifiProfile(snap); return true;
        case "wifiActionResult": island.batteryPanel.onWifiActionResult(snap); return true;
        case "brightness": island.batteryPanel.onBrightness(snap); return true;
        case "systemStats": island.batteryPanel.onSystemStats(snap); return true;
        case "monitorDetail": island.batteryPanel.onMonitorDetail(snap); return true;
        case "networkDetail": island.batteryPanel.onNetworkDetail(snap); return true;
        case "servicesDetail": island.batteryPanel.onServicesDetail(snap); return true;
        }
        return false;
    }
}
