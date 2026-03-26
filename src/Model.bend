# Model.bend
# ==========
# Shared integer-only types for the Minesweeper app.

type Cell {
  cell{state:U32, mine:U32, adjacent:U32}
}

type GameState {
  game_state{
    rows:U32,
    cols:U32,
    mine_total:U32,
    board:List(Cell),
    started:U32,
    status:U32,
    mode:U32,
    seed:U32,
  }
}

type GameEvent {
  evt_cell{row:U32, col:U32}
  evt_mode_open{}
  evt_mode_flag{}
  evt_reset{}
  evt_reseed{}
  evt_ignore{}
}
