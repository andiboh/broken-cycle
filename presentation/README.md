# presentation/

Everything the player sees and hears: scenes, UI, animations, effects.

Presentation listens to signals from `core/` and shows what happened.
It never decides game rules. Replacing the whole art style should only
touch this folder, `assets/` and the asset registry.
