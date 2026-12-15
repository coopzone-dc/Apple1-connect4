; Connect Four for Apple-1, adapted for A1ASM (NMOS 6502)
; Load with A1ASM at $1000; reserve zero-page bytes $80-$81 for strptr.
        .ORG $1000
strptr = $80
KBD = $D010
KBDCR = $D011
DSP = $D012
MONESC = $FF1A

; The game state lives just after the code in zero page and ordinary RAM.
; Board is 42 bytes, row-major: row 0 is the top of the display.

start:
    JSR clrboard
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
    BEQ mode1p
    CMP #'2'
    BNE mode_key
    LDA #1
    BNE mode_set
mode1p:
    LDA #2
mode_set:
    STA mode
    CMP #2
    BNE new_turn
    LDX #<msgdiff
    LDY #>msgdiff
    JSR puts
diffkey:
    JSR getkey
    CMP #'1'
    BCC diffkey
    CMP #'4'
    BCS diffkey
    SEC
    SBC #'0'
    CLC
    ADC #1
    STA ai_depth

new_turn:
    JSR drawbrd
    LDA player
    CMP #1
    BNE turn_p2
    LDX #<msg_p1
    LDY #>msg_p1
    JSR puts
    JMP rdmove
turn_p2:
    LDA mode
    CMP #2
    BNE human_p2
    LDX #<msg_cpu
    LDY #>msg_cpu
    JSR puts
    JSR cpumove
    JMP place
human_p2:
    LDX #<msg_p2
    LDY #>msg_p2
    JSR puts

rdmove:
    JSR getkey
    CMP #'Q'
    BNE nokquit
    JMP quit
nokquit:
    CMP #'R'
    BNE nokrstr
    JMP restart
nokrstr:
    CMP #'1'
    BCC bad_key
    CMP #'8'
    BCS bad_key
    SEC
    SBC #'1'
    STA column
place:
    TAX
    LDA heights,X
    CMP #6
    BCS fullcol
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
    JSR checkwin
    BCS won
    LDA movecnt
    CMP #41
    BCS draw
    INC movecnt
    LDA player
    EOR #3
    STA player
    JMP new_turn

bad_key:
    LDX #<msg_bad
    LDY #>msg_bad
    JSR puts
    JMP rdmove
fullcol:
    LDX #<msg_full
    LDY #>msg_full
    JSR puts
    JMP rdmove
won:
    JSR drawbrd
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
    BNE p2human
    LDX #<msg_cwin
    LDY #>msg_cwin
    JSR puts
    JMP game_end
p2human:
    LDX #<msg_win2
    LDY #>msg_win2
    JSR puts
    JMP game_end
draw:
    JSR drawbrd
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

; Minimax depth 2-4 with a line-threat evaluator.
cpumove:
    LDA #2
    STA player
    LDA ai_depth
    STA srchdep
    LDA #0
    STA srchply
    LDA #3
    STA rootcho
    JSR minimax
    LDA rootcho
    STA column
    RTS

; Recursive minimax. Wins score 255/0 and draws 128. Unresolved leaves use
; open line evaluation so the computer weighs threats as well as position.
minimax:
    INC srchply
    LDY srchply
    LDA srchdep
    STA frdepth,Y
    LDA player
    STA frplay,Y
    LDA #0
    STA frnext,Y
    STA frfound,Y
    LDA #3
    STA frbest,Y
srchcol:
    LDY srchply
    LDX frnext,Y
    LDA cpuorder,X
    LDY srchply
    STA frcol,Y
    STA column
    TAY
    LDA heights,Y
    CMP #6
    BCC srchleg
    JMP srchnext
srchleg:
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
    LDY srchply
    TXA
    STA frcell,Y
    LDA frcol,Y
    TAY
    LDA heights,Y
    CLC
    ADC #1
    STA heights,Y
    LDA player
    STA board,X
    JSR checkwin
    BCC snotwin
    LDA player
    CMP #2
    BNE huwin
    LDA #255
    BNE svscore
huwin:
    LDA #0
    JMP svscore
snotwin:
    LDY srchply
    LDA frdepth,Y
    CMP #1
    BEQ srchleaf
    LDA player
    EOR #3
    STA player
    DEC srchdep
    JSR minimax
    LDY srchply
    LDA frdepth,Y
    STA srchdep
    LDA frplay,Y
    STA player
    JMP srchrest
srchleaf:
    JSR evboard
    JMP svscore
svscore:
    STA srchres
srchrest:
    LDY srchply
    LDX frcell,Y
    LDA #0
    STA board,X
    LDY srchply
    LDA frcol,Y
    TAY
    LDA heights,Y
    SEC
    SBC #1
    STA heights,Y
    LDY srchply
    LDA frfound,Y
    BNE srchcmp
    LDA #1
    STA frfound,Y
    LDA srchres
    STA frbest,Y
    LDA srchply
    CMP #1
    BNE srchnext
    LDA frcol,Y
    STA rootcho
    JMP srchnext
srchcmp:
    LDA frplay,Y
    CMP #2
    BNE srchmin
    LDA srchres
    CMP frbest,Y
    BCC srchnext
    BEQ srchnext
    STA frbest,Y
    JMP uproot
srchmin:
    LDA srchres
    CMP frbest,Y
    BCS srchnext
    STA frbest,Y
uproot:
    LDA srchply
    CMP #1
    BNE srchnext
    LDA frcol,Y
    STA rootcho
srchnext:
    LDY srchply
    LDA frnext,Y
    CLC
    ADC #1
    STA frnext,Y
    CMP #7
    BCS srchdone
    JMP srchcol
srchdone:
    LDY srchply
    LDA frfound,Y
    BNE retbest
    LDA #128
    STA srchres
    JMP srchret
retbest:
    LDA frbest,Y
    STA srchres
srchret:
    DEC srchply
    RTS

; Score open four-cell windows. Open singles, pairs, and triples are worth
; 0, 3, and 12 points. Each side is capped at 100 to keep wins dominant.
evboard:
    LDA #0
    STA evcpu
    STA evhum
    LDX #0
evwin:
    STX evwid
    LDA winstart,X
    STA evidx
    LDA #0
    STA evcc
    STA evhc
    LDY #4
    LDA winstep,X
    STA evstep
evcell:
    LDX evidx
    LDA board,X
    BEQ evempty
    CMP #2
    BEQ eviscpu
    INC evhc
    JMP evadv
eviscpu:
    INC evcc
    JMP evadv
evempty:
evadv:
    LDA evidx
    CLC
    ADC evstep
    STA evidx
    DEY
    BNE evcell
    LDA evcc
    BEQ evhumln
    LDA evhc
    BNE evnext
    LDA evcc
    JSR evweight
    CLC
    ADC evcpu
    CMP #101
    BCC evstcpu
    LDA #100
evstcpu:
    STA evcpu
    JMP evnext
evhumln:
    LDA evhc
    BEQ evnext
    JSR evweight
    CLC
    ADC evhum
    CMP #101
    BCC evsthum
    LDA #100
evsthum:
    STA evhum
evnext:
    LDX evwid
    INX
    CPX #69
    BNE evwin
    LDA evcpu
    SEC
    SBC evhum
    CLC
    ADC #128
    RTS
evweight:
    CMP #3
    BEQ evwthree
    CMP #2
    BEQ evwtwo
    LDA #0
    RTS
evwtwo:
    LDA #3
    RTS
evwthree:
    LDA #12
    RTS

; Clear board and column heights.
clrboard:
    LDX #0
    LDA #0
clrloop:
    STA board,X
    INX
    CPX #42
    BNE clrloop
    LDX #0
clrhts:
    STA heights,X
    INX
    CPX #7
    BNE clrhts
    LDA #0
    STA movecnt
    RTS

; Print the 6x7 board using the Apple-1 display PIA.
drawbrd:
    LDX #<msgtitle
    LDY #>msgtitle
    JSR puts
    LDX #0
    LDA #0
    STA draw_col
drawcell:
    LDA board,X
    BEQ drawemp
    CMP #1
    BNE draw_o
    LDA #'X'
    BNE drawchar
draw_o:
    LDA #'O'
    BNE drawchar
drawemp:
    LDA #'.'
drawchar:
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
    JMP drawnext
draw_sep:
    LDA #' '
    JSR putc
drawnext:
    CPX #42
    BNE drawcell
    LDX #<msgcols
    LDY #>msgcols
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

puts:
    STX strptr
    STY strptr+1
    LDY #0
putsloop:
    LDA (strptr),Y
    BEQ putsdone
    JSR putc
    INC strptr
    BNE putsloop
    INC strptr+1
    JMP putsloop
putsdone:
    RTS

; Check all four directions through the last move. Matching runs are counted
; on both sides of the new piece.
checkwin:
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
    STA winidx
    ; Only count a run if the candidate really contains this player's piece.
    TAY
    LDA board,Y
    CMP player
    BNE chkmiss
    ; Four direction pairs: horizontal, vertical, diagonal down-right,
    ; diagonal down-left. Use bounded forward checks and then reverse checks.
    LDX #0
dirloop:
    LDA base_row
    STA win_row
    LDA base_col
    STA win_col
    LDA #1
    STA runcnt
    LDA #0
    STA side
sideloop:
    JSR stepdir
    BCC nextside
    INC runcnt
    LDA runcnt
    CMP #4
    BCS winfound
    JMP sideloop
nextside:
    LDA side
    BEQ swside
    INX
    CPX #4
    BNE dirloop
chkmiss:
    CLC
    RTS
swside:
    LDA base_row
    STA win_row
    LDA base_col
    STA win_col
    LDA #1
    STA side
    JMP sideloop
winfound:
    SEC
    RTS

; X selects horizontal, vertical, diagonal down-right, or diagonal down-left.
; Each successful call advances win_row/win_col by one cell.
stepdir:
    LDA win_row
    STA temp_row
    LDA win_col
    STA temp_col
    ; Apply vertical delta if this axis has one.
    LDA dir_row,X
    BEQ step_col
    CMP #1
    BEQ rowpos
    DEC temp_row
    JMP step_col
rowpos:
    LDA side
    BNE rowneg
    INC temp_row
    JMP step_col
rowneg:
    DEC temp_row
step_col:
    LDA dir_col,X
    BEQ chkbound
    CMP #$FF
    BEQ colnegax
    LDA side
    BNE colneg
    INC temp_col
    JMP chkbound
colnegax:
    LDA side
    BEQ colneg
    INC temp_col
    JMP chkbound
colneg:
    DEC temp_col
chkbound:
    LDA temp_row
    CMP #6
    BCS stepfail
    LDA temp_col
    CMP #7
    BCS stepfail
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
    BNE stepfail
    LDA temp_row
    STA win_row
    LDA temp_col
    STA win_col
    SEC
    RTS
stepfail:
    CLC
    RTS

msgtitle:   .byte $0D,"CONNECT FOUR",$0D,0
msgcols: .byte "1 2 3 4 5 6 7",$0D,0
msg_mode:    .byte "1 ONE PLAYER (YOU=P1 X, COMPUTER=P2 O), 2 TWO PLAYERS: ",0
msgdiff: .byte $0D,"DIFFICULTY 1 EASY, 2 NORMAL, 3 HARD: ",0
msg_p1:      .byte "PLAYER 1 (X), CHOOSE COLUMN 1-7 (Q QUIT): ",0
msg_p2:      .byte "PLAYER 2 (O), CHOOSE COLUMN 1-7 (Q QUIT): ",0
msg_cpu:     .byte "COMPUTER O MOVES",$0D,0
msg_bad:     .byte $0D,"USE 1-7",$0D,0
msg_full:    .byte $0D,"COLUMN FULL",$0D,0
msg_win1:    .byte "PLAYER 1 WINS!",$0D,0
msg_win2:    .byte "PLAYER 2 WINS!",$0D,0
msg_cwin: .byte "COMPUTER WINS!",$0D,0
msg_draw:    .byte "BOARD FULL - DRAW",$0D,0
msg_bye:     .byte $0D,"GAME OVER",$0D,0

dir_row: .byte 0,1,1,1
dir_col: .byte 1,0,1,$FF
cpuorder: .byte 3,2,4,1,5,0,6
winstart:
    .byte 0,1,2,3,7,8,9,10,14,15,16,17,21,22,23,24,28,29,30,31
    .byte 35,36,37,38
    .byte 0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19
    .byte 20
    .byte 0,1,2,3,7,8,9,10,14,15,16,17
    .byte 3,4,5,6,10,11,12,13,17,18,19,20
winstep:
    .byte 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1
    .byte 7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7
    .byte 8,8,8,8,8,8,8,8,8,8,8,8
    .byte 6,6,6,6,6,6,6,6,6,6,6,6

board:       .res 42
heights:     .res 7
player:      .byte 0
column:      .byte 0
row:         .byte 0
movecnt:  .byte 0
win_row:     .byte 0
win_col:     .byte 0
winidx:   .byte 0
runcnt:   .byte 0
side:        .byte 0
temp_row:    .byte 0
temp_col:    .byte 0
base_row:    .byte 0
base_col:    .byte 0
draw_col:    .byte 0
mode:        .byte 0
candidx: .byte 0
ai_depth:    .byte 0
srchdep: .byte 0
srchply:  .byte 0
srchres: .byte 0
rootcho: .byte 0
frdepth: .res 6
frplay: .res 6
frnext: .res 6
frbest: .res 6
frfound: .res 6
frcol: .res 6
frcell: .res 6
evcpu: .byte 0
evhum: .byte 0
evwid: .byte 0
evidx: .byte 0
evstep: .byte 0
evcc: .byte 0
evhc: .byte 0
