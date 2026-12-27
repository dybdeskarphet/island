// Checks when an alert pops up, stays and goes away.
private Island.Output output (string line) {
    return Island.Output.parse (line);
}

private void test_lifetime () {
    var alerts = new Island.Alerts ();
    int raised = 0;
    alerts.raised.connect (() => raised++);

    alerts.update ("temp", null, output ("""{"text":"80","class":"warning","alert":true}"""));
    alerts.update ("temp", null, output ("""{"text":"81","class":"warning","alert":true}"""));
    assert (raised == 1);
    assert (alerts.active ().data.text == "81");
    assert (!alerts.active ().data.show_when_hidden);

    alerts.update ("temp", null, output ("""{"text":"95","class":"critical","alert":true}"""));
    assert (raised == 2 && alerts.active ().data.show_when_hidden);

    alerts.update ("temp", null, output ("40"));
    assert (alerts.active ().length () == 0);
}

public int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/alerts/lifetime", test_lifetime);
    return Test.run ();
}
