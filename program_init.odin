package main

import "core:strconv"
import "core:slice"
import "core:strings"
import "core:fmt"
import "core:os"
import pl "./platform"

@(export)
init :: proc() -> ^State { 
	fmt.println("hi")

	state := new(State)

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

	pl.init_window("Three finger keyboard")

	return state
}

@(export)
deinit :: proc(s: ^State) {
	delete(s.lattice)
	delete(s.edges)
	free(s)
	pl.close_window()
}

@(export) 
on_hot_reload :: proc(s: ^State) {
}
