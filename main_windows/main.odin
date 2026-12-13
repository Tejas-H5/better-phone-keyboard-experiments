package main 

import "core:fmt"
import "core:dynlib"
import "core:os"
import "core:time"
import "core:path/filepath"

main :: proc() {
	// Set working dir to dir of executable.
	exe_path := os.args[0]
	exe_dir := filepath.dir(string(exe_path))
	os.set_working_directory(exe_dir)

	api: GameApi
	if !watch_and_reload_game_api(&api, nil) {return}

	s := api.init()

	for api.render_frame(s) {
		watch_and_reload_game_api(&api, s)
	}

	api.deinit(s)
	unload_game_api(&api)
}

GameApi :: struct {
	init: proc() -> rawptr,
	render_frame: proc(s: rawptr) -> bool,
	deinit: proc(s: rawptr),
	// This is very useful for repl-like workflows stuff
	on_hot_reload: proc(s: rawptr),
	lib: dynlib.Library,
	version: int,
	dll_time: time.Time,
}

DLL_PREFIX :: "game"

// Taken from https://zylinski.se/posts/hot-reload-gameplay-code/ and then cleaned up a bit
watch_and_reload_game_api :: proc(api: ^GameApi, current_state: rawptr) -> (result: bool) {
	dll_time, dll_time_err := os.last_write_time_by_name(DLL_PREFIX + ".dll")
	if dll_time_err != os.ERROR_NONE {
		fmt.printfln("Couldn't fetch last write time of DLL - {0}", dll_time_err)
		return
	}

	if dll_time != api.dll_time {
		new_api := GameApi{
			version = api.version + 1,
			dll_time = dll_time,
		}

		// Load in a copy of the new dll
		dll_copy_name := fmt.tprintf(DLL_PREFIX + "_{0}.dll", new_api.version)
		copy_err := os.copy_file(dll_copy_name, DLL_PREFIX + ".dll")
		if copy_err != nil {
			fmt.printfln("Failed to copy the dll %v - %v", dll_copy_name, copy_err)
			return
		}
		
		count, ok := dynlib.initialize_symbols(&new_api, dll_copy_name, handle_field_name="lib")
		if !ok {
			fmt.printfln("Failed initializing symbols: {0}", dynlib.last_error())
			return
		}

		fmt.printfln("reloaded %v symbols", count)

		unload_game_api(api)
		api^ = new_api

		if current_state != nil && api.on_hot_reload != nil {
			api.on_hot_reload(current_state)
		}
	}

	return true
}

unload_game_api :: proc(api: ^GameApi) {
	if api.lib == nil {return}

	dynlib.unload_library(api.lib)
	api.lib = {}

	dll_name := fmt.tprintf(DLL_PREFIX + "_{0}.dll", api.version)
	err := os.remove(dll_name)
	if err != nil {
		fmt.printfln("Error unloading dll - %v", err)
	}
}
