# core/

Pure game logic: battle rules, stats, turn order, progression, story state.

**Rule:** nothing in this folder may know about sprites, animations, sounds or
visual nodes. Logic talks to the outside world only through signals.
Everything here must be testable without graphics (see `tests/`).
