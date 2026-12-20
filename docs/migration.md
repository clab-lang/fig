# Coming from Pygame

Fig uses Nim values and explicit types. Import fig, call initialize, and create a window with setMode. A window is a rendering target. CPU Surface objects provide direct pixel access, while textures belong to a window renderer.

Replace the event list with a loop over pollEvent. Use Input for held, pressed and released states. Physical scancodes identify keys. Text input is enabled separately per window.

Use draw.circle and draw.rectangle for primitives. Use initClock and tick for elapsed seconds, and initFixedStep for deterministic updates. Sprite groups are optional.

Close textures before their window and close resources before shutdown. Fig does not provide Python compatibility or a framework-managed application loop.
