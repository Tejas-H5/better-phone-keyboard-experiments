package main

import "core:strconv"
import "core:slice"
import "core:strings"
import "core:fmt"
import "core:os"
import pl "../platform"
import "core:math/linalg"

/*

After messing around for a bit, the dot lattice has a couple issues, so I won't be progressing it much further.
The idea was to have a lattice like this:

     .
.         .
     .
.         .
     .

Then map a swipe from any dot to any other dot to a letter. 
There are about 32 different combinations of start->end we can do, which is enough for the alphabet and more.
	(that is assuming we dont want to connect the very left dots to the very right dots - too long of a swipe)
Problems: 
- It's difficult to learn
	- We can solve this by drawing letters along every edge. When we start a drag at a particular dot, we can
		hide the other letters to make it clearer what choices they have.
		- When we hide the other letters, we create a subtle bottle neck. We can only draw one line at a time - 
			in order to know about the other letters, I need to stop dragging to see them.
			I have to keep all letters visible all the time.
		- I guess the bottleneck is still there. 
			We can rework the edges so that most words you want can be done in a single continuous swipe.
			But each swipe needs to be it's own press and release to keep it accurate, but this makes it tiring.

	Kind of in a bit of a bind here. I might try the annealing thing later if I'm bored.
*/


Lattice :: struct {
	lattice: []Vec2,
	edges: []Edge,

	english_words: []Dict_Entry,

	line_p0, line_p1: Vec2,
	started: bool,
	selected_edge: int,
	selecting: bool,

	letters: strings.Builder,
}

Edge :: struct { from, to: int, letter: rune }

Dict_Entry :: struct { word: string, frequency: int }

init_lattice :: proc(state: ^Lattice) {
	state.lattice = slice.clone([]Vec2{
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

	state.edges = slice.clone([]Edge {
		{mu, lu, 'Q'}, {mu, mm, 'W'}, {mu, ru, 'E'},
		{lu, mu, 'R'}, {lu, mm, 'T'}, {lu, ld, 'Y'}, {lu, md, 'U'},
		{ru, mu, 'I'}, {ru, mm, 'O'}, {ru, rd, 'P'}, {ru, md, 'A'},

		{mm, lu, 'S'}, {mm, mu, 'D'}, {mm, ru, 'F'},
		{mm, ld, 'G'}, {mm, md, 'H'}, {mm, rd, 'J'},

		{md, ld, 'K'}, {md, mm, 'L'}, {md, rd, 'Z'},
		{ld, md, 'X'}, {ld, mm, 'C'}, {ld, lu, 'V'}, {ld, mu, 'B'},
		{rd, md, 'N'}, {rd, mm, 'M'}, {rd, ru, ' '}, {rd, mu, '<'},
	})

	// Word corpus from https://en.wiktionary.org/wiki/Wiktionary:Frequency_lists/PG/2006/04/1-10000
	data, err := os.read_entire_file("./data/wiktionary_frequency_lists.txt", context.allocator)
	if err != nil {
		pl.log("error loading the file: ", err)
		panic("error loading the file")
	}

	data_text := string(data)

	items := make([]Dict_Entry, 10_000)
	count := 0
	for line in strings.split_lines_iterator(&data_text) {
		line := line
		item1, _     := strings.split_iterator(&line, " ")
		item2, _     := strings.split_iterator(&line, " ")
		item2_num, _ := strconv.parse_int(item2)
		items[count] = Dict_Entry{ word=item1, frequency=item2_num }
		count += 1
	}
	state.english_words = items[0:count]
}


delete_lattice :: proc(s: ^Lattice) {
	delete(s.lattice)
	delete(s.edges)
	strings.builder_destroy(&s.letters);
	free(s)
}

render_lattice :: proc(s: ^Lattice) {
	lu, ld     := 0, 1
	mu, mm, md := 2, 3, 4
	ru, rd     := 5, 6

	// TODO: use wikipedia english frequencies + annealing to find a good configuration
	edges := []Edge{
		// mu
		{mu, lu, 'Q'}, {mu, ru, 'E'}, {mu, mm, 'T'}, {mu, ld, 'U'}, {mu, rd, 'O'},
		{lu, mu, 'W'}, {ru, mu, 'R'}, {mm, mu, 'Y'}, {ld, mu, 'I'}, {rd, mu, 'P'},

		// mm - left
		{lu, ld, 'A'}, {lu, mm, 'D'}, {mm, lu, 'G'},
		{ld, lu, 'S'}, {ld, mm, 'F'}, {mm, ld, 'H'},

		// mm - right
		{ru, rd, 'J'}, {ru, mm, 'L'}, {mm, ru, 'X'},
		{rd, ru, 'K'}, {rd, mm, 'Z'}, {mm, rd, 'C'},

		// md
		{md, lu, 'V'}, {md, ru, 'N'}, {md, mm, '_'}, {md, ld, ';'}, {md, rd, '/'},
		{lu, md, 'B'}, {ru, md, 'M'}, {mm, md, '>'}, {ld, md, '.'}, {rd, md, '?'},
	}

	size := Vec2{pl.width(), pl.height()}
	offsets := make([]Vec2, len(s.lattice), allocator=context.temp_allocator)
	x_offset := Vec2{pl.width() / 3, 0}
	y_offset := Vec2{0, pl.height() / 3}
	for v, i in s.lattice {
		pos := size / 2 + v[0] * x_offset + v[1] * y_offset
		offsets[i] = pos
	}

	if pl.is_key_pressed(.BACKSPACE) {
		strings.builder_reset(&s.letters)
	}

	if pl.is_mouse_pressed(.LEFT) {
		s.line_p0 = pl.get_mouse_pos()
	}
	if pl.is_mouse_held(.LEFT) {
		s.selecting = true
		s.line_p1 = pl.get_mouse_pos()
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


	for edge, i in edges {
		p0 := offsets[edge.from]
		p1 := offsets[edge.to]
		pl.draw_line(p0, p1, 1, {255, 0, 0, 255})

		dir   := p1 - p0
		ortho := linalg.normalize0(Vec2{-dir.y, dir.x}) * 50

		letter_color := Color{255, 255, 255, 255}
		scale := f32(1)
		letter_size := f32(38)
		if edge.from == closest_start_idx {
			letter_color = Color{0, 255, 0, 50}

		}
		if s.selected_edge != -1 {
			letter_color = {255, 0, 0, 100}
			if i == s.selected_edge {
				letter_color = {255, 0, 0, 255}
			}
		}

		letter_size_offset := scale * letter_size * Vec2{0.3, 0.4}
		label_pos := p0 + (scale * 0.14) * dir + 0 * ortho - letter_size_offset
		text := pl.drawable_textf(letter_size, "%v", edge.letter)
		pl.draw_text(text, label_pos, letter_color)
	}

	for pos in offsets {
		pl.draw_rect({pos, {10, 10}}, {255, 0, 0, 255})
	}

	pl.draw_line(s.line_p0, s.line_p1, 2, {0, 0, 255, 255})

	letters := strings.to_string(s.letters)
	text := pl.drawable_textf(30, "%v", letters)
	pl.draw_text(text, {100, 100}, {255, 0, 0, 255})
}
