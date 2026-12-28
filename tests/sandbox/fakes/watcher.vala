// Stands in for another bar that already keeps the list of tray icons. Built with the island's
// own watcher.
int main () {
    var loop = new MainLoop ();
    try {
        var bus = Bus.get_sync (BusType.SESSION);
        bus.register_object ("/StatusNotifierWatcher", new Island.TrayWatcher (bus));
        Bus.own_name_on_connection (bus, "org.kde.StatusNotifierWatcher",
            BusNameOwnerFlags.NONE);
    } catch (Error error) {
        printerr ("%s\n", error.message);
        return 1;
    }
    loop.run ();
    return 0;
}
