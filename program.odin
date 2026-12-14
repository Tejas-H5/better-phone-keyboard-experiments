package main

import "core:fmt"
import pl "./platform"

State :: struct {
	lattice: Lattice,
}

@(export)
init :: proc() -> ^State { 
	fmt.println("hi")
	s := new(State)
	init_lattice(&s.lattice)
	pl.init_window("Three finger keyboard")
	return s
}

@(export)
deinit :: proc(s: ^State) {
	delete_lattice(&s.lattice)
	pl.close_window()
}

@(export)
render_frame :: proc(s: ^State) -> bool {
	if !pl.process_frame() {return false}

	if s == nil {return false}

	pl.draw_bg({0, 0, 0, 255})

	render_lattice(&s.lattice)

	return true;
}

@(export) 
on_hot_reload :: proc(s: ^State) {
}
