;==============================================================================
; oxygen.asm - the oxygen supply (Atlantis only: OX_SUPPLY)
;
; His oxygen runs down while he plays, and if it runs out he drowns. A
; full tank lasts CFG_OX_TIME seconds, and he has a full one at the start
; of every level and with every new life. Oxygen tanks drop at regular
; times, not at random: one every CFG_TANK_EVERY seconds, in the missile's
; slot like the power-ups (MSL_KIND_TANK, after the pill), and one more
; the moment the gauge turns red and the alarm starts: his last chance
; (ox_low). It doesn't sink
; from the top: it appears on the bottom near him, just above the weed,
; and lies there CFG_TANK_STAY seconds (ox_appear); taking one fills him
; up again. One he leaves is gone, and the next comes at its time.
;
; THE GAUGE is on row 0, right of the level's bar, which is shorter in
; Atlantis for it: the word O2 in cell OX_COL - 1, in the water's white
; as DONE is, then a tube on the bar's lines 2 to 5 from OX_GAP pixels
; into cell OX_COL (a little water after O2) to the right edge. Its
; top and bottom lines and its two ends are always drawn; lines 3 and 4
; hold what is left between them, from the left, in CFG_OX_INK, and in
; CFG_OX_LOW_INK for the last CFG_OX_LOW seconds (ox_attrs, when it
; crosses and on a refill); meanwhile an alarm trills each time it loses
; a pixel (ox_low, ox_alarm).
;
;   row 0   DONE ━━━━━━━━━━━━━━━━         O2 ▭▭▭▭▭▭▬▬▬▬▬
;
; ITS CLOCK: through a game (not the attract demo, which can't take
; tanks), main_loop's two missile_update calls come to ox_tick first
; (msl_calls_set, invincible.asm, points them here and writes the rest
; of the chain into ox_next). Most 1/50 seconds it only counts ox_frac
; down: about 40 T-states. Every OX_PX_TICKS it takes a pixel off the
; gauge, counts the tank's time, and on the last pixel sets diver_touch,
; so main_loop's ground check makes it a hit like the black ground (the
; pill's no-hit holds it off while it lasts). Moves don't run under a
; level's banner, in the quake or while he dies, so his oxygen keeps
; then.
;
; THE DRAWING: when the gauge on the screen (ox_shown) is not what is
; left (ox_px), ox_behind points ox_tick's first jump at ox_draw, which
; redraws one cell a 1/50 second (two bytes) until they agree, so a
; refill rises over a few steps and no step pays for the whole gauge. It
; waits on a step whose level bar has news (HUD_BAR), so the two never
; fall in one frame. Nothing else draws on row 0 there: no sprite
; reaches it.
;
; LYING ON THE BOTTOM: power_sink (hot, full) moves every power-up down
; by CFG_POWER_SPEED 256ths of a pixel a 1/50 second and lets it go
; below POWER_LOW. When a tank appears, ox_appear (from ink_if, which
; missile_or_power ends with) puts it OX_TANK_UP pixels above POWER_LOW
; and writes 1 into power_sink's speed, with msl_pfrac set so it is gone
; after exactly CFG_TANK_STAY seconds: it creeps a pixel at most every
; five seconds, so it lies still. Any other power-up puts the speed back.
;
; WHERE IT LIVES: all in the data block (OX_CODE, expanded by main.asm),
; its numbers in bss.asm. Elsewhere only calls: ox_fill from level_enter
; and death_end, ox_start from bar_start (a new game's screen), ox_appear
; from ink_if, and the tank's take from inv_take_if.
;==============================================================================

OX_COL          equ 24                  ; the gauge's first cell; O2 is the one before
OX_CELLS        equ 32 - OX_COL         ; 8
OX_PIXELS       equ OX_CELLS * 8        ; 64: ox_px and ox_shown count from the first cell's left
OX_GAP          equ 2                   ; water between O2 and the tube: never drawn, so
OX_EMPTY        equ OX_GAP              ; ox_px at OX_EMPTY is none left
OX_FIRST_MASK   equ $FF >> OX_GAP       ; the first cell's pixels past the gap
OX_LEFT_END     equ $80 >> OX_GAP       ; the tube's left end, its first pixel
; 1/50 seconds a pixel of the gauge lasts, the tank's time in pixels, and
; ox_px when it turns CFG_OX_LOW_INK, all rounded.
OX_PX_TICKS     equ (CFG_OX_TIME * 50 + (OX_PIXELS - OX_GAP) / 2) / (OX_PIXELS - OX_GAP)
OX_TANK_PX      equ (CFG_TANK_EVERY * 50 + OX_PX_TICKS / 2) / OX_PX_TICKS
OX_LOW_PX       equ OX_EMPTY + (CFG_OX_LOW * 50 + OX_PX_TICKS / 2) / OX_PX_TICKS
; A tank lies CFG_TANK_STAY * 50 1/50 seconds, sinking a 256th of a
; pixel each: OX_TANK_UP whole pixels above POWER_LOW, with OX_TANK_FRAC
; already in msl_pfrac.
OX_TANK_TICKS   equ CFG_TANK_STAY * 50
OX_TANK_UP      equ (OX_TANK_TICKS - 1) / 256
OX_TANK_FRAC    equ (OX_TANK_UP + 1) * 256 - OX_TANK_TICKS
OX_ATTR         equ CFG_OX_INK | SEA
OX_LOW_ATTR     equ CFG_OX_LOW_INK | SEA
TANK_ATTR       equ CFG_FALL_TANK_INK | SEA

        ASSERT OX_COL - 1 == BAR_COL + BAR_CELLS, "the O2 cell is just right of the bar (bar.asm's BAR_CELLS)"
        ASSERT OX_PX_TICKS >= 1 && OX_PX_TICKS <= 255, "CFG_OX_TIME: 2 to 326 seconds"
        ASSERT OX_TANK_PX >= 1 && OX_TANK_PX <= 255, "CFG_TANK_EVERY: from a second to 255 of the gauge's pixels"
        ASSERT OX_LOW_PX > OX_EMPTY && OX_LOW_PX < OX_PIXELS, "CFG_OX_LOW: under CFG_OX_TIME"
        ASSERT CFG_TANK_STAY >= 1 && OX_TANK_UP <= 7, "CFG_TANK_STAY: 1 to 40 seconds"
        ASSERT TANK_ATTR != WATER_ATTR, "the tank's ink is the water's (white)"
        ASSERT OX_ATTR != WATER_ATTR && OX_LOW_ATTR != WATER_ATTR, "the gauge's ink is the water's (white)"

        MACRO OX_CODE

;------------------------------------------------------------------------------
; ox_tick - main_loop's missile_update calls through a game, once a 1/50
; second: the oxygen, then the rest of the chain (ox_next's operand).
; Corrupts: AF, BC, DE, HL (as missile_update)
;------------------------------------------------------------------------------
ox_tick:
        jp ox_quiet             ; ox_draw while the gauge is behind (ox_behind)
ox_quiet:
        ld hl,ox_frac
        dec (hl)
ox_next:
        jp nz,missile_update    ; the rest: msl_calls_set writes it
        ld (hl),OX_PX_TICKS
        ; A pixel of oxygen is used.
        ld hl,ox_px
        ld a,(hl)
        cp OX_EMPTY
        jr z,ox_drown
        dec (hl)
        ld a,(hl)
        cp OX_LOW_PX
        call c,ox_low           ; low: the alarm again, and the gauge's colour
        call ox_behind
        jr ox_tank_time
ox_drown:
        ld a,1
        ld (diver_touch),a      ; none left: a hit, as the black ground is
ox_tank_time:
        ld hl,ox_tank
        dec (hl)
        jr nz,ox_tank_wait
        ld (hl),OX_TANK_PX
        ld a,1
        ld (ox_due),a           ; a tank's time
ox_tank_wait:
        ld a,(ox_due)
        or a
        jr z,ox_rest
        ld a,(msl_phase)
        or a
        jr nz,ox_rest           ; the slot is busy: the next pixel
        ld (ox_due),a
        ld (msl_wait),a         ; the slot's turn at once (missile_or_power)
        ld a,MSL_KIND_TANK
        ld (msl_next),a
ox_rest:
        ld hl,(ox_next + 1)
        jp (hl)

;------------------------------------------------------------------------------
; ox_draw - ox_tick's start while the gauge on the screen is behind: one
; cell of it, towards what is left, then the tick. Corrupts: AF, BC, DE, HL
;------------------------------------------------------------------------------
ox_draw:
        ld a,(hud_dirty)
        bit HUD_BAR,a
        jr nz,ox_quiet          ; the bar draws this step: the gauge waits
        ld a,(ox_shown)
        ld c,a
        ld a,(ox_px)
        sub c
        jr z,ox_there
        jr c,ox_less
        ; More: the cell with the shown length's next pixel, filled up to
        ; what is left or its end.
        ld a,c
        and $F8
        ld d,a                  ; D = the cell's first pixel
        add a,8
        ld b,a
        ld a,(ox_px)
        cp b
        jr c,ox_new
        ld a,b
        jr ox_new
ox_less:
        ; Less: the cell with the shown length's last pixel, emptied down
        ; to what is left or its start.
        ld a,c
        dec a
        and $F8
        ld d,a
        ld b,a
        ld a,(ox_px)
        cp b
        jr nc,ox_new
        ld a,b
ox_new: ld (ox_shown),a
        sub d                   ; its filled pixels, 0 to 8
        ld b,a
        inc b
        xor a
        jr ox_count
ox_pixel:
        scf
        rra
ox_count:
        djnz ox_pixel           ; A = that many 1s from the left
        ld e,a
        ld a,d
        or a
        jr nz,ox_later
        ld a,e
        and OX_FIRST_MASK       ; the first cell: the gap after O2 stays water,
        or OX_LEFT_END          ; and the tube's left end is always there
        ld e,a
        xor a
        jr ox_put
ox_later:
        cp OX_PIXELS - 8
        jr nz,ox_put
        set 0,e                 ; the last cell: the tube's right end
ox_put:
        rrca
        rrca
        rrca
        add a,OX_COL
        ld l,a
        ld h,high (SCREEN + 3 * 256)
        ld (hl),e               ; lines 3 and 4; 2 and 5 are the tube's
        inc h
        ld (hl),e
        jp ox_quiet
ox_there:
        ld hl,ox_quiet
        ld (ox_tick + 1),hl     ; nothing to draw
        jp ox_quiet

; ox_behind - the gauge is to be drawn again: ox_tick starts at ox_draw.
; Corrupts: HL
ox_behind:
        ld hl,ox_draw
        ld (ox_tick + 1),hl
        ret

;------------------------------------------------------------------------------
; ox_low - each pixel of the gauge used while it is low (CFG_OX_LOW_INK):
; on the first, a tank is sent (ox_due); each time, the alarm's trill
; again, then the colour (painted again; the same after
; the first). So it trills about every OX_PX_TICKS until he takes a tank
; or drowns; a new sound meanwhile is cut short by the next trill.
; Corrupts: AF, BC, DE, HL
;------------------------------------------------------------------------------
ox_low:
        ; In: A = ox_px. The first red pixel: his last chance, a tank at
        ; once (as soon as the slot is free), whatever the tank's clock says.
        cp OX_LOW_PX - 1
        jr nz,ox_trill
        ld (ox_due),a           ; not 0: OX_LOW_PX > OX_EMPTY >= 1
ox_trill:
    IFNDEF NO_SOUND
        ld hl,ox_alarm
        call snd_tune_start
    ENDIF
        ; fall through
;------------------------------------------------------------------------------
; ox_attrs - the gauge's cells' colour: CFG_OX_INK, or CFG_OX_LOW_INK when
; little is left. Corrupts: AF, B, HL
;------------------------------------------------------------------------------
ox_attrs:
        ld a,(ox_px)
        cp OX_LOW_PX
        ld a,OX_ATTR
        jr nc,ox_paint
        ld a,OX_LOW_ATTR
ox_paint:
        ld hl,ATTRS + OX_COL
        ld b,OX_CELLS
ox_cell:
        ld (hl),a
        inc l
        djnz ox_cell
        ret

;------------------------------------------------------------------------------
; ox_fill - a full tank, and the next tank CFG_TANK_EVERY away: a new
; level (level_enter, and each level a code skips) and a new life
; (death_end). Corrupts: AF, B (HL kept: level_enter's row)
;------------------------------------------------------------------------------
ox_fill:
        ld a,OX_TANK_PX
        ld (ox_tank),a
        xor a
        ld (ox_due),a
        ; fall through
; ox_refill - a full tank (a tank taken, too). Corrupts: AF, B (HL kept)
ox_refill:
        push hl
        ld a,OX_PIXELS
        ld (ox_px),a
        ld a,OX_PX_TICKS
        ld (ox_frac),a
        call ox_attrs
        call ox_behind
        pop hl
        ret

;------------------------------------------------------------------------------
; ox_take - inv_take_if, a tank: full again, then the power-up's end.
;------------------------------------------------------------------------------
ox_take:
        call ox_refill
        jp power_done           ; gone, with the power-up's jingle

;------------------------------------------------------------------------------
; ox_start - a new game's screen (bar_start, after draw_scenery): O2 and
; the full gauge, at once (the screen is new; nothing moves yet). The
; attract demo shows it full and never uses it. Corrupts: AF, BC, DE, HL
;------------------------------------------------------------------------------
ox_start:
        ld hl,ox_label
        ld de,SCREEN + 1 * 256 + OX_COL - 1
        ld b,6
ox_word:
        ld a,(hl)
        ld (de),a
        inc hl
        inc d
        djnz ox_word
        ld h,high (SCREEN + 2 * 256)
        ld c,4                  ; lines 2 to 5, all full
ox_line:
        ld l,OX_COL
        ld (hl),OX_FIRST_MASK   ; the first cell after the gap
        inc l
        ld b,OX_CELLS - 1
ox_byte:
        ld (hl),$FF
        inc l
        djnz ox_byte
        inc h
        dec c
        jr nz,ox_line
        ; The level bar's tube (bar.asm): its top and bottom lines, the
        ; bar's whole length; the points fill the lines between.
        ld hl,BAR_LINE + BAR_COL
        call ox_rule
        ld hl,BAR_LINE + 3 * 256 + BAR_COL
        call ox_rule
        ld a,OX_PIXELS
        ld (ox_shown),a
        jp ox_attrs

; ox_rule - a line of the level bar's tube from HL, BAR_CELLS long.
; Corrupts: B, HL
ox_rule:
        ld b,BAR_CELLS
ox_rule_byte:
        ld (hl),$FF
        inc l
        djnz ox_rule_byte
        ret

;------------------------------------------------------------------------------
; ox_appear - ink_if's start. A power-up that has just appeared (still at
; POWER_TOP): a tank goes to the bottom, to lie there; anything else
; sinks at CFG_POWER_SPEED. Corrupts: AF
;------------------------------------------------------------------------------
ox_appear:
        ld a,(msl_y)
        cp POWER_TOP
        ret nz                  ; sinking already: as it was
        ld a,(msl_kind)
        cp MSL_KIND_TANK
        ld a,CFG_POWER_SPEED
        jr nz,ox_speed
        ld a,POWER_LOW - OX_TANK_UP
        ld (msl_y),a
        ld a,OX_TANK_FRAC
        ld (msl_pfrac),a
        ld a,1                  ; a 256th of a pixel a 1/50 second
ox_speed:
        ld (power_sink + 4),a   ; power_sink's ADD A,speed
        ret

        ASSERT {b power_sink + 3} == $C6 && {b power_sink + 4} == CFG_POWER_SPEED, "power_sink does not start LD A,(msl_pfrac) / ADD A,CFG_POWER_SPEED: ox_appear writes its speed"

; O2, as DONE is drawn (bar.asm): six lines, the cell's first column clear.
ox_label:
        db %01110111            ; .###.###
        db %01010001            ; .#.#...#
        db %01010001            ; .#.#...#
        db %01010111            ; .#.#.###
        db %01010100            ; .#.#.#..
        db %01110111            ; .###.###

        ENDM

; The low-oxygen alarm (ox_low): a fast, shrill trill between two high
; tones, about 2,600 Hz and 1,950 Hz, 2/50 second each (sound.asm's tunes:
; half-periods in scanlines, then 1/50 seconds; the first note is
; counted down before it plays, so short). In the cold block: the data
; block is full, and the player reads only a note's two bytes as it
; starts one, not every frame.
        COLD
ox_alarm:
        db 3, 2, 4, 2, 3, 2, 4, 2, 3, 2, 4, 2, 3, 2, 4, 2, 0
        HOT
