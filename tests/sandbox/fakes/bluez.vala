// A pretend BlueZ: one adapter, a few devices, and the calls the island may make.
[DBus (name = "org.bluez.Adapter1")]
public class Adapter : Object {
    public bool powered { get; set; default = true; }
    public bool discovering { get; set; default = false; }

    public void start_discovery () throws Error { world.scan (true); }
    public void remove_device (ObjectPath path) throws Error { world.remove (path); }
    public void stop_discovery () throws Error { world.scan (false); }
}

[DBus (name = "org.bluez.Device1")]
public class Device : Object {
    public string name { get; set; }
    public string icon { get; set; }
    public bool paired { get; set; }
    public bool connected { get; set; }
    public bool trusted { get; set; }
    [DBus (visible = false)]
    public string path;
    [DBus (visible = false)]
    public bool broken;
    [DBus (visible = false)]
    public uint registration;

    [DBus (name = "Connect")]
    public async void start () throws Error {
        print ("call Connect %s\n", name);
        Timeout.add (1500, start.callback);
        yield;
        if (broken) {
            throw new IOError.FAILED ("page timeout");
        }
        connected = true;
        world.changed (path, "Connected", connected);
    }

    [DBus (name = "Disconnect")]
    public void end () throws Error {
        print ("call Disconnect %s\n", name);
        connected = false;
        world.changed (path, "Connected", connected);
    }

    public async void pair () throws Error {
        print ("call Pair %s\n", name);
        Timeout.add (1500, pair.callback);
        yield;
        paired = true;
        world.changed (path, "Paired", paired);
    }
}

[DBus (name = "org.freedesktop.DBus.ObjectManager")]
public class Manager : Object {
    public HashTable<ObjectPath, HashTable<string, HashTable<string, Variant>>>
        get_managed_objects () throws Error {
        var all = new HashTable<ObjectPath, HashTable<string, HashTable<string, Variant>>> (
            str_hash, str_equal);
        all.insert (new ObjectPath ("/org/bluez/hci0"), world.describe_adapter ());
        foreach (var device in world.devices) {
            all.insert (new ObjectPath (device.path), world.describe (device));
        }
        return all;
    }

    public signal void interfaces_added (ObjectPath path,
        HashTable<string, HashTable<string, Variant>> interfaces);
    public signal void interfaces_removed (ObjectPath path, string[] interfaces);
}

public class World : Object {
    public DBusConnection bus;
    public Adapter adapter = new Adapter ();
    public Manager manager = new Manager ();
    public GenericArray<Device> devices = new GenericArray<Device> ();

    public Device add (string id, string name, string icon, bool paired, bool connected) {
        var device = new Device () {
            name = name, icon = icon, paired = paired, connected = connected
        };
        device.path = "/org/bluez/hci0/" + id;
        devices.add (device);
        try {
            device.registration = bus.register_object (device.path, device);
        } catch (IOError e) {
            error (e.message);
        }
        return device;
    }

    public HashTable<string, HashTable<string, Variant>> describe_adapter () {
        var values = new HashTable<string, Variant> (str_hash, str_equal);
        values.insert ("Powered", adapter.powered);
        values.insert ("Discovering", adapter.discovering);
        var result = new HashTable<string, HashTable<string, Variant>> (str_hash, str_equal);
        result.insert ("org.bluez.Adapter1", values);
        return result;
    }

    public HashTable<string, HashTable<string, Variant>> describe (Device device) {
        var values = new HashTable<string, Variant> (str_hash, str_equal);
        values.insert ("Name", device.name);
        values.insert ("Icon", device.icon);
        values.insert ("Paired", device.paired);
        values.insert ("Connected", device.connected);
        var result = new HashTable<string, HashTable<string, Variant>> (str_hash, str_equal);
        result.insert ("org.bluez.Device1", values);
        if (device.connected) {
            var battery = new HashTable<string, Variant> (str_hash, str_equal);
            battery.insert ("Percentage", new Variant.byte (65));
            result.insert ("org.bluez.Battery1", battery);
        }
        return result;
    }

    public void changed (string path, string property, bool value,
        string interface_name = "org.bluez.Device1") {
        var values = new VariantBuilder (VariantType.VARDICT);
        values.add ("{sv}", property, new Variant.boolean (value));
        try {
            bus.emit_signal (null, path, "org.freedesktop.DBus.Properties", "PropertiesChanged",
                new Variant ("(sa{sv}as)", interface_name, values, null));
        } catch (Error e) {
            critical (e.message);
        }
    }

    public void remove (string path) {
        print ("call RemoveDevice %s\n", path);
        for (int i = 0; i < devices.length; i++) {
            if (devices[i].path == path) {
                bus.unregister_object (devices[i].registration);
                devices.remove_index (i);
                manager.interfaces_removed (new ObjectPath (path), { "org.bluez.Device1" });
                return;
            }
        }
    }

    public void scan (bool on) {
        print ("call %sDiscovery\n", on ? "Start" : "Stop");
        adapter.discovering = on;
        changed ("/org/bluez/hci0", "Discovering", on, "org.bluez.Adapter1");
        if (on && devices.length == 3) {
            var found = add ("dev_4", "New keyboard", "input-keyboard", false, false);
            manager.interfaces_added (new ObjectPath (found.path), describe (found));
        }
    }
}

World world;

void main () {
    world = new World ();
    try {
        world.bus = Bus.get_sync (BusType.SYSTEM);
        world.bus.register_object ("/", world.manager);
        world.bus.register_object ("/org/bluez/hci0", world.adapter);
        world.add ("dev_1", "WH-1000XM4", "audio-headset", true, false);
        world.add ("dev_2", "MX Master 3", "input-mouse", true, true);
        world.add ("dev_3", "Old speaker", "audio-card", true, false).broken = true;
        world.adapter.notify["powered"].connect (() => {
            print ("call Powered %s\n", world.adapter.powered.to_string ());
            world.changed ("/org/bluez/hci0", "Powered", world.adapter.powered,
                "org.bluez.Adapter1");
        });
        Bus.own_name_on_connection (world.bus, "org.bluez", BusNameOwnerFlags.NONE);
        new MainLoop ().run ();
    } catch (Error e) {
        error (e.message);
    }
}
