package main

import "core:fmt"
import pl "../platform"

Rect  :: pl.Rect
Vec2  :: pl.Vec2
Vec2i :: pl.Vec2i
Color :: pl.Color

State :: struct {
	lattice: Lattice,
	three_by_three: DirectionalPad,
}

@(export)
init :: proc() -> ^State { 
	fmt.println("hi")
	s := new(State)

	// init_lattice(&s.lattice)

	pl.init_window("Three finger keyboard")
	return s
}

@(export)
deinit :: proc(s: ^State) {
	// delete_lattice(&s.lattice)
	delete_direcitonal_pad(&s.three_by_three)
	pl.close_window()
}

@(export)
render_frame :: proc(s: ^State) -> bool {
	if !pl.process_frame() {return false}

	if s == nil {return false}

	pl.draw_bg({0, 0, 0, 255})

	// render_lattice(&s.lattice)
	render_3x3(&s.three_by_three)

	return true;
}

@(export) 
on_hot_reload :: proc(s: ^State) {
}
