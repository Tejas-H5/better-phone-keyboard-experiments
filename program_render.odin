package main

import pl "./platform"

@(export)
render_frame :: proc(s: ^State) -> bool {
	if !pl.process_frame() {return false}

	if s == nil {return false}

	pl.draw_bg({0, 0, 0, 255})

	dot_lattice(s)

	return true;
}
