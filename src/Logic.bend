# Logic.bend
# ==========
# Pure integer-only game rules. The board is stored as a flat list where
# idx = col + (row * cols).

import /Model/ as M

def cell_closed() -> U32:
  0

def cell_open() -> U32:
  1

def cell_flagged() -> U32:
  2

def status_playing() -> U32:
  0

def status_won() -> U32:
  1

def status_lost() -> U32:
  2

def mode_open() -> U32:
  0

def mode_flag() -> U32:
  1

def default_rows() -> U32:
  10

def default_cols() -> U32:
  10

def default_mines() -> U32:
  15

def default_seed() -> U32:
  1

def sanitize_seed(seed: U32) -> U32:
  match seed === 0:
    case 0:
      seed
    case _:
      1

def next_seed(seed: U32) -> U32:
  sanitize_seed((sanitize_seed(seed) * 1664525) + 1013904223)

def empty_cell() -> M.Cell:
  cell{cell_closed(), 0, 0}

def cell_state_value(cell_value: M.Cell) -> U32:
  match cell_value:
    case cell{state, mine, adjacent}:
      state

def cell_mine_value(cell_value: M.Cell) -> U32:
  match cell_value:
    case cell{state, mine, adjacent}:
      mine

def cell_adjacent_value(cell_value: M.Cell) -> U32:
  match cell_value:
    case cell{state, mine, adjacent}:
      adjacent

def with_cell_state(cell_value: M.Cell, next_state: U32) -> M.Cell:
  match cell_value:
    case cell{state, mine, adjacent}:
      cell{next_state, mine, adjacent}

def with_cell_mine(cell_value: M.Cell, next_mine: U32) -> M.Cell:
  match cell_value:
    case cell{state, mine, adjacent}:
      cell{state, next_mine, adjacent}

def with_cell_adjacent(cell_value: M.Cell, next_adjacent: U32) -> M.Cell:
  match cell_value:
    case cell{state, mine, adjacent}:
      cell{state, mine, next_adjacent}

def board_len(rows: U32, cols: U32) -> U32:
  rows * cols

def cell_index(row: U32, col: U32, cols: U32) -> U32:
  col + (row * cols)

def _make_empty_board(size: U32) -> List(M.Cell):
  match size === 0:
    case 0:
      (empty_cell()<>_make_empty_board(size - 1) :: List(M.Cell))
    case _:
      []

def pack_state(rows: U32, cols: U32, mine_total: U32, board: List(M.Cell), started: U32, status: U32, mode: U32, seed: U32) -> M.GameState:
  game_state{rows, cols, mine_total, board, started, status, mode, seed}

def create_board(rows: U32, cols: U32, mines: U32, seed: U32) -> M.GameState:
  pack_state(rows, cols, mines, _make_empty_board(board_len(rows, cols)), 0, status_playing(), mode_open(), sanitize_seed(seed))

def new_game(seed: U32) -> M.GameState:
  create_board(default_rows(), default_cols(), default_mines(), seed)

def board_get(board: List(M.Cell), idx: U32) -> M.Cell:
  match board:
    case []:
      empty_cell()
    case head<>rest:
      match idx === 0:
        case 0:
          board_get(rest, idx - 1)
        case _:
          head

def board_set(board: List(M.Cell), idx: U32, next_cell: M.Cell) -> List(M.Cell):
  match board:
    case []:
      []
    case head<>rest:
      match idx === 0:
        case 0:
          (head<>board_set(rest, idx - 1, next_cell) :: List(M.Cell))
        case _:
          (next_cell<>rest :: List(M.Cell))

def cell_at(board: List(M.Cell), row: U32, col: U32, cols: U32) -> M.Cell:
  board_get(board, cell_index(row, col, cols))

def mine_at(board: List(M.Cell), row: U32, col: U32, cols: U32) -> U32:
  cell_mine_value(cell_at(board, row, col, cols))

def _can_place_mine(board: List(M.Cell), idx: U32, first_idx: U32) -> U32:
  match idx === first_idx:
    case 0:
      match cell_mine_value(board_get(board, idx)) === 0:
        case 0:
          0
        case _:
          1

    case _:
      0
def _place_mines_loop(board: List(M.Cell), rows: U32, cols: U32, mines_left: U32, first_idx: U32, seed: U32) -> List(M.Cell):
  match mines_left === 0:
    case 0:
      next = next_seed(seed);
      pick = (next % board_len(rows, cols));
      match _can_place_mine(board, pick, first_idx):
        case 0:
          _place_mines_loop(board, rows, cols, mines_left, first_idx, next)
        case _:
          current = board_get(board, pick);
          updated = board_set(board, pick, with_cell_mine(current, 1));
          _place_mines_loop(updated, rows, cols, mines_left - 1, first_idx, next)

    case _:
      board
def place_mines(board: List(M.Cell), rows: U32, cols: U32, mines: U32, first_row: U32, first_col: U32, seed: U32) -> List(M.Cell):
  _place_mines_loop(board, rows, cols, mines, cell_index(first_row, first_col, cols), sanitize_seed(seed))

def _count_neighbor(board: List(M.Cell), row_ok: U32, col_ok: U32, row: U32, col: U32, cols: U32) -> U32:
  match row_ok:
    case 0:
      0
    case _:
      match col_ok:
        case 0:
          0
        case _:
          mine_at(board, row, col, cols)

def count_adjacent(board: List(M.Cell), rows: U32, cols: U32, row: U32, col: U32) -> U32:
  has_up = (row === 0);
  has_left = (col === 0);
  down = (row + 1);
  right = (col + 1);
  down_ok = (down < rows);
  right_ok = (right < cols);
  _count_neighbor(board, has_up === 0, has_left === 0, row - 1, col - 1, cols)
  + _count_neighbor(board, has_up === 0, 1, row - 1, col, cols)
  + _count_neighbor(board, has_up === 0, right_ok, row - 1, right, cols)
  + _count_neighbor(board, 1, has_left === 0, row, col - 1, cols)
  + _count_neighbor(board, 1, right_ok, row, right, cols)
  + _count_neighbor(board, down_ok, has_left === 0, down, col - 1, cols)
  + _count_neighbor(board, down_ok, 1, down, col, cols)
  + _count_neighbor(board, down_ok, right_ok, down, right, cols)

def _calculate_numbers_loop(board: List(M.Cell), rows: U32, cols: U32, row: U32, col: U32) -> List(M.Cell):
  match row < rows:
    case 0:
      board
    case _:
      match col < cols:
        case 0:
          _calculate_numbers_loop(board, rows, cols, row + 1, 0)
        case _:
          idx = cell_index(row, col, cols);
          current = board_get(board, idx);
          numbered = board_set(board, idx, with_cell_adjacent(current, count_adjacent(board, rows, cols, row, col)));
          _calculate_numbers_loop(numbered, rows, cols, row, col + 1)

def calculate_numbers(board: List(M.Cell), rows: U32, cols: U32) -> List(M.Cell):
  _calculate_numbers_loop(board, rows, cols, 0, 0)

def _open_neighbor(board: List(M.Cell), rows: U32, cols: U32, row_ok: U32, col_ok: U32, row: U32, col: U32) -> List(M.Cell):
  match row_ok:
    case 0:
      board
    case _:
      match col_ok:
        case 0:
          board
        case _:
          open_cell(board, rows, cols, row, col)

# Flood reveal opens the zero cell first, then recursively opens each valid neighbor.
def _flood_zero(board: List(M.Cell), rows: U32, cols: U32, row: U32, col: U32) -> List(M.Cell):
  has_up = (row === 0);
  has_left = (col === 0);
  down = (row + 1);
  right = (col + 1);
  down_ok = (down < rows);
  right_ok = (right < cols);
  board_1 = _open_neighbor(board, rows, cols, has_up === 0, has_left === 0, row - 1, col - 1);
  board_2 = _open_neighbor(board_1, rows, cols, has_up === 0, 1, row - 1, col);
  board_3 = _open_neighbor(board_2, rows, cols, has_up === 0, right_ok, row - 1, right);
  board_4 = _open_neighbor(board_3, rows, cols, 1, has_left === 0, row, col - 1);
  board_5 = _open_neighbor(board_4, rows, cols, 1, right_ok, row, right);
  board_6 = _open_neighbor(board_5, rows, cols, down_ok, has_left === 0, down, col - 1);
  board_7 = _open_neighbor(board_6, rows, cols, down_ok, 1, down, col);
  _open_neighbor(board_7, rows, cols, down_ok, right_ok, down, right)

def open_cell(board: List(M.Cell), rows: U32, cols: U32, row: U32, col: U32) -> List(M.Cell):
  idx = cell_index(row, col, cols);
  current = board_get(board, idx);
  state = cell_state_value(current);
  mine = cell_mine_value(current);
  adjacent = cell_adjacent_value(current);
  match state === cell_closed():
    case 0:
      board
    case _:
      opened = board_set(board, idx, with_cell_state(current, cell_open()));
      match mine === 1:
        case 0:
          match adjacent === 0:
            case 0:
              opened

            case _:
              _flood_zero(opened, rows, cols, row, col)
        case _:
          opened
def toggle_flag(board: List(M.Cell), rows: U32, cols: U32, row: U32, col: U32) -> List(M.Cell):
  idx = cell_index(row, col, cols);
  current = board_get(board, idx);
  state = cell_state_value(current);
  match state === cell_open():
    case 0:
      match state === cell_flagged():
        case 0:
          board_set(board, idx, with_cell_state(current, cell_flagged()))

        case _:
          board_set(board, idx, with_cell_state(current, cell_closed()))
    case _:
      board
def check_win(board: List(M.Cell)) -> U32:
  match board:
    case []:
      1
    case head<>rest:
      match cell_mine_value(head) === 1:
        case 0:
          match cell_state_value(head) === cell_open():
            case 0:
              0

            case _:
              check_win(rest)
        case _:
          check_win(rest)
def _board_has_open_mine(board: List(M.Cell)) -> U32:
  match board:
    case []:
      0
    case head<>rest:
      match cell_mine_value(head) === 1:
        case 0:
          _board_has_open_mine(rest)
        case _:
          match cell_state_value(head) === cell_open():
            case 0:
              _board_has_open_mine(rest)

            case _:
              1
def _status_after_board(board: List(M.Cell)) -> U32:
  match _board_has_open_mine(board):
    case 0:
      match check_win(board):
        case 0:
          status_playing()

        case _:
          status_won()
    case _:
      status_lost()
def _status_is_playing(status: U32) -> U32:
  status === status_playing()

def _cell_is_closed_at(board: List(M.Cell), row: U32, col: U32, cols: U32) -> U32:
  cell_state_value(cell_at(board, row, col, cols)) === cell_closed()

def set_mode(state: M.GameState, next_mode: U32) -> M.GameState:
  match state:
    case game_state{rows, cols, mine_total, board, started, status, mode, seed}:
      pack_state(rows, cols, mine_total, board, started, status, next_mode, seed)

def reset_state(state: M.GameState) -> M.GameState:
  match state:
    case game_state{rows, cols, mine_total, board, started, status, mode, seed}:
      create_board(rows, cols, mine_total, seed)

def reseed_state(state: M.GameState) -> M.GameState:
  match state:
    case game_state{rows, cols, mine_total, board, started, status, mode, seed}:
      create_board(rows, cols, mine_total, next_seed(seed))

def _same_state(rows: U32, cols: U32, mine_total: U32, board: List(M.Cell), started: U32, status: U32, mode: U32, seed: U32) -> M.GameState:
  pack_state(rows, cols, mine_total, board, started, status, mode, seed)

def _open_started_state(rows: U32, cols: U32, mine_total: U32, board: List(M.Cell), started: U32, mode: U32, seed: U32, row: U32, col: U32) -> M.GameState:
  opened = open_cell(board, rows, cols, row, col);
  pack_state(rows, cols, mine_total, opened, started, _status_after_board(opened), mode, seed)

def _open_fresh_state(rows: U32, cols: U32, mine_total: U32, board: List(M.Cell), mode: U32, seed: U32, row: U32, col: U32) -> M.GameState:
  armed = calculate_numbers(place_mines(board, rows, cols, mine_total, row, col, seed), rows, cols);
  opened = open_cell(armed, rows, cols, row, col);
  pack_state(rows, cols, mine_total, opened, 1, _status_after_board(opened), mode, seed)

def _flag_state(rows: U32, cols: U32, mine_total: U32, board: List(M.Cell), started: U32, status: U32, mode: U32, seed: U32, row: U32, col: U32) -> M.GameState:
  flagged = toggle_flag(board, rows, cols, row, col);
  pack_state(rows, cols, mine_total, flagged, started, status, mode, seed)

def apply_open(state: M.GameState, row: U32, col: U32) -> M.GameState:
  match state:
    case game_state{rows, cols, mine_total, board, started, status, mode, seed}:
      match _status_is_playing(status):
        case 0:
          _same_state(rows, cols, mine_total, board, started, status, mode, seed)
        case _:
          match _cell_is_closed_at(board, row, col, cols):
            case 0:
              _same_state(rows, cols, mine_total, board, started, status, mode, seed)
            case _:
              match started === 0:
                case 0:
                  _open_started_state(rows, cols, mine_total, board, started, mode, seed, row, col)

                case _:
                  _open_fresh_state(rows, cols, mine_total, board, mode, seed, row, col)
def apply_flag(state: M.GameState, row: U32, col: U32) -> M.GameState:
  match state:
    case game_state{rows, cols, mine_total, board, started, status, mode, seed}:
      match _status_is_playing(status):
        case 0:
          _same_state(rows, cols, mine_total, board, started, status, mode, seed)
        case _:
          _flag_state(rows, cols, mine_total, board, started, status, mode, seed, row, col)

def apply_cell_action(state: M.GameState, row: U32, col: U32) -> M.GameState:
  match state:
    case game_state{rows, cols, mine_total, board, started, status, mode, seed}:
      match mode === mode_flag():
        case 0:
          apply_open(state, row, col)

        case _:
          apply_flag(state, row, col)
def flag_count(board: List(M.Cell)) -> U32:
  match board:
    case []:
      0
    case head<>rest:
      match cell_state_value(head) === cell_flagged():
        case 0:
          flag_count(rest)

        case _:
          1 + flag_count(rest)
def opened_safe_count(board: List(M.Cell)) -> U32:
  match board:
    case []:
      0
    case head<>rest:
      match cell_mine_value(head) === 1:
        case 0:
          match cell_state_value(head) === cell_open():
            case 0:
              opened_safe_count(rest)

            case _:
              1 + opened_safe_count(rest)
        case _:
          opened_safe_count(rest)
def _sub_or_zero(a: U32, b: U32) -> U32:
  match a < b:
    case 0:
      a - b

    case _:
      0
def remaining_mines(state: M.GameState) -> U32:
  match state:
    case game_state{rows, cols, mine_total, board, started, status, mode, seed}:
      _sub_or_zero(mine_total, flag_count(board))
