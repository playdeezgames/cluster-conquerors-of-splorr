#+build js
package main

// Thin browser layer. odin.js drives `step` from its own requestAnimationFrame loop; the page copies
// the frame when platform_frame_ready says it changed, and forwards input as small integers.

import "base:runtime"
import "tggd:game"

state: struct {
	rules:  game.Game,
	screen: game.Frame,
	dirty:  bool,
	ready:  bool,
	sfx:    game.Sfx, // the sound the page plays next (game.sound_after)
}

main :: proc() {
}

// Called once by the page with a fresh seed (or the one in the URL's ?seed=), split into two halves.
@(export)
platform_start :: proc "c" (seed_hi, seed_lo: i32) {
	context = runtime.default_context()
	game.init_game(&state.rules, u64(u32(seed_hi)) << 32 | u64(u32(seed_lo)))
	game.start_choosing(&state.rules)
	state.dirty = true
}

// The save block the page copies to and from localStorage.
save_buf: [game.SAVE_SIZE]u8

@(export)
platform_save_ptr :: proc "c" () -> rawptr {
	return &save_buf
}

@(export)
platform_save_size :: proc "c" () -> i32 {
	return i32(game.SAVE_SIZE)
}

// Writes the game into the save block; returns its length.
@(export)
platform_save :: proc "c" () -> i32 {
	context = runtime.default_context()
	return i32(game.write_save(&state.rules, save_buf[:]))
}

// Reads the game from the first `n` bytes of the save block; 1 if it was a save of this build.
@(export)
platform_load :: proc "c" (n: i32) -> i32 {
	context = runtime.default_context()
	if n < 0 || int(n) > len(save_buf) || !game.read_save(&state.rules, save_buf[:n]) {
		return 0
	}
	state.dirty = true
	return 1
}

@(export)
step :: proc(dt: f64, c: runtime.Context) -> bool {
	context = c
	if state.dirty {
		state.dirty = false
		game.draw_game(&state.screen, &state.rules)
		game.resolve(&state.screen)
		state.ready = true
	}
	return true
}

// A game.Command from a key, a gamepad button or a touch pad.
@(export)
platform_command :: proc "c" (command: i32) {
	context = runtime.default_context()
	if command < 0 || command > i32(max(game.Command)) {
		return
	}
	c := game.Command(command)
	before := game.sound_look(&state.rules)
	game.command(&state.rules, c)
	state.sfx = game.sound_after(before, &state.rules, c == .Confirm, c <= .South_East)
	state.dirty = true
}

// A click or tap at framebuffer pixel (x, y), as a game.Pointer (0 mouse, 1 right mouse, 2 touch).
@(export)
platform_pointer :: proc "c" (x, y, p: i32) {
	context = runtime.default_context()
	if p < 0 || p > i32(max(game.Pointer)) {
		return
	}
	before := game.sound_look(&state.rules)
	game.pointer(&state.rules, int(x), int(y), game.Pointer(p))
	state.sfx = game.sound_after(before, &state.rules, false, false)
	state.dirty = true
}

// 1 when the frame holds pixels the page has not copied yet (and marks them taken).
@(export)
platform_frame_ready :: proc "c" () -> i32 {
	if !state.ready {
		return 0
	}
	state.ready = false
	return 1
}

@(export)
platform_frame_ptr :: proc "c" () -> rawptr {
	return &state.screen.rgba
}

@(export)
platform_screen_w :: proc "c" () -> i32 {
	return game.SCREEN_W
}

@(export)
platform_screen_h :: proc "c" () -> i32 {
	return game.SCREEN_H
}

// "H: menu" on the screen: the page opens its own menu for a click right of this x and above this y.
@(export)
platform_menu_x :: proc "c" () -> i32 {
	return game.MENU_LINK_X
}

@(export)
platform_menu_h :: proc "c" () -> i32 {
	return game.MENU_LINK_H
}

// The sound to play since the last call (a game.Sfx, 0 for none), and forgets it.
@(export)
platform_sfx :: proc "c" () -> i32 {
	s := state.sfx
	state.sfx = .None
	return i32(s)
}
