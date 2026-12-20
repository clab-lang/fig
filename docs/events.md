# Events and input

Call beginFrame on an Input once per application iteration, then drain pollEvent and pass each event to update. held, pressed and released use physical key scancodes. Repeats do not generate new presses. Focus loss releases held inputs. Mouse button numbers follow SDL numbering, starting at 1. Text input must be enabled per window with startTextInput and stopped when finished.

Events carry a window ID where available. Input combines events across windows. Applications needing independent state should route events by window ID. Closing any window sets quitRequested when passed to update. Applications can instead handle windowClose themselves.

Use newEventType and post for application events. Gamepad discovery returns instance IDs, and openGamepad owns the corresponding handle. Axis values range from -32768 to 32767. Controller hardware was unavailable for verification.

Key constants cover letters, digits, function keys, navigation and modifiers. Event.key returns the scancode for keyboard events. Gamepad axis and button events can be decoded with axis and button. An open gamepad also supports padAxis and padButton. Axis values from padAxis are normalized to -1 through 1 for sticks and 0 through 1 for triggers.
