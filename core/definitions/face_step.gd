# Turns a character to look in a direction, without moving them
# (Nemo looks around when he wakes up, Bram turns towards Lin...).
class_name FaceStep
extends CutsceneStep

# Same order as the rows of a walk sheet (see WalkSprite.Facing). The
# enum is written again here because the logic must not depend on the
# presentation.
enum Direction { DOWN, LEFT, RIGHT, UP }

@export var actor_id: StringName = &""
@export var direction: Direction = Direction.DOWN
