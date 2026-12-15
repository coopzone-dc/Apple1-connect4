.setcpu "6502"
.segment "CODE"

KBD = $D010
KBDCR = $D011
DSP = $D012
MONESC = $FF1A

; The game state lives just after the code in zero page and ordinary RAM.
; Board is 42 bytes, row-major: row 0 is the top of the display.

start:
    JSR clear_board
    LDA #1
    STA player
    LDA #$0D
    JSR putc
    LDX #<msg_mode
    LDY #>msg_mode
    JSR puts
mode_key:
    JSR getkey
    CMP #'1'
    BEQ mode_one_player
    CMP #'2'
    BNE mode_key
    LDA #1
    BNE mode_set
mode_one_player:
    LDA #2
mode_set:
    STA mode
    CMP #2
    BNE new_turn
    LDX #<msg_difficulty
    LDY #>msg_difficulty
    JSR puts
difficulty_key:
    JSR getkey
    CMP #'1'
    BCC difficulty_key
    CMP #'4'
    BCS difficulty_key
    SEC
    SBC #'0'
    CLC
    ADC #1
    STA ai_depth

new_turn:
    JSR draw_board
    LDA player
    CMP #1
    BNE turn_p2
    LDX #<msg_p1
    LDY #>msg_p1
    JSR puts
    JMP read_move
turn_p2:
    LDA mode
    CMP #2
    BNE human_p2
    LDX #<msg_cpu
    LDY #>msg_cpu
    JSR puts
    JSR computer_move
    JMP place_move
human_p2:
    LDX #<msg_p2
    LDY #>msg_p2
    JSR puts

read_move:
    JSR getkey
    CMP #'Q'
    BNE key_not_quit
    JMP quit
key_not_quit:
    CMP #'R'
    BNE key_not_restart
    JMP restart
key_not_restart:
    CMP #'1'
    BCC bad_key
    CMP #'8'
    BCS bad_key
    SEC
    SBC #'1'
    STA column
place_move:
    TAX
    LDA heights,X
    CMP #6
    BCS full_column
    ; index = (5 - height) * 7 + column
    LDA #5
    SEC
    SBC heights,X
    STA row
    ; row*7 = row*8 - row
    LDA row
    ASL A
    ASL A
    ASL A
    SEC
    SBC row
    CLC
    ADC column
    TAX
    LDA player
    STA board,X
    LDY column
    LDA heights,Y
    CLC
    ADC #1
    STA heights,Y
    JSR check_win
    BCS won
    LDA move_count
    CMP #41
    BCS draw
    INC move_count
    LDA player
    EOR #3
    STA player
    JMP new_turn

bad_key:
    LDX #<msg_bad
    LDY #>msg_bad
    JSR puts
    JMP read_move
full_column:
    LDX #<msg_full
    LDY #>msg_full
    JSR puts
    JMP read_move
won:
    JSR draw_board
    LDA player
    CMP #1
    BNE p2_won
    LDX #<msg_win1
    LDY #>msg_win1
    JSR puts
    JMP game_end
p2_won:
    LDA mode
    CMP #2
    BNE p2_human_won
    LDX #<msg_computer_wins
    LDY #>msg_computer_wins
    JSR puts
    JMP game_end
p2_human_won:
    LDX #<msg_win2
    LDY #>msg_win2
    JSR puts
    JMP game_end
draw:
    JSR draw_board
    LDX #<msg_draw
    LDY #>msg_draw
    JSR puts
game_end:
    LDX #<msg_bye
    LDY #>msg_bye
    JSR puts
    JMP MONESC
quit:
    LDX #<msg_bye
    LDY #>msg_bye
    JSR puts
    JMP MONESC
restart:
    JMP start

; Search 2, 3, or 4 plies using minimax and a line-threat evaluator.
computer_move:
    LDA #2
    STA player
    LDA ai_depth
    STA search_depth
    LDA #0
    STA search_ply
    LDA #3
    STA root_choice
    JSR minimax
    LDA root_choice
    STA column
    RTS

; Recursive minimax. Computer wins score 255, human wins 0, and draws 128.
; Unresolved leaf positions are scored by open two-, three-, and four-cell lines.
minimax:
    INC search_ply
    LDY search_ply
    LDA search_depth
    STA frame_depth,Y
    LDA player
    STA frame_player,Y
    LDA #0
    STA frame_next,Y
    STA frame_found,Y
    LDA #3
    STA frame_best,Y
search_column:
    LDY search_ply
    LDX frame_next,Y
    LDA cpu_order,X
    LDY search_ply
    STA frame_column,Y
    STA column
    TAY
    LDA heights,Y
    CMP #6
    BCC search_legal
    JMP search_next
search_legal:
    LDA #5
    SEC
    SBC heights,Y
    STA row
    ASL A
    ASL A
    ASL A
    SEC
    SBC row
    CLC
    ADC column
    TAX
    LDY search_ply
    TXA
    STA frame_cell,Y
    LDA frame_column,Y
    TAY
    LDA heights,Y
    CLC
    ADC #1
    STA heights,Y
    LDA player
    STA board,X
    JSR check_win
    BCC search_not_win
    LDA player
    CMP #2
    BNE search_human_wins
    LDA #255
    BNE search_save_score
search_human_wins:
    LDA #0
    JMP search_save_score
search_not_win:
    LDY search_ply
    LDA frame_depth,Y
    CMP #1
    BEQ search_leaf
    LDA player
    EOR #3
    STA player
    DEC search_depth
    JSR minimax
    LDY search_ply
    LDA frame_depth,Y
    STA search_depth
    LDA frame_player,Y
    STA player
    JMP search_restore
search_leaf:
    JSR eval_board
    JMP search_save_score
search_save_score:
    STA search_result
search_restore:
    LDY search_ply
    LDX frame_cell,Y
    LDA #0
    STA board,X
    LDY search_ply
    LDA frame_column,Y
    TAY
    LDA heights,Y
    SEC
    SBC #1
    STA heights,Y
    LDY search_ply
    LDA frame_found,Y
    BNE search_compare
    LDA #1
    STA frame_found,Y
    LDA search_result
    STA frame_best,Y
    LDA search_ply
    CMP #1
    BNE search_next
    LDA frame_column,Y
    STA root_choice
    JMP search_next
search_compare:
    LDA frame_player,Y
    CMP #2
    BNE search_minimize
    LDA search_result
    CMP frame_best,Y
    BCC search_next
    BEQ search_next
    STA frame_best,Y
    JMP search_update_root
search_minimize:
    LDA search_result
    CMP frame_best,Y
    BCS search_next
    STA frame_best,Y
search_update_root:
    LDA search_ply
    CMP #1
    BNE search_next
    LDA frame_column,Y
    STA root_choice
search_next:
    LDY search_ply
    LDA frame_next,Y
    CLC
    ADC #1
    STA frame_next,Y
    CMP #7
    BCS search_done
    JMP search_column
search_done:
    LDY search_ply
    LDA frame_found,Y
    BNE search_return_best
    LDA #128
    STA search_result
    JMP search_return
search_return_best:
    LDA frame_best,Y
    STA search_result
search_return:
    DEC search_ply
    RTS

; Score open four-cell windows from the computer's point of view.
; Windows containing both players score nothing. Open singles, pairs, and
; triples are worth 0, 3, and 12 points; each side is capped at 100.
; Return 128 for equality, with lower values favoring X and higher favoring O.
eval_board:
    LDA #0
    STA eval_cpu
    STA eval_human
    LDX #0
eval_window:
    STX eval_win
    LDA win_start,X
    STA eval_index
    LDA #0
    STA eval_cc
    STA eval_hc
    LDY #4
    LDA win_step,X
    STA eval_step
eval_cell:
    LDX eval_index
    LDA board,X
    BEQ eval_empty
    CMP #2
    BEQ eval_is_cpu
    INC eval_hc
    JMP eval_advance
eval_is_cpu:
    INC eval_cc
    JMP eval_advance
eval_empty:
eval_advance:
    LDA eval_index
    CLC
    ADC eval_step
    STA eval_index
    DEY
    BNE eval_cell
    LDA eval_cc
    BEQ eval_human_line
    LDA eval_hc
    BNE eval_next_window
    LDA eval_cc
    JSR eval_weight
    CLC
    ADC eval_cpu
    CMP #101
    BCC eval_store_cpu
    LDA #100
eval_store_cpu:
    STA eval_cpu
    JMP eval_next_window
eval_human_line:
    LDA eval_hc
    BEQ eval_next_window
    JSR eval_weight
    CLC
    ADC eval_human
    CMP #101
    BCC eval_store_human
    LDA #100
eval_store_human:
    STA eval_human
eval_next_window:
    LDX eval_win
    INX
    CPX #69
    BNE eval_window
    LDA eval_cpu
    SEC
    SBC eval_human
    CLC
    ADC #128
    RTS

; A = number of pieces in an uncontested window; return its line weight.
eval_weight:
    CMP #3
    BEQ eval_weight_three
    CMP #2
    BEQ eval_weight_two
    LDA #0
    RTS
eval_weight_two:
    LDA #3
    RTS
eval_weight_three:
    LDA #12
    RTS

; Clear board and column heights.
clear_board:
    LDX #0
    LDA #0
clear_loop:
    STA board,X
    INX
    CPX #42
    BNE clear_loop
    LDX #0
clear_heights:
    STA heights,X
    INX
    CPX #7
    BNE clear_heights
    LDA #0
    STA move_count
    RTS

; Print the 6x7 board using the Apple-1 display PIA.
draw_board:
    LDX #<msg_title
    LDY #>msg_title
    JSR puts
    LDX #0
    LDA #0
    STA draw_col
draw_cell:
    LDA board,X
    BEQ draw_empty
    CMP #1
    BNE draw_o
    LDA #'X'
    BNE draw_char
draw_o:
    LDA #'O'
    BNE draw_char
draw_empty:
    LDA #'.'
draw_char:
    JSR putc
    INX
    INC draw_col
    LDA draw_col
    CMP #7
    BNE draw_sep
    LDA #0
    STA draw_col
    LDA #$0D
    JSR putc
    JMP draw_next
draw_sep:
    LDA #' '
    JSR putc
draw_next:
    CPX #42
    BNE draw_cell
    LDX #<msg_columns
    LDY #>msg_columns
    JSR puts
    RTS

; Get one key, masking the Apple-1 high-bit flag.
getkey:
    LDA KBDCR
    BPL getkey
    LDA KBD
    AND #$7F
    RTS

; Character output: wait while display is busy, then write the byte.
putc:
    BIT DSP
    BMI putc
    STA DSP
    RTS

; X/Y point at a zero-terminated string.
.segment "ZEROPAGE"
strptr: .res 2

.segment "CODE"
puts:
    STX strptr
    STY strptr+1
    LDY #0
puts_loop:
    LDA (strptr),Y
    BEQ puts_done
    JSR putc
    INC strptr
    BNE puts_loop
    INC strptr+1
    JMP puts_loop
puts_done:
    RTS

; Check all four directions through the last move. Matching runs are counted
; on both sides of the new piece.
check_win:
    ; Find the newest occupied cell (the only cell placed this turn).
    LDA row
    STA win_row
    LDA column
    STA win_col
    STA base_col
    LDA row
    STA base_row
    ; Candidate board index.
    LDA row
    ASL A
    ASL A
    ASL A
    SEC
    SBC row
    CLC
    ADC column
    STA win_index
    ; The candidate must be the piece that was just placed. This also keeps
    ; stale row/column values from being counted as the first piece in a run.
    TAY
    LDA board,Y
    CMP player
    BNE check_win_miss
    ; Four direction pairs: horizontal, vertical, diagonal down-right,
    ; diagonal down-left. Use bounded forward checks and then reverse checks.
    LDX #0
direction_loop:
    LDA base_row
    STA win_row
    LDA base_col
    STA win_col
    LDA #1
    STA run_count
    LDA #0
    STA side
side_loop:
    JSR step_direction
    BCC next_side
    INC run_count
    LDA run_count
    CMP #4
    BCS win_found
    JMP side_loop
next_side:
    LDA side
    BEQ switch_side
    INX
    CPX #4
    BNE direction_loop
check_win_miss:
    CLC
    RTS
switch_side:
    LDA base_row
    STA win_row
    LDA base_col
    STA win_col
    LDA #1
    STA side
    JMP side_loop
win_found:
    SEC
    RTS

; X selects horizontal, vertical, diagonal down-right, or diagonal down-left.
; Each successful call advances win_row/win_col by one cell.
step_direction:
    LDA win_row
    STA temp_row
    LDA win_col
    STA temp_col
    ; Apply vertical delta if this axis has one.
    LDA dir_row,X
    BEQ step_col
    CMP #1
    BEQ row_positive
    DEC temp_row
    JMP step_col
row_positive:
    LDA side
    BNE row_negative
    INC temp_row
    JMP step_col
row_negative:
    DEC temp_row
step_col:
    LDA dir_col,X
    BEQ check_bounds
    CMP #$FF
    BEQ col_negative_axis
    LDA side
    BNE col_negative
    INC temp_col
    JMP check_bounds
col_negative_axis:
    LDA side
    BEQ col_negative
    INC temp_col
    JMP check_bounds
col_negative:
    DEC temp_col
check_bounds:
    LDA temp_row
    CMP #6
    BCS step_fail
    LDA temp_col
    CMP #7
    BCS step_fail
    ; Recalculate index = row*7+col.
    LDA temp_row
    ASL A
    ASL A
    ASL A
    SEC
    SBC temp_row
    CLC
    ADC temp_col
    TAY
    LDA board,Y
    CMP player
    BNE step_fail
    LDA temp_row
    STA win_row
    LDA temp_col
    STA win_col
    SEC
    RTS
step_fail:
    CLC
    RTS

msg_title:   .byte $0D,"CONNECT FOUR",$0D,0
msg_columns: .byte "1 2 3 4 5 6 7",$0D,0
msg_mode:    .byte "1 ONE PLAYER (YOU=P1 X, COMPUTER=P2 O), 2 TWO PLAYERS: ",0
msg_difficulty: .byte $0D,"DIFFICULTY 1 EASY, 2 NORMAL, 3 HARD: ",0
msg_p1:      .byte "PLAYER 1 (X), CHOOSE COLUMN 1-7 (Q QUIT): ",0
msg_p2:      .byte "PLAYER 2 (O), CHOOSE COLUMN 1-7 (Q QUIT): ",0
msg_cpu:     .byte "COMPUTER O MOVES",$0D,0
msg_bad:     .byte $0D,"USE 1-7",$0D,0
msg_full:    .byte $0D,"COLUMN FULL",$0D,0
msg_win1:    .byte "PLAYER 1 WINS!",$0D,0
msg_win2:    .byte "PLAYER 2 WINS!",$0D,0
msg_computer_wins: .byte "COMPUTER WINS!",$0D,0
msg_draw:    .byte "BOARD FULL - DRAW",$0D,0
msg_bye:     .byte $0D,"GAME OVER",$0D,0

dir_row: .byte 0,1,1,1
dir_col: .byte 1,0,1,$FF
cpu_order: .byte 3,2,4,1,5,0,6
win_start:
    .byte 0,1,2,3,7,8,9,10,14,15,16,17,21,22,23,24,28,29,30,31
    .byte 35,36,37,38
    .byte 0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19
    .byte 20
    .byte 0,1,2,3,7,8,9,10,14,15,16,17
    .byte 3,4,5,6,10,11,12,13,17,18,19,20
win_step:
    .byte 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1
    .byte 7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7
    .byte 8,8,8,8,8,8,8,8,8,8,8,8
    .byte 6,6,6,6,6,6,6,6,6,6,6,6

board:       .res 42,0
heights:     .res 7,0
player:      .byte 0
column:      .byte 0
row:         .byte 0
move_count:  .byte 0
win_row:     .byte 0
win_col:     .byte 0
win_index:   .byte 0
run_count:   .byte 0
side:        .byte 0
temp_row:    .byte 0
temp_col:    .byte 0
base_row:    .byte 0
base_col:    .byte 0
draw_col:    .byte 0
mode:        .byte 0
candidate_index: .byte 0
ai_depth:    .byte 0
search_depth: .byte 0
search_ply:  .byte 0
search_result: .byte 0
root_choice: .byte 0
frame_depth: .res 6,0
frame_player: .res 6,0
frame_next: .res 6,0
frame_best: .res 6,0
frame_found: .res 6,0
frame_column: .res 6,0
frame_cell: .res 6,0
eval_cpu: .byte 0
eval_human: .byte 0
eval_win: .byte 0
eval_index: .byte 0
eval_step: .byte 0
eval_cc: .byte 0
eval_hc: .byte 0
