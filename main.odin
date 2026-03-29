package main

import "core:fmt"
import r "vendor:raylib"
import "core:math/rand"

BG_COLOR  :: r.Color{0x1c, 0x19, 0x17, 0xff}
COLOR_FADE :: r.Color{0x1c, 0x19, 0x17, 0x42}
COLOR_ONE :: r.Color{0xb6, 0xb6, 0x96, 0xff}
COLOR_TWO :: r.Color{0x9e, 0x96, 0xb6, 0xff}

WINDOW_WIDTH  :: 1280
WINDOW_HEIGHT :: 720
CELL_SIZE     :: 16
GRID_WIDTH    :: WINDOW_WIDTH / CELL_SIZE
GRID_HEIGHT   :: WINDOW_HEIGHT / CELL_SIZE

Cell :: enum {
    empty,
    one,
    two
}

Grid :: distinct [GRID_WIDTH*GRID_HEIGHT]Cell

get_at :: proc(g: ^Grid, x: int, y: int) -> ^Cell {
    id := y * GRID_WIDTH + x
    if id > -1 && id < GRID_WIDTH * GRID_HEIGHT do return &g[id]
    return nil
}

get_neighbours :: proc(g: ^Grid, nbrs: ^[dynamic]Cell, x: int, y: int) {
    for dx in -1..=1 {
        for dy in -1..=1 {
            if dx == 0 && dy == 0 do continue
            nx := x + dx
            if (nx < 0) do nx = GRID_WIDTH + nx
            else if (nx >= GRID_WIDTH) do nx = nx - GRID_WIDTH
            ny := y + dy
            if (ny < 0) do ny = GRID_HEIGHT + ny
            else if (ny >= GRID_HEIGHT) do ny = ny - GRID_HEIGHT
            if cell := get_at(g, nx, ny); cell != nil {
                append(nbrs, cell^)
            }
        }
    }
}

how_the_fuck_do_you_call_this :: proc(c: ^Cell, cb: ^Cell, amt: int, typ: Cell) {
    if c^ == typ {
        if amt == 2 || amt == 3 {
            cb^ = typ
        } else {
            cb^ = .empty
        }
    } else if c^ == .empty {
        if amt == 3 do cb^ = typ
    }
}

next_gen :: proc(grid: ^Grid, back: ^Grid, prev: ^Grid) {
    nbrs: [dynamic]Cell
    for x in 0..<GRID_WIDTH {
        for y in 0..<GRID_HEIGHT {
            one, two: int
            get_neighbours(grid, &nbrs, x, y)
            for n in 0..<len(nbrs) {
                switch nbrs[n] {
                case .one: one += 1
                case .two: two += 1
                case .empty:
                }
            }

            cell := get_at(grid, x, y)
            cell_back := get_at(back, x, y)

            if rand.int31_max(2) == 0 {
                how_the_fuck_do_you_call_this(cell, cell_back, one, .one)
                how_the_fuck_do_you_call_this(cell, cell_back, two, .two)
            } else {
                how_the_fuck_do_you_call_this(cell, cell_back, two, .two)
                how_the_fuck_do_you_call_this(cell, cell_back, one, .one)
            }
            clear(&nbrs)
        }
    }
    copy_slice(prev[:], grid[:])
    copy_slice(grid[:], back[:])
}

count :: proc(grid: ^Grid) -> (int, int) {
    one: int
    two: int
    for c in grid {
        switch c {
        case .one: one += 1
        case .two: two += 1
        case .empty:
        }
    }
    return one, two
}

main :: proc() {
    r.InitWindow(WINDOW_WIDTH, WINDOW_HEIGHT, "Game of Life")
    r.SetTargetFPS(120)

    main_grid := Grid{}
    prev_grid := Grid{}
    back_grid := Grid{}
    started := false
    paused := true
    copy_slice(prev_grid[:], main_grid[:])
    since_last_gen: f32 = 0.0
    time_between_updates: f32 = 0.1
    generation := 0

    for !r.WindowShouldClose() {
        one, two := count(&main_grid)
        r.BeginDrawing()

        if r.IsKeyPressed(.N) {
            next_gen(&main_grid, &back_grid, &prev_grid)
            if (one > 0 && two > 0) do started = true
            generation += 1
        }
        if r.IsKeyPressed(.SPACE) {
            if (one > 0 && two > 0) do started = true
            paused = !paused
        }

        if !started && r.IsMouseButtonDown(.LEFT) {
            mouse := r.GetMousePosition()
            x := cast(int)(mouse.x / CELL_SIZE)
            y := cast(int)(mouse.y / CELL_SIZE)
            get_at(&main_grid, x, y)^ = .one
        }
        if !started && r.IsMouseButtonDown(.RIGHT) {
            mouse := r.GetMousePosition()
            x := cast(int)(mouse.x / CELL_SIZE)
            y := cast(int)(mouse.y / CELL_SIZE)
            get_at(&main_grid, x, y)^ = .two
        }
        if !started && r.IsMouseButtonDown(.MIDDLE) {
            mouse := r.GetMousePosition()
            x := cast(int)(mouse.x / CELL_SIZE)
            y := cast(int)(mouse.y / CELL_SIZE)
            get_at(&main_grid, x, y)^ = .empty
        }
        if r.IsKeyPressed(.EQUAL) {
            time_between_updates += 0.02
            if time_between_updates > 1 do time_between_updates = 1
        }
        if r.IsKeyPressed(.MINUS) {
            time_between_updates -= 0.02
            if time_between_updates < 0 do time_between_updates = 0
        }

        r.ClearBackground(BG_COLOR)
        for x in 0..<GRID_WIDTH {
            for y in 0..<GRID_HEIGHT {
                cell := get_at(&main_grid, x, y)
                prev := get_at(&prev_grid, x, y)
                size := r.Vector2{CELL_SIZE, CELL_SIZE}
                pos := r.Vector2{cast(f32)x * size.x, cast(f32)y * size.y}
                switch cell^ {
                case .one:
                    r.DrawRectangleV(pos, size, COLOR_ONE)
                case .two:
                    r.DrawRectangleV(pos, size, COLOR_TWO)
                case .empty:
                }
                if cell^ != prev^ do r.DrawRectangleV(pos, size, COLOR_FADE)
            }
        }

        r.DrawText(r.TextFormat("Gen: %d", generation), 10, 10, 8, r.WHITE)
        r.DrawText(r.TextFormat("DT: %f", time_between_updates), 10, 25, 8, r.WHITE)
        r.DrawText(r.TextFormat("Count: %d / %d", one, two), 10, 40, 8, r.WHITE)
        if !paused && started && since_last_gen >= time_between_updates {
            next_gen(&main_grid, &back_grid, &prev_grid)
            since_last_gen = 0
        }

        r.EndDrawing()
        since_last_gen += r.GetFrameTime()
    }
}
