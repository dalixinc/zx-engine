;==============================================================================
; trigon/theme.asm - the fish and the missile in colour
;
; A sprite has no colour of its own: it takes its cells'. Atlantis's fish
; and missile take the water's white; Trigon's enemies are in the dark
; inks (config.asm), so each step the fish's cells are painted its colour
; (CFG_ANGLER_INK, CFG_PIRANHA_INK) and a missile's up in the water
; CFG_MISSILE_INK, and last step's cells are given back to the water.
; The bombs already paint theirs (wheel_colours), from CFG_LEVELS.
;
; trigon_paint is main_loop's fish draw (fish_draw_call), and ends by
; jumping to the fish's own draw, tp_real, which the burst, the flash and
; the wait set (boom.asm writes FISH_DRAW_TO, which is tp_real here).
; While the fish bursts, flashes or waits it keeps its own colours, and
; under the "LEVEL n" banner nothing is painted. Another sprite in a
; painted cell takes that colour: the Spectrum's clash.
;
; Cost (measured in docs/TRIGON.md): next to nothing on the heavy step,
; about 3 scanlines on another where nothing it paints has changed, and
; about 11 where something has.
;==============================================================================

;------------------------------------------------------------------------------
; trigon_paint - main_loop, in the fish's draw place
;
; Most steps nothing it paints has changed: the fish crosses a cell in 8
; steps, a missile in 4, and the bomb's box stays put as often. So it
; works out this step's cells first (the fish's, and its colour, the
; missile's, and the bomb's box, which it paints round), and if they are
; last step's, the cells are already right and it paints nothing (about
; 3 scanlines). Otherwise last step's cells are given back to the water
; and this step's painted. After the banner, and twice in 32 1/50
; seconds as a safety net, it paints whatever.
; At 50 it does nothing on the step that rotates the slow buffer, the
; heaviest: a change waits one step, so a cell can be the water's
; colour for a 1/50 second. (Repainting only the fish or only the
; missile, when only one moved, was tried and measured the same, for
; 285 bytes more.)
; Corrupts: AF, BC, DE, HL (and what the fish's draw does)
;------------------------------------------------------------------------------
trigon_paint:
        ld hl,hud_dirty
        bit HUD_BANNER,(hl)
        jr z,.go
        ld a,1
        ld (tp_force),a         ; the banner's cells: paint again after it
        jp .draw
.go:    ; At 50, the step that rotates the slow buffer after its copy
        ; (slow_phase 0 here, before scroll_blit) is the heaviest:
        ; leave the cells to the next step, one 1/50 second later. At 25
        ; the picture frame has the time.
        ld a,(step_ticks)
        dec a
        jr nz,.when
        ld a,(slow_phase)
        or a
        jp z,.draw
.when:  ; E: bit 0 the fish's cells changed, bit 1 the missile's, bit 2
        ; paint both whatever (the bomb's box moved, after the banner,
        ; or the every-32-frames safety net).
        ld e,0
        ld a,(tp_force)
        or a
        jr nz,.all
        ld a,(frame_count)
        and 30                  ; two 1/50 seconds in 32: one is not skipped
        jr nz,.fish
.all:   set 2,e
        ; The fish: drawing (not bursting, flashing or waiting)?
.fish:  ld hl,(tp_real)
        push de
        ld de,fish_draw_fast
        or a
        sbc hl,de
        pop de
        ld a,0
        jr nz,.fnone
        ld a,(fish_x)
        rrca
        rrca
        rrca
        and 31
        ld l,a
        ld a,(fish_y)           ; a 9-row fish always covers two rows
        rrca
        rrca
        rrca
        and 31
        ld h,a
        ld (tp_new_fat),hl
    IFDEF TWO_FISH
        ld a,(fish_draw_fast.img + 1)
        cp low rfish_images
        ld a,CFG_ANGLER_INK
        jr z,.fnone
    ENDIF
        ld a,CFG_PIRANHA_INK
.fnone: ld (tp_new_fink),a      ; 0 = no fish painted
        ld hl,tp_fish_ink
        cp (hl)
        jr nz,.fdiff
        or a
        jr z,.msl               ; none then, none now
        ld hl,(tp_new_fat)
        ld bc,(tp_fish_at)
        or a
        sbc hl,bc
        jr z,.msl
.fdiff: set 0,e
        ; The missile, up in the water only (not in its hatch, not down
        ; in the seabed's rows), and a falling power-up in its kind's
        ; colour. tp_new_mon is the colour: a new one repaints as a move does.
.msl:   xor a
        ld (tp_new_mon),a
    IFDEF POWERUPS
        ; Flying, it is the missile (kind 0); sinking, a power-up. Its
        ; colour by kind (tp_kinds), the bubble none. Inline: this runs
        ; every step, and a call cost late steps at level 6.
        ld a,(msl_phase)
        cp MSL_FLY
        jr c,.mcmp              ; waiting, or in its hatch
        ld a,(msl_kind)
        add a,low tp_kinds
        ld l,a
        ld h,high tp_kinds
        ld a,(hl)
        or a
        jr z,.mcmp
        ld (.mink + 1),a
        ; A sinking power-up covers other cells only at y & 7 = 0 or 1
        ; (power_sink moves it a pixel at a time, so a paint every other
        ; 1/50 second still sees one of them). Between, its box is the
        ; one last worked out: keep its colour and skip the work.
        ld c,a
        ld a,l
        cp low tp_kinds
        jr z,.mbox              ; the missile: its box each step
        ld a,c
        ld hl,tp_msl_on
        cp (hl)
        jr nz,.mbox             ; a new power-up: its box now
        ld a,(msl_y)
        and 6
        jr z,.mbox
        ld a,c
        ld (tp_new_mon),a       ; the same cells, the same colour
        jr .bomb
.mbox:
    ELSE
        ld a,(msl_phase)
        cp MSL_FLY
        jr nz,.mcmp
    ENDIF
        ld a,(msl_y)
        cp BACK_ROW * 8 - MISSILE_HEIGHT + 1
        jr nc,.mcmp
        ld c,a
        rrca
        rrca
        rrca
        and 31
        ld h,a                  ; its top row
        ld a,c
        and 7
        ld b,1
        jr z,.rows
        inc b                   ; off a row's top: two rows
.rows:  ld a,(msl_x)
        ld l,a
        and 7
        ld c,1
        cp 8 - MISSILE_WIDTH + 1
        jr c,.cols
        inc c                   ; across a column's edge: two columns
.cols:  ld a,l
        rrca
        rrca
        rrca
        and 31
        ld l,a
        ld (tp_new_mat),hl
        ld (tp_new_msize),bc
    IFDEF POWERUPS
.mink:  ld a,0                  ; its colour, written above
    ELSE
        ld a,CFG_MISSILE_INK
    ENDIF
        ld (tp_new_mon),a
.mcmp:  ld a,(tp_new_mon)
        ld hl,tp_msl_on
        cp (hl)
        jr nz,.mdiff
        or a
        jr z,.bomb
        ld hl,(tp_new_mat)
        ld bc,(tp_msl_at)
        or a
        sbc hl,bc
        jr nz,.mdiff
        ld hl,(tp_new_msize)
        ld bc,(tp_msl_size)
        sbc hl,bc               ; carry is clear
        jr z,.bomb
.mdiff: set 1,e
        ; The bomb's painted box: when it moves, it may have put water
        ; on a cell of ours, or left one we passed over.
.bomb:  call tp_diver            ; his belt's cells, on their own (TP_DATA)
        ld hl,(wheel_pc0)       ; and wheel_pc1
        ld bc,(tp_wpc)
        or a
        sbc hl,bc
        jr nz,.bdiff
        ld hl,(wheel_pr0)       ; and wheel_pr1
        ld bc,(tp_wpr)
        sbc hl,bc
        jr nz,.bdiff
        ld a,(wheel_attr_n)
        ld hl,tp_wn
        cp (hl)
    IFDEF TWO_BOMBS
        jr z,.bomb2
.bdiff: set 2,e
        ; The second bomb's box the same way (src/trigon/twobomb.asm).
.bomb2: ld hl,(b2.wheel_pc0)
        ld bc,(tp_w2pc)
        or a
        sbc hl,bc
        jr nz,.b2diff
        ld hl,(b2.wheel_pr0)
        ld bc,(tp_w2pr)
        sbc hl,bc
        jr nz,.b2diff
        ld a,(b2.wheel_attr_n)
        ld hl,tp_w2n
        cp (hl)
        jr z,.decide
.b2diff:
        set 3,e
    ELSE
        jr z,.decide
.bdiff: set 2,e
    ENDIF
.decide:
        ld a,e
        or a
        jp z,.draw              ; the cells are as they should be
.both:
        ld a,(tp_fish_on)
        or a
        call nz,tp_fish_water
        ld a,(tp_msl_on)
        or a
        call nz,tp_msl_water
        call tp_fish_new
        call tp_msl_new
        jr .p4
.p4:    ld hl,(wheel_pc0)
        ld (tp_wpc),hl
        ld hl,(wheel_pr0)
        ld (tp_wpr),hl
        ld a,(wheel_attr_n)
        ld (tp_wn),a
    IFDEF TWO_BOMBS
        ld hl,(b2.wheel_pc0)
        ld (tp_w2pc),hl
        ld hl,(b2.wheel_pr0)
        ld (tp_w2pr),hl
        ld a,(b2.wheel_attr_n)
        ld (tp_w2n),a
    ENDIF
        xor a
        ld (tp_force),a
.draw:  ld hl,(tp_real)
        jp (hl)
        ASSERT wheel_pc1 == wheel_pc0 + 1 && wheel_pr1 == wheel_pr0 + 1

; The fish's cells (2 rows, 3 columns at tp_fish_at) and the missile's
; (tp_msl_at, tp_msl_size): water, their colour, or this step's taken on
; (tp_new_* into the record) and painted. Corrupt: AF, BC, DE, HL
tp_fish_water:
        ld a,WATER_ATTR
        jr tp_fish_box
tp_fish_paint:
        ld a,(tp_fish_ink)
tp_fish_box:
        ld hl,(tp_fish_at)
        ld bc,(2 << 8) | 3
        jp tp_box
tp_fish_new:
        ld a,(tp_new_fink)
        ld (tp_fish_ink),a
        ld (tp_fish_on),a       ; not 0 = painted
        or a
        ret z
        ld hl,(tp_new_fat)
        ld (tp_fish_at),hl
        jr tp_fish_paint

; tp_box and tp_cells are in the data block (TP_DATA, main.asm), where
; Trigon has room and the code is as fast: a byte there costs the tape
; one byte, a byte of hot code two.
; A belt's byte: its ink on the sea, or 0 for white (CFG_BELTS).
        MACRO BELT ink?
    IF ink? == WHITE
        db 0                    ; the sea's own ink: nothing painted
    ELSE
        db ink? | SEA
    ENDIF
        ENDM
; The same, its ink not bright (the sea's black is the same either way).
        MACRO BELT_DIM ink?
        db ink? | (SEA & ~BRIGHT)
        ENDM

        COLD                    ; once a level
; tb_level, each level and a new game: his belt (CFG_BELTS), and
; everything painted again, so a new ink shows at once. With power-ups,
; the belts' double shot too (CFG_BELTS: levels 5 to 8 and 13 on): it
; points double_live (torpedo.asm) at its own first byte, LD A,(nn),
; which is never 0, instead of double_on, so a running torpedo always
; may hand over to the second slot. A bubble meanwhile changes nothing
; but its cell on row 1. Corrupts: AF, DE, HL
; (Not the soak: in the gap below the stack's room, TRIGON_PB, main.asm,
; as the cold block is full.)
    IFDEF TRIGON_PB
        GAPBUF
    ENDIF
tp_belt_level:
        ld a,(level_n)
        cp CFG_ENDING_LEVEL + 1
        jr c,.blvl
        ld a,CFG_ENDING_LEVEL
.blvl:  ld e,a
        ld d,0
        ld hl,tp_belts - 1
        add hl,de
        ld a,(hl)
        ld (tp_belt),a
    IFDEF POWERUPS
    IFNDEF MEAS_DOUBLE
        ld a,e
        dec a                   ; 4 to 7 and 12 to 19: bit 2 or bit 4
        and %00010100
        ld hl,double_on         ; the bubble's alone
        jr z,.dbl
        ld hl,double_live       ; the belt's: always
.dbl:   ld (double_live + 1),hl
        ASSERT ({double_live} & $FF) == $3A && {double_live + 1} == double_on, "double_live is not LD A,(double_on)"
    ENDIF
    ENDIF
        ld a,1
        ld (tp_force),a
        ret
    IFDEF TRIGON_PB
        GAP_COLD
    ENDIF

    IFDEF POWERUPS
;------------------------------------------------------------------------------
; tp_banner_end - banner_tick, as the "LEVEL n" banner comes down: the
; speed's jumps back (rate_apply: a death meanwhile keeps its freeze;
; with nothing frozen it changes nothing), then a new belt's "+BELT".
; Corrupts: AF, B, DE, HL
;------------------------------------------------------------------------------
tp_banner_end:
        ld a,(game_rate)
        call rate_apply
        jp tp_belt_due

;------------------------------------------------------------------------------
; tp_pop_unpaint - the "BELT" cells back to the water, those still in its
; colour, then forgotten. In the cold block: it runs only when a
; burst or a pop-up starts or ends. Keeps every register: boom_arm calls
; it with the burst's place in HL and A (0.8.0 lost them, and every burst
; went to the top left corner).
;------------------------------------------------------------------------------
tp_pop_unpaint:
        push af
        push hl
        ld hl,(tp_pcell)
        ld a,h
        or a
        jr z,tpu_out
        ld a,(tp_pcol)
        cp (hl)
        jr nz,tpu_next
        ld (hl),WATER_ATTR
tpu_next:
        inc l
        cp (hl)
        jr nz,tpu_done
        ld (hl),WATER_ATTR
tpu_done:
        xor a
        ld (tp_pcell + 1),a
tpu_out:
        pop hl
        pop af
        ret
    ENDIF
        HOT

; The belts, a byte a level: in the hot code, where Trigon has room.
tp_belts:
        CFG_BELTS
        ASSERT $ - tp_belts == CFG_ENDING_LEVEL, "CFG_BELTS: one belt a level"

    IFDEF POWERUPS
; tp_belt_pop - level_up: a new belt (white never is) is noted, and
; tp_belt_due pops up "BELT" in its colour when the banner comes down,
; so the banner never hides it. Corrupts: AF, DE, HL
tp_belt_pop:
        ld a,(level_n)
        cp CFG_ENDING_LEVEL + 1
        ret nc
        ld e,a
        ld d,0
        ld hl,tp_belts - 2      ; the last level's belt
        add hl,de
        ld a,(hl)
        inc hl
        cp (hl)
        ret z                   ; the same belt
        ld a,(hl)
        ld (tp_bdue),a          ; 0 (white): nothing to show
        ret

; tp_belt_due - banner_tick, as the banner comes down: a belt noted by
; tp_belt_pop pops up "BELT" beside the diver, in the "+20" box. A burst
; coming or up shows it when it ends; a "+20" up is cut short and
; "BELT" takes its place (pop_step, pop_show). Its clock and clean-up
; are the "+20"'s. Corrupts: AF, B, DE, HL
tp_belt_due:
        ld hl,tp_bdue
        ld a,(hl)
        or a
        ret z
        ld (hl),0
        ld (tp_pbelt),a         ; not 0: pop_show shows "BELT"
        ld (pop_pts),a          ; not 0: something to show
        ld hl,(boom_hook + 1)
        ld de,pop_step
        or a
        sbc hl,de
        jr nz,tbp_new
        ld hl,(frame_count)     ; a "+20" up: down at the next step
        ld (pop_until),hl
        ret
tbp_new:
        ld a,(diver_x)
        add a,24                ; just right of him
        ld l,a
        ld h,0
        ld a,(diver_y)
        jp pop_here
    ENDIF

        MACRO TP_DATA
    IFDEF POWERUPS
;------------------------------------------------------------------------------
; tp_level_new - level_up, after the banner: nothing moves while it is up
; (the death's freeze: each step only draws, at 50, with the border,
; sound, bursts and pop-ups going on; tp_banner_end thaws it), and a new
; belt is noted. Corrupts: AF, DE, HL
;------------------------------------------------------------------------------
tp_level_new:
        call death_freeze
        ld hl,tp_frozen         ; no death_step: only the drawing
        ld (step_jp_move+1),hl
        jp tp_belt_pop

; The frozen step's moves: none. At 25 a kill that ends a level comes in
; idle_tick's moves, which put step_ticks back to 2 after it: here it is
; 1 again, so the next idle frame never runs and nothing moves under the
; banner (0.9.01 and before went on moving).
tp_frozen:
        ld a,1
        ld (step_ticks),a
        jp step_moved

;------------------------------------------------------------------------------
; tp_pop_word - pop_show, with tp_pbelt set: "+BELT" in place of the
; points, three characters right of the diver (a burst's box is moved
; there, and photographed again: nothing is drawn in it yet), and its two
; cells in the belt's colour (tp_pop_unpaint gives them back). Five 3x5
; glyphs need 19 pixels and the box is 16, so "+BELT" is one picture,
; its E and L two pixels wide (tp_belt_bits). Corrupts: AF, BC, DE, HL
;------------------------------------------------------------------------------
tp_pop_word:
        ld a,(diver_x)
        add a,48 + 4            ; three characters right of him, the nearest byte
        jr c,tpw_edge
        rrca
        rrca
        rrca
        and 31
        cp 31
        jr c,tpw_col
tpw_edge:
        ld a,30
tpw_col:
        ld (boom_col),a
        ld a,(diver_y)
        add a,4
        and $F8                 ; a character row's top
        ld (boom_y),a
        call boom_photo
        ld hl,(boom_addr)       ; a character row's top: its attributes
        push hl
        ld a,h
        rrca
        rrca
        rrca
        and 3
        or high ATTRS
        ld h,a
        ld (tp_pcell),hl
        ld a,(tp_pbelt)
        ld (tp_pcol),a
        ld (hl),a
        inc l
        ld (hl),a
        xor a
        ld (tp_pbelt),a
        pop hl
        ld a,h
        add a,POP_ROW
        ld h,a
        ld de,tp_belt_bits
        ld b,5
tpw_row:
        ld a,(de)
        ld (hl),a
        inc de
        inc l
        ld a,(de)
        ld (hl),a
        inc de
        dec l
        inc h
        djnz tpw_row
        jp pop_clock
; "+BELT", 16 x 5.
tp_belt_bits:
        db %00001100,%11010111
        db %01001010,%10010010
        db %11101100,%11010010
        db %01001010,%10010010
        db %00001100,%11011010

    ENDIF
;------------------------------------------------------------------------------
; tp_banner_heal - banner_tick, each step the "LEVEL n" banner is up: every
; 16 television frames, its blocks painted again. The bomb's colours and
; the fish's flash write cells under it, and leave holes as they pass;
; this fills them within a third of a second. banner_paint also has the
; bomb paint its own cells again, so one still on the banner keeps them.
; About 25 scanlines, then. Corrupts: AF, BC, DE, HL
;------------------------------------------------------------------------------
tp_banner_heal:
        ld a,(frame_count)
        and 15
        ret nz
        ld a,(banner_ink)
        jp banner_paint

; The missile's cells (as the fish's, above).
tp_msl_water:
        ld a,WATER_ATTR
        jr tp_msl_box
tp_msl_paint:
        ld a,(tp_msl_on)        ; its colour (trigon_paint, .msl)
tp_msl_box:
        ld hl,(tp_msl_at)
        ld bc,(tp_msl_size)
        jp tp_box
tp_msl_new:
        ld a,(tp_new_mon)
        ld (tp_msl_on),a
        or a
        ret z
        ld hl,(tp_new_mat)
        ld (tp_msl_at),hl
        ld hl,(tp_new_msize)
        ld (tp_msl_size),hl
        jr tp_msl_paint

    IFDEF POWERUPS
; The slot's colours by kind: the missile's, then the power-ups' (the
; bubble's 0: unpainted). trigon_paint reads it within one page.
tp_kinds:       db CFG_MISSILE_INK, CFG_HEART_INK | SEA, 0, CFG_FALL_SUCTION_INK | SEA, CFG_FALL_SHOVE_INK | SEA, CFG_FALL_NUKE_INK | SEA
        ASSERT MSL_KIND_MISSILE == 0 && MSL_KIND_HEART == 1 && MSL_KIND_DOUBLE == 2 && MSL_KIND_SUCTION == 3 && MSL_KIND_SHOVE == 4 && MSL_KIND_NUKE == 5, "tp_kinds is in kind order"
        ASSERT high tp_kinds == high (tp_kinds + 5), "tp_kinds crosses a page"
        ASSERT CFG_MISSILE_INK != 0
        ; trigon_paint tells a new power-up by its colour: no missile's.
        ASSERT CFG_MISSILE_INK != CFG_HEART_INK | SEA && CFG_MISSILE_INK != CFG_FALL_SUCTION_INK | SEA
        ASSERT CFG_MISSILE_INK != CFG_FALL_SHOVE_INK | SEA && CFG_MISSILE_INK != CFG_FALL_NUKE_INK | SEA
        ASSERT CFG_POWER_SPEED <= 256, "power_sink: a pixel a 1/50 second at most"
      IF CFG_HELD_INK
; tp_held - lives_draw: A = the carried bomb's kind (0 = none): its cell
; on row 1 in its colour, or the water's. Keeps A. Corrupts: F, HL
tp_held:
        push af
        or a
        jr z,tp_held_none       ; none (tp_kinds' 0 is the missile)
        add a,low tp_kinds
        ld l,a
        ld h,high tp_kinds
        ld a,(hl)
        jr tp_held_set
tp_held_none:
        ld a,WATER_ATTR
tp_held_set:
        ld (ATTRS + LIVES_ROW * 32 + LIVES_COL - 4),a
        pop af
        ret
      ENDIF
    ENDIF

;------------------------------------------------------------------------------
; The diver's belt (CFG_BELTS): from the level whose belt is not white,
; his cells are painted its ink, as the fish's are its own. White is the
; sea's own ink, so a white belt paints nothing. His box is 3 or 4
; columns (by his x) and 2 or 3 rows (by his y), kept off the seabed's
; rows, and not painted up by the score's. tp_diver works out this
; step's box and, if it is not last step's (or E's bit 2 says paint
; everything), gives last step's cells back to the water (tp_d_water)
; and paints this step's (tp_d_new): his own box only, as he moves far
; more often than the fish or the missile changes a cell, and they only
; share his cells when they are killing him.
; Corrupt: AF, BC, HL (and tp_box's)
;------------------------------------------------------------------------------
tp_diver:
        xor a
        ld (tp_new_don),a
        ld a,(tp_belt)
        or a
        jr z,.dcmp              ; white: nothing to paint
        ld a,(diver_y)
        ld c,a
        rrca
        rrca
        rrca
        and 31
        ld h,a                  ; his top row
        ld a,c
        and 7
        cp 2                    ; 15 rows: 2 cell rows from a row's top 2
        ld b,2
        jr c,.drows
        inc b
.drows: ld a,h
        cp 2
        jr c,.dcmp              ; up by the score's rows: not painted there
        ld a,BACK_ROW
        sub h                   ; rows down to the seabed's
        jr c,.dcmp
        jr z,.dcmp
        cp b
        jr nc,.dfit
        ld b,a
.dfit:  ld a,(diver_x)
        ld l,a
        and 6                   ; drawn at even x
        ld c,3
        jr z,.dcols
        inc c
.dcols: ld a,l
        rrca
        rrca
        rrca
        and 31
        ld l,a
        ld a,32
        sub l                   ; to the right edge
        cp c
        jr nc,.dok
        ld c,a
.dok:   ld (tp_new_dat),hl
        ld (tp_new_dsize),bc
        ld a,1
        ld (tp_new_don),a
        ; This step's record against last step's, 5 bytes each. Off, the
        ; box is not written, so it stays as last painted (bss: 0 at first).
.dcmp:  push de
        bit 2,e
        jr nz,.ddiff            ; everything painted again
        ld hl,tp_new_don
        ld de,tp_d_on
        ld b,5
.dc:    ld a,(de)
        cp (hl)
        inc hl
        inc de
        jr nz,.ddiff
        djnz .dc
        pop de
        ret
.ddiff: call tp_d_water
        call tp_d_new
        pop de
        ret
        ASSERT tp_d_at == tp_d_on + 1 && tp_d_size == tp_d_on + 3 && tp_new_dat == tp_new_don + 1 && tp_new_dsize == tp_new_don + 3

tp_d_water:
        ld a,(tp_d_on)
        or a
        ret z
        ld a,WATER_ATTR
        jr tp_d_box
tp_d_new:
        ld a,(tp_new_don)
        ld (tp_d_on),a
        or a
        ret z
        ld hl,(tp_new_dat)
        ld (tp_d_at),hl
        ld hl,(tp_new_dsize)
        ld (tp_d_size),hl
        ld a,(tp_belt)
tp_d_box:
        ld hl,(tp_d_at)
        ld bc,(tp_d_size)
        jp tp_box


; A box of cells in one colour: H = top row, L = left column, B = rows,
; C = columns, A = the colour. The bomb's painted cells (wheel_pc0-pc1,
; wheel_pr0-pr1, while wheel_attr_n is set) are left alone: the bomb's
; colour wins over the fish's, and giving the water back must not take
; it (the bomb puts water back itself as it leaves a cell, and would not
; paint a cell again that it still holds). Only when the two boxes
; overlap is it done cell by cell. Corrupts: AF, B, DE, HL
tp_box: ld e,a
        ld a,(wheel_attr_n)
        or a
        jr z,.box2
        ld a,(wheel_pr1)
        cp h
        jr c,.box2              ; the bomb's box ends above this one
        ld a,h
        add a,b
        ld d,a                  ; one past this box's last row
        ld a,(wheel_pr0)
        cp d
        jr nc,.box2             ; it starts below
        ld a,(wheel_pc1)
        cp l
        jr c,.box2              ; it ends to the left
        ld a,l
        add a,c
        ld d,a
        ld a,(wheel_pc0)
        cp d
        jr c,tp_cells           ; they overlap
.box2:
    IFDEF TWO_BOMBS
        ld a,(b2.wheel_attr_n)  ; and the second bomb's
        or a
        jr z,.all
        ld a,(b2.wheel_pr1)
        cp h
        jr c,.all
        ld a,h
        add a,b
        ld d,a
        ld a,(b2.wheel_pr0)
        cp d
        jr nc,.all
        ld a,(b2.wheel_pc1)
        cp l
        jr c,.all
        ld a,l
        add a,c
        ld d,a
        ld a,(b2.wheel_pc0)
        cp d
        jr c,tp_cells
    ENDIF
.all:   ld a,h
        rrca
        rrca
        rrca
        ld h,a
        and $E0
        or l
        ld l,a
        ld a,h
        and 3
        or high ATTRS
        ld h,a                  ; HL = the top left cell
        ld a,e
.row:   push hl
        ld d,c
.col:   ld (hl),a
        inc l
        dec d
        jr nz,.col
        pop hl
        ld de,32
        add hl,de
        djnz .row
        ret

; tp_box's cell by cell: H = row, L = column, B rows, C columns, E = the
; colour; a cell inside a bomb's box is passed over.
tp_cells:
.crow:   push bc
        push hl
.ccell:  ld a,(wheel_attr_n)
        or a
        jr z,.ccell2
        ld a,(wheel_pr0)
        ld d,a
        ld a,h
        cp d
        jr c,.ccell2             ; above the bomb's box
        ld a,(wheel_pr1)
        cp h
        jr c,.ccell2             ; below it
        ld a,(wheel_pc0)
        ld d,a
        ld a,l
        cp d
        jr c,.ccell2             ; left of it
        ld a,(wheel_pc1)
        cp l
        jr nc,.cnext             ; inside: the bomb's
.ccell2:
    IFDEF TWO_BOMBS
        ld a,(b2.wheel_attr_n)
        or a
        jr z,.cput
        ld a,(b2.wheel_pr0)
        ld d,a
        ld a,h
        cp d
        jr c,.cput
        ld a,(b2.wheel_pr1)
        cp h
        jr c,.cput
        ld a,(b2.wheel_pc0)
        ld d,a
        ld a,l
        cp d
        jr c,.cput
        ld a,(b2.wheel_pc1)
        cp l
        jr nc,.cnext             ; inside: the second bomb's
    ENDIF
.cput:   push hl
        ld a,h
        rrca
        rrca
        rrca
        ld d,a
        and $E0
        or l
        ld l,a
        ld a,d
        and 3
        or high ATTRS
        ld h,a
        ld (hl),e
        pop hl
.cnext:  inc l
        dec c
        jr nz,.ccell
        pop hl
        pop bc
        inc h
        djnz .crow
        ret
        ENDM

tp_real:        dw fish_draw_fast       ; the fish's own draw (FISH_DRAW_TO)
tp_force:       db 1                    ; paint on the next step whatever
; The records of what is painted now and what this step wants
; (tp_fish_on to tp_new_msize) are run-time buffers (bss.asm).
        ASSERT MISSILE_HEIGHT == 8 && MISSILE_WIDTH <= 8
        ASSERT FISH_MAX_X / 8 + 3 <= 32, "the fish's three columns would run off the screen"
        ASSERT FISH_HEIGHT == 9, "a 9-row fish covers two rows of cells"

;------------------------------------------------------------------------------
; Trigon's tables and once-in-a-while code, in the hot code. They were
; in the data and cold blocks while a byte of hot code cost the tape
; two; since the tape check counts the code once (tape.asm, WHERE), the
; hot code has the room, and the data and cold blocks keep theirs for
; what only fits there. All only read, or run once a level or less.
;------------------------------------------------------------------------------
; The levels (config.asm, CFG_LEVELS; score.asm reads them).
level_tab:
        CFG_LEVELS
level_end:
LEVEL_COUNT_ROWS equ level_rows

; The level codes and the key map (codes.asm), and the end of the game
; (TRIGON_END): read on the menu, or run once, so (but in the soak) in
; the printer buffer (TRIGON_PB, main.asm).
    IFDEF TRIGON_PB
        COLD
        PBUF
    ENDIF
        LEVEL_CODES
        INCLUDE "ending.asm"
    IFDEF TRIGON_PB
        PB_COLD
        HOT
    ENDIF
