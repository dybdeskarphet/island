# Style guide

Goal: a reader new to Vala can open any file and follow it.

## Principles

- Plain code over clever code.
- No abstraction until there are two real users of it.
- One concept per file. Aim for under 200 lines; split when it mixes jobs.

## Vala

### Naming

| Thing | Style | Example |
|---|---|---|
| File | kebab-case, named after its main class | `audio-output.vala` |
| Namespace | `Island` | `namespace Island` |
| Class, interface, enum | PascalCase | `ClockModule` |
| Method, property, variable | snake_case | `update_label` |
| Constant, enum value | UPPER_SNAKE | `IDLE_HEIGHT` |
| Signal | snake_case, past tense for events | `state_changed` |

No abbreviations except common ones (`config`, `css`, `ipc`).

### Layout

- 4 spaces, no tabs. Lines up to 100 characters.
- Space before parentheses: `if (ready)`, `update_label ()`.
- Opening brace on the same line. Always use braces.
- Order in a class: constants, properties, signals, fields, constructor, public methods, private methods.

### Code

- `var` only when the type is obvious from the right-hand side.
- Private by default. Make something `public` only when another file needs it.
- Return early instead of nesting.
- Nullable types (`string?`) only when null is a real case, and check it right away.
- Catch errors where you can do something about them. Never leave `catch` empty; log with `warning ()`.
- A bad config value logs a warning and falls back to the default. It never crashes the bar.
- Disconnect signal handlers on long-lived objects when the widget goes away.
- No magic numbers: name them as constants, or put them in the config.

```vala
namespace Island {
    public class ClockModule : Gtk.Box {
        private const string TIME_FORMAT = "%H:%M";

        private Gtk.Label label = new Gtk.Label ("");

        construct {
            append (label);
            update_label ();
        }

        private void update_label () {
            label.label = new DateTime.now_local ().format (TIME_FORMAT);
        }
    }
}
```

### Modules

Each bar item is one file in `src/modules/`, with one `Gtk.Widget` subclass.
Modules don't reference each other. They report to the island through signals.

## Comments

- Say why, not what.
- One short line at the top of each file saying what it is for.
- Explain Vala or GTK behaviour that would surprise a newcomer.
- No commented-out code.

## CSS

- Class names in kebab-case, one per module (`.clock`, `.workspaces`).
- Colours through `@define-color` names. No hex values outside the default palette block.
- Looks belong in CSS, not in Vala.

## Nix

- Format with `nixfmt`.
- Fold markers (`{{{` / `}}}`) only for files with several sections, as in `~/code/nix`.
- Colours in the user's setup come from `colors` and `colorHelpers`.

## Git

- Conventional commits: `feat(media): add track popup`.
- One logical change per commit.
