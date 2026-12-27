// Checks when an alert pops up, stays and goes away.
private Island.Output output (string line) {
    return Island.Output.parse (line);
}

private void update (Island.Alerts alerts, Island.Settings module, Island.Output printed) {
    alerts.update ("temp", module, null, printed);
}

private void test_lifetime () {
    var module = new Island.Settings (new Json.Object ());
    var alerts = new Island.Alerts ();
    int raised = 0;
    alerts.raised.connect (() => raised++);

    update (alerts, module, output ("""{"text":"80","class":"warning","alert":true}"""));
    update (alerts, module, output ("""{"text":"81","class":"warning","alert":true}"""));
    assert (raised == 1);
    assert (alerts.active ().data.view.title == "81");
    assert (!alerts.active ().data.show_when_hidden);

    update (alerts, module, output ("""{"text":"95","class":"critical","alert":true}"""));
    assert (raised == 2 && alerts.active ().data.show_when_hidden);

    update (alerts, module, output ("40"));
    assert (alerts.active ().length () == 0);
}

public int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/alerts/lifetime", test_lifetime);
    return Test.run ();
}
