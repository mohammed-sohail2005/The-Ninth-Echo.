class_name Laws
extends RefCounted
## The physical laws the Lens can move from one object to another.
##
## Rules, the same in every room:
##  1. Taking a law moves it. It is never copied and never lost.
##  2. The Lens holds one law, and so does each object. If both are full, they trade.
##  3. A law stays on its object in both the Room and the Echo.
##  4. The Lens empties when you leave a puzzle.

enum { NONE, LIGHT, STILL }

const NAMES := {
	NONE: "Empty",
	LIGHT: "Lightness",
	STILL: "Stillness",
}
const COLORS := {
	NONE: Color(0.75, 0.75, 0.78),
	LIGHT: Color(1.0, 0.72, 0.28),
	STILL: Color(0.36, 0.84, 1.0),
}
const ICONS := {
	NONE: null,
	LIGHT: preload("res://assets/law_light.svg"),
	STILL: preload("res://assets/law_still.svg"),
}
