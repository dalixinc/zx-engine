;==============================================================================
; invincible.asm - the invincibility pill (Atlantis only: INV_PILL)
;
; A sixth power-up, after the nuke (MSL_KIND_INV), from CFG_INV_LEVEL with
; its share CFG_INV_ODDS of the roll (power_tab). It sinks in the
; missile's slot like the others, in CFG_FALL_INV_INK (ink_tab). Taken,
; nothing hurts the diver for CFG_INV_TIME seconds: diver_hurt asks
; inv_hurt first, which says "no hit" while it lasts, so the bomb, the
; fish and the missile pass through him (and stay, and score nothing),
; and the black ground only holds him up. Another pill starts the time
; again.
;
; HOW IT SHOWS: the border. Atlantis's border is the level's colour,
; written into main_loop's heartbeat (step_skip.beat + 1, by
; level_style). The pill writes CFG_INV_BORDER there instead, every
; 1/50 second it lasts, and for the last CFG_INV_WARN it blinks between
; that and the level's colour, four frames each. At the end the level's
; colour goes back and the double shot's falling jingle plays. A hit's
; red flash and the special bombs' flashes still win, as before. The
; diver himself is drawn as ever: no flashing.
;
; ITS CLOCK: inv_left counts 1/50 seconds down in inv_tick, which main_loop's
; two missile_update calls go through while it lasts (msl_calls_set, here
; now: the special bombs' sp_tick first, then the pill, then the double
; shot's double_tick; each chains on to the next). Moves are not run under
; a level's banner (freeze.asm) or in the quake (it blocks), so its time
; stands still there with no pushing; also while a special bomb moves
; things (sp_tick goes straight to the double shot or the missile), at
; most CFG_SPECIAL_TIME.
;
; WHERE IT LIVES: all in the data block (INV_CODE, expanded by main.asm),
; with its picture: the UDG area, where the other kinds' cells are, is
; full, and a pill is never carried, so it needs no cell on row 1.
; power_build (cold) ends by jumping to inv_build for its sinking
; picture. Elsewhere only jumps: diver_hurt's first instruction,
; power_take's last test (inv_take_if), and special_reset clears inv_on.
;==============================================================================

INV_ATTR        equ CFG_FALL_INV_INK | SEA
        ASSERT INV_ATTR != WATER_ATTR, "the pill's ink is the water's (white)"
        ASSERT CFG_INV_TIME >= 1 && CFG_INV_TIME * 50 <= 65535, "CFG_INV_TIME: seconds, 1 to 1310"
        ASSERT CFG_INV_WARN >= 1 && CFG_INV_WARN <= 255 && CFG_INV_WARN < CFG_INV_TIME * 50, "CFG_INV_WARN: 1/50 seconds, under 256 and the pill's time"
        ASSERT CFG_INV_BORDER >= 0 && CFG_INV_BORDER <= 7

        MACRO INV_CODE

;------------------------------------------------------------------------------
; inv_hurt - diver_hurt's start: every hit asks here first. While a pill
; lasts, no hit (and ground_hit's lift after a death is not needed);
; otherwise on to the hit, as before.
; Out: carry set (a hit) or clear. Corrupts: AF
;------------------------------------------------------------------------------
inv_hurt:
        xor a
        ld (diver_touch),a
        ld a,(inv_on)
        or a
        jp z,diver_hurt.hurt    ; no pill: a hit
        xor a
        ld (death_lift),a
        ret                     ; carry clear (XOR): no hit

;------------------------------------------------------------------------------
; inv_take_if - power_take, a kind past the bubble: A = the kind less
; MSL_KIND_DOUBLE. The pill: it starts (or starts again); else a special
; bomb, as before. Corrupts: AF, BC, DE, HL
;------------------------------------------------------------------------------
inv_take_if:
    IFDEF OX_SUPPLY
        cp MSL_KIND_TANK - MSL_KIND_DOUBLE
        jp z,ox_take            ; an oxygen tank (oxygen.asm)
    ENDIF
        cp MSL_KIND_INV - MSL_KIND_DOUBLE
        jp nz,special_take
        ld a,1
        ld (inv_on),a
        ld hl,CFG_INV_TIME * 50
        ld (inv_left),hl
        ld a,CFG_INV_BORDER
        ld (step_skip.beat + 1),a ; the border, from this step
        call msl_calls_set      ; its clock
        jp power_done           ; gone, with the power-up's jingle

;------------------------------------------------------------------------------
; inv_tick - main_loop's missile_update calls while a pill lasts, once a
; 1/50 second: its time, the border, then the double shot's clock or the
; missile. Corrupts: AF, BC, DE, HL (as missile_update)
;------------------------------------------------------------------------------
inv_tick:
        ld hl,(inv_left)
        dec hl
        ld (inv_left),hl
        ld a,h
        or l
        jr z,inv_end
        ld a,h
        or a
        ld a,CFG_INV_BORDER
        jr nz,inv_border        ; plenty left
        ld a,l
        cp CFG_INV_WARN
        ld a,CFG_INV_BORDER
        jr nc,inv_border
        bit 2,l                 ; the last moments: four frames each
        jr z,inv_border
        ld a,(level_border)
        and 7
inv_border:
        ld (step_skip.beat + 1),a ; the heartbeat's LD A,colour (level_style)
inv_chain:
        ld a,(double_on)
        or a
        jp nz,double_tick
        jp missile_update
inv_end:                        ; A = 0
        ld (inv_on),a
        ld a,(level_border)
        and 7
        ld (step_skip.beat + 1),a ; the level's border again
        call msl_calls_set      ; the calls without the pill
    IFNDEF NO_SOUND
        ld hl,snd_tune_down
        call snd_tune_start     ; the double shot's falling jingle
    ENDIF
        jr inv_chain

;------------------------------------------------------------------------------
; msl_calls_set - main_loop's two missile_update calls (.msl_uc1, .msl_uc2)
; to sp_tick while a bomb moves things, else to inv_tick while a pill
; lasts, else to double_tick while the double shot lasts, else to
; missile_update itself. (special.asm's, cold, without the pill.)
; Corrupts: AF, HL
;------------------------------------------------------------------------------
msl_calls_set:
        ld hl,sp_tick
        ld a,(sp_left)
        or a
        jr nz,inv_set
        ld hl,inv_tick
        ld a,(inv_on)
        or a
        jr nz,inv_set
        ld hl,double_tick
        ld a,(double_on)
        or a
        jr nz,inv_set
        ld hl,missile_update
inv_set:
    IFDEF OX_SUPPLY
        ; Through a game the oxygen comes first, then the rest (oxygen.asm).
      IFDEF AUTOPLAY
        ld a,(demo_on)
        or a
        jr nz,inv_calls         ; the attract demo: no oxygen
      ENDIF
        ld (ox_next + 1),hl
        ld hl,ox_tick
inv_calls:
    ENDIF
        ld (fish_mv.msl_uc1 + 1),hl
        ld (fish_mv2.msl_uc2 + 1),hl
        ret

;------------------------------------------------------------------------------
; inv_build - power_build's end: the pill's sinking picture after the
; other kinds', mask then ink a row, as theirs.
; In: DE = its place in POWER_PICS. Corrupts: AF, B, DE, HL
;------------------------------------------------------------------------------
inv_build:
        ld hl,inv_glyph
    IFDEF OX_SUPPLY
        ld b,16                 ; and the oxygen tank's, after it
    ELSE
        ld b,8
    ENDIF
inv_brow:
        ld a,(hl)
        inc hl
        cpl
        ld (de),a
        inc de
        cpl
        ld (de),a
        inc de
        djnz inv_brow
        ret

; The pill: a capsule, half hollow. Ink only, as row 1's cells.
inv_glyph:
        db %00000000  ; ........
        db %00000000  ; ........
        db %01111110  ; .######.
        db %10001111  ; #...####
        db %10001111  ; #...####
        db %10001111  ; #...####
        db %01111110  ; .######.
        db %00000000  ; ........
    IFDEF OX_SUPPLY
; The oxygen tank (oxygen.asm): a diver's cylinder, its valve on top.
        db %00011000  ; ...##...
        db %00111100  ; ..####..
        db %01111110  ; .######.
        db %01011110  ; .#.####.
        db %01011110  ; .#.####.
        db %01011110  ; .#.####.
        db %01111110  ; .######.
        db %00111100  ; ..####..
    ENDIF

        ASSERT ({step_skip.beat} & $FF) == $2A, "the heartbeat does not start LD HL,(nn): level_style's fixed border goes over it"

        ENDM
