package main 

import "core:math/linalg"
import "core:strings"
import "core:fmt"

rows := []string{
	"qwertyuiop[]\\",
	"asdfghjkl;',",
	"zxcvbnm,./",
}



main :: proc() {
	init_window("Three finger keyboard")

	letters: strings.Builder

	lattice := []Vec2{
		{-1, -2.0/3},
		{-1, 2.0/3},
		{0, -1},
		{0, 0},
		{0, 1},
		{1, -2.0/3},
		{1, 2.0/3},
	}

	lu, ld     := 0, 1
	mu, mm, md := 2, 3, 4
	ru, rd     := 5, 6

	Edge :: struct { from, to: int, letter: rune }
	edges := []Edge {
		{mu, lu, 'Q'}, {mu, mm, 'W'}, {mu, ru, 'E'},
		{lu, mu, 'R'}, {lu, mm, 'T'}, {lu, ld, 'Y'}, {lu, md, 'U'},
		{ru, mu, 'I'}, {ru, mm, 'O'}, {ru, rd, 'P'}, {ru, md, 'A'},

		{mm, lu, 'S'}, {mm, mu, 'D'}, {mm, ru, 'F'},
		{mm, ld, 'G'}, {mm, md, 'H'}, {mm, rd, 'J'},

		{md, ld, 'K'}, {md, mm, 'L'}, {md, rd, 'Z'},
		{ld, md, 'X'}, {ld, mm, 'C'}, {ld, lu, 'V'}, {ld, mu, 'B'},
		{rd, md, 'N'}, {rd, mm, 'M'}, {rd, ru, ' '}, {rd, mu, '<'},
	}

	line_p0, line_p1: Vec2
	started: bool
	selected_edge: int
	selecting: bool

	for process_frame() {
		size := Vec2{width(), height()}
		offsets := make([]Vec2, len(lattice), allocator=context.temp_allocator)
		x_offset := Vec2{width() / 3, 0}
		y_offset := Vec2{0, height() / 3}
		for v, i in lattice {
			pos := size / 2 + v[0] * x_offset + v[1] * y_offset
			offsets[i] = pos
		}

		closest_start_idx := -1; {
			closest_start := f32(0)
			for offset, i in offsets {
				dist := linalg.length(line_p0 - offset)
				if closest_start_idx == -1 || dist < closest_start {
					closest_start_idx = i
					closest_start     = dist
				}
			}
		}

		selecting = false
		if is_mouse_pressed(.LEFT) {
			line_p0 = get_mouse_pos()
		}
		if is_mouse_held(.LEFT) {
			selecting = true
			line_p1 = get_mouse_pos()
		}

		selected_edge = -1
		if selecting {
			closest_edge_idx := -1
			closest_edge_dotp := f32(0)
			line_dir := linalg.normalize0(line_p1 - line_p0)
			for edge, i in edges {
				if edge.from != closest_start_idx {continue}

				dotp := linalg.dot(linalg.normalize0(offsets[edge.to] - offsets[edge.from]), line_dir)
				if closest_edge_idx == -1 || dotp > closest_edge_dotp {
					closest_edge_idx  = i
					closest_edge_dotp = dotp
				}
			}

			selected_edge = closest_edge_idx
		}


		draw_bg({0, 0, 0, 255})

		for edge, i in edges {
			p0 := offsets[edge.from]
			p1 := offsets[edge.to]
			draw_line(p0, p1, 1, {255, 0, 0, 255})

			dir   := p1 - p0
			ortho := linalg.normalize0(Vec2{-dir.y, dir.x}) * 50

			label_pos  := p0 + 0.4 * dir + ortho
			text := drawable_textf(30, "%v", edge.letter)
			draw_text(text, label_pos, i == selected_edge ? {255, 0, 0, 255} : {0, 255, 0, 255})
		}

		for pos in offsets {
			draw_rect({pos, {10, 10}}, {255, 0, 0, 255})
		}


		draw_line(line_p0, line_p1, 2, {0, 0, 255, 255})
	}

	close_window()
}
