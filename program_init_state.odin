package main

import pl "./platform"
import "core:strings"

Vec2 :: pl.Vec2
Color :: pl.Color

Edge :: struct { from, to: int, letter: rune }

Dict_Entry :: struct { word: string, frequency: int }

State :: struct {
	lattice: []Vec2,
	edges: []Edge,

	english_words: []Dict_Entry,

	line_p0, line_p1: Vec2,
	started: bool,
	selected_edge: int,
	selecting: bool,

	letters: strings.Builder,
}
