package main

import "core:slice"
import "core:strings"
import "core:fmt"
import pl "../platform"
import "core:math/linalg"

/*

This idea turned out not that bad. 
The gist is that you group your letters
	onto a three x three keypad like a phone from back in the day.
However - instead of picking a character by repeatedly pressing a tile,
	you swipe in a particular direction on that tile and the direction corresponds to
	the letter you want. 
You no longer need to precisely aim at a letter to type it!
You do need to aim at the general group correctly. 
The keys are still positioned more or less like how they are on a
	normal keyboard to leverage familiarity.

*/

// NOTE: its now a three by four. Perhaps a better name here? Mayhaps
DirectionalPad :: struct {
	letters: strings.Builder,

	start, end: Vec2,
	selecting: bool,
	selected_rune: rune,

	// Remove this once no longer hot reloading
	padding_placeholder: [10000]f32,
}

delete_direcitonal_pad :: proc(s: ^DirectionalPad) {
	strings.builder_destroy(&s.letters);
}

// _ -> space, < -> backspace, R -> Return
keys := "qwertyuiopasdfghjklzxcv_bnm<R"

get_key_rune :: proc(key_idx: int) -> rune {
	if key_idx < 0 || key_idx >= len(keys) {return '?'}
	return rune(keys[key_idx])
}

render_3x3 :: proc(s: ^DirectionalPad) {

	if pl.is_mouse_pressed(.LEFT) {
		s.start = pl.get_mouse_pos()
	}
	if pl.is_mouse_held(.LEFT) {
		s.selecting = true
		s.end = pl.get_mouse_pos()
	} else if s.selecting {
		s.selecting = false
		if s.selected_rune != 0 {
			fmt.sbprint(&s.letters, s.selected_rune)
		}
	}

	size := pl.size()
	num_rows, num_cols : f32 = 3, 4
	keypad_key_size    := Vec2{size.x / num_cols, size.y / num_rows}

	dir := linalg.normalize0(s.end - s.start)

	Offset :: struct {
		dir: [2]f32,
		draw: bool,
	}

	all_enabled_keys := [][]bool{
		{true, true, false, false},
		{true, true, true, false},
		{true, true, true, false},
		{false, true, true, false},

		{true, true, false, false},
		{true, true, false, false},
		{true, true, true, false},
		{false, true, true, false},

		{true, true, false, false},
		{true, true, false, false},
		{true, true, true, false},
		{true, true, true, false},
	}

	key_letter := 0
	tile := 0
	s.selected_rune = 0
	for row in 0..<3 {
		for col in 0..<4 {
			defer tile += 1

			padding   := f32(10)
			key_pos   := keypad_key_size * Vec2{f32(col), f32(row)} + padding
			rect := Rect{
				key_pos,
				keypad_key_size - 2 * padding,
			}
			fg_col := Color{255, 255, 0, 255}
			bg_col := Color{0, 0, 0, 255}
			selected_col := Color{0, 0, 255, 255}

			get_key_rect :: proc(rect: Rect, key_pos: Vec2, offset: [2]f32) -> Rect {
				cell_size   := rect.size / 3
				key_rect := Rect{
					key_pos + (Vec2{1, 1} + offset) * cell_size,
					cell_size,
				}
				return key_rect
			}

			rect_hovered := pl.pos_in_rect(s.start, rect)
			if rect_hovered {
				center_rect := get_key_rect(rect, key_pos, {0, 0})
				pl.draw_rect_outline(
					pl.rect_inset(center_rect, {20, 20}),
					10,
					selected_col
				)
			}
			pl.draw_rect_outline(rect, 2, fg_col)

			key_dir_enabled := slice.get(all_enabled_keys, tile) or_else []bool{
				true, true, true, false
			}
			key_dirs := []Vec2{
				{-1, 0}, 
				{0, -1},
				{1, 0},
				{0, 1},
			}

			selected_offset := -1
			selected_offset_dot := f32(0)
			if rect_hovered {
				for key_dir, i in key_dirs {
					dot := linalg.dot(dir, key_dir)
					if dot > selected_offset_dot {
						selected_offset = i
						selected_offset_dot = dot
					}
				}
			}
			if selected_offset != -1 && !key_dir_enabled[selected_offset] {
				selected_offset = -1
			}

			pl.draw_rect_outline(rect, 1, fg_col)
			for key_dir, i in key_dirs {
				if !key_dir_enabled[i] { continue }

				key_rect := get_key_rect(rect, key_pos, key_dir)
				key_center := key_rect.pos + key_rect.size / 2

				key_rune := get_key_rune(key_letter)

				rect_col := fg_col
				if selected_offset == i {
					rect_col = selected_col
					s.selected_rune = key_rune
				}

				pl.draw_rect(key_rect, rect_col)
				font_size := key_rect.size.y
				text := pl.drawable_textf(font_size, "%v", key_rune)
				key_letter += 1
				pl.draw_text(text, key_center - text.size / 2, bg_col)
			}
		}
	}

	pl.draw_line(s.start, s.end, 2, Color{0, 0, 255, 255})

	text := pl.drawable_textf(80, "%v", strings.to_string(s.letters))
	pl.draw_text(text, {10, 10}, Color{255, 0, 0, 255})

}
