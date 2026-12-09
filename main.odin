package main 

import "core:fmt"
import "core:dynlib"
import "core:os"
import "core:time"
import "core:path/filepath"

rows := []string{
	"qwertyuiop[]\\",
	"asdfghjkl;',",
	"zxcvbnm,./",
}

main :: proc() {
	// Set working dir to dir of executable.
	exe_path := os.args[0]
	exe_dir := filepath.dir(string(exe_path))
	os.set_working_directory(exe_dir)

	fmt.println("platform context: %v, %v, %v", context.allocator, context.temp_allocator)

	game_api_version := 0
	game_api, game_api_ok := load_game_api(game_api_version)

	if !game_api_ok {
		fmt.println("Failed to load game API")
		return
	}

	game_api_version += 1

	s := game_api.init()

	for {
		if !game_api.render_frame(s) {
			break
		}

		dll_time, dll_time_err := os.last_write_time_by_name("game.dll")
		reload := dll_time_err == os.ERROR_NONE &&
				  game_api.dll_time != dll_time

		if reload {
			game_api_new, ok := load_game_api(game_api_version)
			if ok {
				unload_game_api(game_api)
				game_api = game_api_new
				game_api_version += 1
			}
		}
	}

	game_api.deinit(s)
	unload_game_api(game_api)
}

GameApi :: struct {
	init: proc() -> rawptr,
	render_frame: proc(s: rawptr) -> bool,
	deinit: proc(s: rawptr),
	lib: dynlib.Library,
	api_version: int,
	dll_time: time.Time,
}

load_game_api :: proc(api_version: int) -> (GameApi, bool) {
	dll_time, dll_time_err := os.last_write_time_by_name("game.dll")
	if dll_time_err != os.ERROR_NONE {
		fmt.printfln("Couldn't fetch last write time of DLL - %v", dll_time_err)
		return {}, false
	}

	dll_name := fmt.tprintf("game_{0}.dll", api_version)
	copy_err := os.copy_file(dll_name, "game.dll")
	if copy_err != nil {
		fmt.printfln("Failed to copy the dll %v - %v", dll_name, copy_err)
		return {}, false
	}

	// lib, lib_ok := dynlib.load_library(dll_name)
	// if !lib_ok {
	// 	fmt.printfln("Failed to load the game dll %v - %v", dll_name, dynlib.last_error())
	// 	return {}, false
	// }

	api := GameApi{
		api_version = api_version,
		dll_time = dll_time
	}

	count, ok := dynlib.initialize_symbols(&api, dll_name, handle_field_name="lib")
	if !ok {
		fmt.printfln("Failed initializing symbols: %v", dynlib.last_error())
		return {}, false
	}
	fmt.printfln("reloaded %v symbols", count)

	return api, true
}

unload_game_api :: proc(api: GameApi) {
	if api.lib != nil {
		dynlib.unload_library(api.lib)
	}

	dll_name := fmt.tprintf("game_{0}.dll", api.api_version)
	err := os.remove(dll_name)
	if err != nil {
		fmt.printfln("Error unloading dll - %v", err)
	}
}
