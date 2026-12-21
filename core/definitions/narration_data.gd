# A narration: pages shown one after the other outside any map, like the
# openings of the old Final Fantasy games. Used for the prologue and for
# the "end of the chapter" screen.
class_name NarrationData
extends Resource

# Where the game goes after the last page (or when the player skips it).
#   MAP    the place in GameState.location (the prologue leads to the cave)
#   TITLE  the title screen (the chapter is over)
enum Next { MAP, TITLE }

@export var id: StringName = &""
@export var pages: Array[NarrationPage] = []
@export var next: Next = Next.MAP
