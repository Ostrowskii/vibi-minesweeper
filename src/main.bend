import /App/
import /App/Update/
import /App/Effect/
import /HTML/
import /U32/ as U32
import /Model/ as M
import /Logic/ as G

init : App/Update(M.GameState, M.GameEvent) =
  update{G.new_game(G.default_seed()), none{}}

def on_event(evt: M.GameEvent, state: M.GameState) -> App/Update(M.GameState, M.GameEvent):
  match evt:
    case evt_cell{row, col}:
      update{G.apply_cell_action(state, row, col), none{}}
    case evt_mode_open{}:
      update{G.set_mode(state, G.mode_open()), none{}}
    case evt_mode_flag{}:
      update{G.set_mode(state, G.mode_flag()), none{}}
    case evt_reset{}:
      update{G.reset_state(state), none{}}
    case evt_reseed{}:
      update{G.reseed_state(state), none{}}
    case evt_ignore{}:
      update{state, none{}}

def render(state: M.GameState) -> HTML(M.GameEvent):
  match state:
    case game_state{rows, cols, mine_total, board, started, status, mode, seed}:
      board_nodes = U32.grid(HTML(M.GameEvent), cols, rows, _cell_node(state));
      <div class="page">
        <style>{text{css()}}</style>
        <main class="shell">
          <section class="hero card">
            <div>
              <p class="eyebrow">{text{"Bend Minesweeper"}}</p>
              <h1 class="title">{text{"Campo minado inteiro em Bend"}}</h1>
              <p class="copy">{text{"Toda a regra usa inteiros. O primeiro clique sempre gera um espaco seguro. Se precisar scroll em tela menor, ele fica dentro do painel do jogo."}}</p>
            </div>
            <div class="hero-actions">
              {_toolbar_button(_mode_button_class(mode, G.mode_open()), evt_mode_open{}, 1, "Abrir")}
              {_toolbar_button(_mode_button_class(mode, G.mode_flag()), evt_mode_flag{}, 1, "Bandeirar")}
              {_toolbar_button("toolbar-button", evt_reset{}, 1, "Resetar")}
              {_toolbar_button("toolbar-button toolbar-button--secondary", evt_reseed{}, 1, "Nova seed")}
            </div>
          </section>

          <section class="status-grid">
            {_stat_card("Estado", _status_label(status, started))}
            {_stat_card("Seed", U32.show(seed))}
            {_stat_card("Minas restantes", U32.show(G.remaining_mines(state)))}
            {_stat_card("Seguras abertas", U32.show(G.opened_safe_count(board)) ++ "/" ++ U32.show((rows * cols) - mine_total))}
          </section>

          <section class="board-card card">
            <div class="board-card__head">
              <div>
                <h2 class="board-title">{text{"Tabuleiro 10x10"}}</h2>
                <p class="board-copy">{text{_board_copy(mode, status)}}</p>
              </div>
              <div class={_mode_pill_class(mode)}>{text{_mode_label(mode)}}</div>
            </div>

            <div class="board-scroll">
              <div class="board">{...board_nodes}</div>
            </div>
          </section>
        </main>
      </div>

def _cell_msg(row: U32, col: U32) -> M.GameEvent:
  evt_cell{row, col}

def _stat_card(label: String, value: String) -> HTML(M.GameEvent):
  <section class="stat card">
    <p class="stat__label">{text{label}}</p>
    <strong class="stat__value">{text{value}}</strong>
  </section>

def _cell_node(state: M.GameState, x: U32, y: U32) -> HTML(M.GameEvent):
  match state:
    case game_state{rows, cols, mine_total, board, started, status, mode, seed}:
      current = G.cell_at(board, y, x, cols);
      _cell_button(status, mode, current, y, x)

def _cell_button_disabled(class_name: String, value_class: String, value_text: String) -> HTML(M.GameEvent):
  <button type="button" class={class_name} disabled="disabled">
    <span class={value_class}>{text{value_text}}</span>
  </button>

def _cell_button_enabled(class_name: String, value_class: String, value_text: String, row: U32, col: U32) -> HTML(M.GameEvent):
  <button type="button" class={class_name} on_click={_cell_msg(row, col)}>
    <span class={value_class}>{text{value_text}}</span>
  </button>

def _cell_button(status: U32, mode: U32, current: M.Cell, row: U32, col: U32) -> HTML(M.GameEvent):
  class_name = _cell_class(status, current);
  value_class = _cell_inner_class(status, current);
  value_text = _cell_label(status, current);
  match _cell_enabled(status, mode, current):
    case 0:
      _cell_button_disabled(class_name, value_class, value_text)
    case _:
      _cell_button_enabled(class_name, value_class, value_text, row, col)

def _toolbar_button(class_name: String, evt: M.GameEvent, enabled: U32, label: String) -> HTML(M.GameEvent):
  match enabled:
    case 0:
      <button type="button" class={class_name} disabled="disabled">{text{label}}</button>
    case _:
      <button type="button" class={class_name} on_click={evt}>{text{label}}</button>

def _cell_enabled(status: U32, mode: U32, current: M.Cell) -> U32:
  match status === G.status_playing():
    case 0:
      0
    case _:
      match G.cell_state_value(current) === G.cell_open():
        case 0:
          1
        case _:
          mode === G.mode_open()

def _cell_class(status: U32, current: M.Cell) -> String:
  base = "cell";
  state = G.cell_state_value(current);
  mine = G.cell_mine_value(current);
  adjacent = G.cell_adjacent_value(current);
  match state === G.cell_open():
    case 0:
      match state === G.cell_flagged():
        case 0:
          match status === G.status_lost():
            case 0:
              base ++ " cell--closed"
            case _:
              match mine === 1:
                case 0:
                  base ++ " cell--closed"

                case _:
                  base ++ " cell--mine"
        case _:
          base ++ " cell--flagged"
    case _:
      _opened_cell_class(base, mine, adjacent)
def _opened_cell_class(base: String, mine: U32, adjacent: U32) -> String:
  match mine === 1:
    case 0:
      _opened_safe_cell_class(base, adjacent)

    case _:
      base ++ " cell--mine"
def _opened_safe_cell_class(base: String, adjacent: U32) -> String:
  match adjacent:
    case 0:
      base ++ " cell--open"
    case 1:
      base ++ " cell--open cell--n1"
    case 2:
      base ++ " cell--open cell--n2"
    case 3:
      base ++ " cell--open cell--n3"
    case 4:
      base ++ " cell--open cell--n4"
    case 5:
      base ++ " cell--open cell--n5"
    case 6:
      base ++ " cell--open cell--n6"
    case 7:
      base ++ " cell--open cell--n7"
    case _:
      base ++ " cell--open cell--n8"

def _cell_is_empty_value(status: U32, current: M.Cell) -> U32:
  state = G.cell_state_value(current);
  mine = G.cell_mine_value(current);
  adjacent = G.cell_adjacent_value(current);
  match state === G.cell_open():
    case 0:
      match state === G.cell_flagged():
        case 0:
          match status === G.status_lost():
            case 0:
              1
            case _:
              mine === 0
        case _:
          0
    case _:
      match mine === 1:
        case 0:
          adjacent === 0
        case _:
          0

def _cell_inner_class(status: U32, current: M.Cell) -> String:
  match _cell_is_empty_value(status, current):
    case 0:
      "cell__value"
    case _:
      "cell__value cell__value--empty"
def _cell_label(status: U32, current: M.Cell) -> String:
  state = G.cell_state_value(current);
  mine = G.cell_mine_value(current);
  adjacent = G.cell_adjacent_value(current);
  match state === G.cell_open():
    case 0:
      match state === G.cell_flagged():
        case 0:
          match status === G.status_lost():
            case 0:
              ""
            case _:
              match mine === 1:
                case 0:
                  ""

                case _:
                  "*"
        case _:
          "F"
    case _:
      _open_label(mine, adjacent)
def _open_label(mine: U32, adjacent: U32) -> String:
  match mine === 1:
    case 0:
      match adjacent === 0:
        case 0:
          U32.show(adjacent)

        case _:
          ""
    case _:
      "*"
def _status_label(status: U32, started: U32) -> String:
  match status:
    case 1:
      "Vitoria"
    case 2:
      "Derrota"
    case _:
      match started === 0:
        case 0:
          "Em jogo"

        case _:
          "Pronto"
def _mode_label(mode: U32) -> String:
  match mode === G.mode_flag():
    case 0:
      "Modo: abrir"

    case _:
      "Modo: bandeira"
def _mode_pill_class(mode: U32) -> String:
  match mode === G.mode_flag():
    case 0:
      "mode-pill"

    case _:
      "mode-pill mode-pill--flag"
def _board_copy(mode: U32, status: U32) -> String:
  match status:
    case 1:
      "Todas as casas seguras foram abertas. Use Resetar para repetir a mesma seed ou Nova seed para um campo novo."
    case 2:
      "Uma mina foi aberta. As minas restantes ficaram visiveis e o tabuleiro foi bloqueado."
    case _:
      match mode === G.mode_flag():
        case 0:
          "Clique em uma casa fechada para abrir. Zeros fazem flood reveal automatico nos vizinhos validos."

        case _:
          "Clique em uma casa fechada para colocar ou remover bandeira. Casas abertas ficam bloqueadas para bandeira."
def _mode_button_class(current_mode: U32, button_mode: U32) -> String:
  match current_mode === button_mode:
    case 0:
      "toolbar-button"

    case _:
      "toolbar-button toolbar-button--active"
def css() -> String:
  ""
  ++ ":root{--bg:#d8c39a;--panel:#f4e7cb;--panel-strong:#e8d5b0;--line:#8c6b3d;--text:#2b2115;--muted:#6c5a3f;--accent:#9a5f22;--accent-2:#496a2d;--danger:#b4442a;--danger-soft:#edd1c7;--cell:#c7ab7a;--cell-open:#f7eed7;--cell-border:#8a693a;--shadow:0 12px 24px rgba(55,36,12,.12);}*{box-sizing:border-box;}html,body{margin:0;width:100%;height:100%;background:var(--bg);color:var(--text);font-family:'Trebuchet MS','Segoe UI',sans-serif;overflow:hidden;}body{overflow:hidden;}button{font:inherit;}#app,.page{width:100%;min-height:100svh;height:100svh;overflow:hidden;}"
  ++ ".shell{width:min(100%,980px);height:100svh;margin:0 auto;padding:18px;display:grid;grid-template-rows:auto auto minmax(0,1fr);gap:14px;overflow:hidden;}.card{background:var(--panel);border:1px solid var(--line);box-shadow:var(--shadow);}.hero{padding:20px 22px;display:grid;grid-template-columns:minmax(0,1fr) auto;gap:16px;align-items:start;}.eyebrow{margin:0 0 8px;font-size:12px;letter-spacing:.18em;text-transform:uppercase;color:var(--muted);font-weight:800;}.title{margin:0;font-size:38px;line-height:1;}.copy{margin:10px 0 0;max-width:62ch;line-height:1.55;color:var(--muted);}.hero-actions{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px;align-content:start;width:min(100%,270px);}.toolbar-button{border:none;border-radius:14px;min-height:46px;padding:10px 14px;background:var(--panel-strong);color:var(--text);font-weight:800;cursor:pointer;}.toolbar-button--active{background:var(--accent);color:#fff6e8;}.toolbar-button--secondary{background:var(--accent-2);color:#f7f5ea;}.toolbar-button:disabled{opacity:.55;cursor:default;}"
  ++ ".status-grid{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:12px;}.stat{padding:14px 16px;display:grid;gap:8px;align-content:start;}.stat__label{margin:0;font-size:11px;letter-spacing:.16em;text-transform:uppercase;color:var(--muted);font-weight:800;}.stat__value{font-size:24px;line-height:1;}.board-card{min-height:0;padding:16px;display:grid;grid-template-rows:auto minmax(0,1fr);gap:14px;overflow:hidden;}.board-card__head{display:flex;justify-content:space-between;gap:16px;align-items:start;}.board-title{margin:0;font-size:28px;line-height:1;}.board-copy{margin:8px 0 0;max-width:58ch;line-height:1.5;color:var(--muted);}.mode-pill{display:inline-flex;align-items:center;justify-content:center;min-height:38px;padding:8px 14px;border-radius:999px;background:var(--panel-strong);font-size:12px;font-weight:900;letter-spacing:.12em;text-transform:uppercase;}.mode-pill--flag{background:var(--accent-2);color:#f8f6eb;}.board-scroll{min-height:0;overflow:auto;padding-right:4px;}.board{display:grid;grid-template-columns:repeat(10,minmax(0,1fr));gap:8px;min-width:420px;}"
  ++ ".cell{aspect-ratio:1/1;border:1px solid var(--cell-border);background:var(--cell);color:var(--text);display:grid;place-items:center;font-weight:900;font-size:22px;cursor:pointer;padding:0;}.cell--closed{background:var(--cell);}.cell--flagged{background:#e2d0a8;color:var(--accent);}.cell--open{background:var(--cell-open);}.cell--mine{background:var(--danger-soft);color:var(--danger);}.cell--n1{color:#2d5eaa;}.cell--n2{color:#2d7d38;}.cell--n3{color:#ad4a1c;}.cell--n4{color:#6a3ea1;}.cell--n5{color:#9a2f2f;}.cell--n6{color:#1f7373;}.cell--n7{color:#4f412f;}.cell--n8{color:#202020;}.cell:disabled{cursor:default;opacity:1;}.cell__value{display:inline-flex;align-items:center;justify-content:center;width:100%;height:100%;}.cell__value--empty{color:transparent;}"
  ++ "@media (max-width:860px){.shell{padding:14px;grid-template-rows:auto auto minmax(0,1fr);}.hero{grid-template-columns:1fr;}.hero-actions{width:100%;grid-template-columns:repeat(2,minmax(0,1fr));}.status-grid{grid-template-columns:repeat(2,minmax(0,1fr));}.title{font-size:32px;}.board-title{font-size:24px;}}@media (max-width:620px){.shell{padding:12px;gap:10px;}.status-grid{grid-template-columns:1fr 1fr;gap:10px;}.board-card{padding:12px;}.board-card__head{display:grid;gap:10px;}.board{min-width:320px;gap:6px;}.cell{font-size:18px;}}"

main : App =
  app{M.GameState, M.GameEvent, init, render, on_event, none{}}
