package main

import "core:slice"
import "core:strings"
import "core:fmt"
import "core:math/linalg"

Edge :: struct { from, to: int, letter: rune }
State :: struct {
	lattice: []Vec2,
	edges: []Edge,

	line_p0, line_p1: Vec2,
	started: bool,
	selected_edge: int,
	selecting: bool,

	letters: strings.Builder,
}

@(export)
init :: proc() -> ^State { 
	fmt.println("hi")

	s := new(State)

	s.lattice = slice.clone([]Vec2{
		{-1, -2.0/3},
		{-1, 2.0/3},
		{0, -1},
		{0, 0},
		{0, 1},
		{1, -2.0/3},
		{1, 2.0/3},
	})
	
	lu, ld     := 0, 1
	mu, mm, md := 2, 3, 4
	ru, rd     := 5, 6

	s.edges = slice.clone([]Edge {
		{mu, lu, 'Q'}, {mu, mm, 'W'}, {mu, ru, 'E'},
		{lu, mu, 'R'}, {lu, mm, 'T'}, {lu, ld, 'Y'}, {lu, md, 'U'},
		{ru, mu, 'I'}, {ru, mm, 'O'}, {ru, rd, 'P'}, {ru, md, 'A'},

		{mm, lu, 'S'}, {mm, mu, 'D'}, {mm, ru, 'F'},
		{mm, ld, 'G'}, {mm, md, 'H'}, {mm, rd, 'J'},

		{md, ld, 'K'}, {md, mm, 'L'}, {md, rd, 'Z'},
		{ld, md, 'X'}, {ld, mm, 'C'}, {ld, lu, 'V'}, {ld, mu, 'B'},
		{rd, md, 'N'}, {rd, mm, 'M'}, {rd, ru, ' '}, {rd, mu, '<'},
	})

	init_window("Three finger keyboard")

	return s
}

@(export)
render_frame :: proc(s: ^State) -> bool {
	if !process_frame() {return false}

	if s == nil {return false}

	lu, ld     := 0, 1
	mu, mm, md := 2, 3, 4
	ru, rd     := 5, 6

	edges := []Edge{
		{mm, mu, 'A'}, {mm, lu, 'E'}, {mm, ld, 'I'}, {mm, md, 'O'}, {mm, rd, 'U'},

		{rd, ru, 'P'},
		{ru, mm, 'L'},
		{mu, ru, 'N'},

		// {lu, mu, 'R'}, {lu, mm, 'T'}, {lu, ld, 'Y'}, {lu, md, 'U'},
		// {ru, mu, 'I'}, {ru, mm, 'O'}, {ru, rd, 'P'}, {ru, md, 'A'},

		// {mm, lu, 'S'}, {mm, mu, 'D'}, {mm, ru, 'F'},
		// {mm, ld, 'G'}, {mm, md, 'H'}, {mm, rd, 'J'},

		// {md, ld, 'K'}, {md, mm, 'L'}, {md, rd, 'Z'},
		// {ld, md, 'X'}, {ld, mm, 'C'}, {ld, lu, 'V'}, {ld, mu, 'B'},
		// {rd, md, 'N'}, {rd, mm, 'M'}, {rd, ru, ' '}, {rd, mu, '<'},
	}

	size := Vec2{width(), height()}
	offsets := make([]Vec2, len(s.lattice), allocator=context.temp_allocator)
	x_offset := Vec2{width() / 3, 0}
	y_offset := Vec2{0, height() / 3}
	for v, i in s.lattice {
		pos := size / 2 + v[0] * x_offset + v[1] * y_offset
		offsets[i] = pos
	}

	if is_key_pressed(.BACKSPACE) {
		strings.builder_reset(&s.letters)
	}

	if is_mouse_pressed(.LEFT) {
		s.line_p0 = get_mouse_pos()
	}
	if is_mouse_held(.LEFT) {
		s.selecting = true
		s.line_p1 = get_mouse_pos()
	} else if s.selecting {
		s.selecting = false
		if s.selected_edge != -1 {
			fmt.println(s.selected_edge)
			edge := edges[s.selected_edge]
			fmt.sbprint(&s.letters, edge.letter)
		}
	}

	s.selected_edge = -1
	closest_start_idx := -1; 
	if s.selecting {
		{
			closest_start := f32(0)
			for offset, i in offsets {
				dist := linalg.length(s.line_p0 - offset)
				if closest_start_idx == -1 || dist < closest_start {
					closest_start_idx = i
					closest_start     = dist
				}
			}
		}

		closest_edge_idx := -1
		closest_edge_dotp := f32(0)
		line_dir := linalg.normalize0(s.line_p1 - s.line_p0)
		for edge, i in edges {
			if edge.from != closest_start_idx {continue}

			dotp := linalg.dot(linalg.normalize0(offsets[edge.to] - offsets[edge.from]), line_dir)
			if closest_edge_idx == -1 || dotp > closest_edge_dotp {
				closest_edge_idx  = i
				closest_edge_dotp = dotp
			}
		}

		s.selected_edge = closest_edge_idx
	}


	draw_bg({0, 0, 0, 255})

	for edge, i in edges {
		p0 := offsets[edge.from]
		p1 := offsets[edge.to]
		draw_line(p0, p1, 1, {255, 0, 0, 255})

		dir   := p1 - p0
		ortho := linalg.normalize0(Vec2{-dir.y, dir.x}) * 50

		if !s.selecting || edge.from == closest_start_idx {
			letter_size_offset := 30 * Vec2{0.3, 0.4}
			label_pos  := p0 + 0.1 * dir + 0 * ortho - letter_size_offset
			text := drawable_textf(30, "%v", edge.letter)
			draw_text(text, label_pos, i == s.selected_edge ? {255, 0, 0, 255} : {0, 255, 0, 255})
		}
	}

	for pos in offsets {
		draw_rect({pos, {10, 10}}, {255, 0, 0, 255})
	}

	draw_line(s.line_p0, s.line_p1, 2, {0, 0, 255, 255})

	letters := strings.to_string(s.letters)
	text := drawable_textf(30, "%v", letters)
	draw_text(text, {100, 100}, {255, 0, 0, 255})

	return true;
}

@(export)
deinit :: proc(s: ^State) {
	delete(s.lattice)
	delete(s.edges)
	free(s)
	close_window()
}
