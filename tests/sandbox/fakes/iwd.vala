// A pretend iwd: one card, a few networks, and an agent asked for passwords as iwd does.
public struct Seen {
    public ObjectPath path;
    public int16 level;
}

public class Net {
    public string path;
    public string name;
    public string security;
    public int16 level;
    public bool connected;
    public string known = "";
}

[DBus (name = "net.connman.iwd.Device")]
public class Device : Object {
    public bool powered { get; set; default = true; }
}

[DBus (name = "net.connman.iwd.Station")]
public class Station : Object {
    public void scan () throws Error { print ("call Scan\n"); }
    public void disconnect () throws Error {
        print ("call Disconnect\n");
        world.join (null);
    }
    public Seen[] get_ordered_networks () throws Error {
        Seen[] list = {};
        foreach (var net in world.nets) {
            list += Seen () { path = new ObjectPath (net.path), level = net.level };
        }
        return list;
    }
}

[DBus (name = "net.connman.iwd.Network")]
public class Network : Object {
    [DBus (visible = false)]
    public Net net;

    [DBus (name = "Connect")]
    public async void start () throws Error {
        print ("call Connect %s\n", net.name);
        // As strict as iwd can be: nothing connects while a question is open.
        while (world.asking) {
            Timeout.add (100, start.callback);
            yield;
        }
        if (net.security == "psk" && net.known == "") {
            Variant? reply = null;
            world.asking = true;
            try {
                reply = yield world.bus.call (world.agent_owner, world.agent_path,
                    "net.connman.iwd.Agent", "RequestPassphrase",
                    new Variant ("(o)", new ObjectPath (net.path)), new VariantType ("(s)"),
                    DBusCallFlags.NONE, 60000);
            } catch (Error e) {
                print ("agent gave up on %s\n", net.name);
                throw e;
            } finally {
                world.asking = false;
            }
            string word;
            reply.get ("(s)", out word);
            print ("password received: %d characters, %s\n", word.length,
                word == "correct horse" ? "right" : "wrong");
            if (word != "correct horse") {
                throw new IOError.FAILED ("wrong passphrase");
            }
        }
        Timeout.add (800, start.callback);
        yield;
        world.join (net);
    }
}

[DBus (name = "net.connman.iwd.KnownNetwork")]
public class Known : Object {
    public void forget () throws Error { print ("call Forget\n"); }
}

[DBus (name = "net.connman.iwd.AgentManager")]
public class Agents : Object {
    public void unregister_agent (ObjectPath path) throws Error {
        print ("call UnregisterAgent\n");
        world.agent_owner = "";
    }
    public void register_agent (ObjectPath path, BusName sender) throws Error {
        print ("call RegisterAgent\n");
        world.agent_path = path;
        world.agent_owner = sender;
    }
}

[DBus (name = "org.freedesktop.DBus.ObjectManager")]
public class Manager : Object {
    public HashTable<ObjectPath, HashTable<string, HashTable<string, Variant>>>
        get_managed_objects () throws Error {
        var all = new HashTable<ObjectPath, HashTable<string, HashTable<string, Variant>>> (
            str_hash, str_equal);
        var card = new HashTable<string, HashTable<string, Variant>> (str_hash, str_equal);
        var device = new HashTable<string, Variant> (str_hash, str_equal);
        device.insert ("Powered", world.device.powered);
        card.insert ("net.connman.iwd.Device", device);
        var station = new HashTable<string, Variant> (str_hash, str_equal);
        station.insert ("Scanning", false);
        card.insert ("net.connman.iwd.Station", station);
        all.insert (new ObjectPath ("/net/connman/iwd/0/3"), card);
        foreach (var net in world.nets) {
            var values = new HashTable<string, Variant> (str_hash, str_equal);
            values.insert ("Name", net.name);
            values.insert ("Type", net.security);
            values.insert ("Connected", net.connected);
            if (net.known != "") {
                values.insert ("KnownNetwork", new ObjectPath (net.known));
            }
            var interfaces = new HashTable<string, HashTable<string, Variant>> (
                str_hash, str_equal);
            interfaces.insert ("net.connman.iwd.Network", values);
            all.insert (new ObjectPath (net.path), interfaces);
        }
        return all;
    }
}

public class World {
    public DBusConnection bus;
    public Device device = new Device ();
    public GenericArray<Net> nets = new GenericArray<Net> ();
    public bool asking = false;
    public string agent_owner;
    public string agent_path;

    public void add (string name, string security, int16 level, bool connected, bool known) {
        var net = new Net () {
            name = name, security = security, level = level, connected = connected
        };
        net.path = "/net/connman/iwd/0/3/n%d".printf (nets.length);
        if (known) {
            net.known = "/net/connman/iwd/known%d".printf (nets.length);
        }
        nets.add (net);
        var object = new Network ();
        object.net = net;
        try {
            bus.register_object (net.path, object);
            if (known) {
                bus.register_object (net.known, new Known ());
            }
        } catch (IOError e) {
            error (e.message);
        }
    }

    public void join (Net? chosen) {
        foreach (var net in nets) {
            bool now = net == chosen;
            if (now == net.connected) {
                continue;
            }
            net.connected = now;
            var values = new VariantBuilder (VariantType.VARDICT);
            values.add ("{sv}", "Connected", new Variant.boolean (now));
            try {
                bus.emit_signal (null, net.path, "org.freedesktop.DBus.Properties",
                    "PropertiesChanged",
                    new Variant ("(sa{sv}as)", "net.connman.iwd.Network", values, null));
            } catch (Error e) {
                critical (e.message);
            }
        }
    }
}

World world;

void main () {
    world = new World ();
    try {
        world.bus = Bus.get_sync (BusType.SYSTEM);
        world.bus.register_object ("/", new Manager ());
        world.bus.register_object ("/net/connman/iwd", new Agents ());
        world.bus.register_object ("/net/connman/iwd/0/3", world.device);
        world.bus.register_object ("/net/connman/iwd/0/3", new Station ());
        world.add ("Home 5G", "psk", -4800, true, true);
        world.add ("Office", "psk", -6100, false, true);
        world.add ("Coffee {shop}", "open", -6900, false, false);
        world.add ("Neighbour", "psk", -7200, false, false);
        world.add ("University", "8021x", -8100, false, false);
        Bus.own_name_on_connection (world.bus, "net.connman.iwd", BusNameOwnerFlags.NONE);
        new MainLoop ().run ();
    } catch (Error e) {
        error (e.message);
    }
}
