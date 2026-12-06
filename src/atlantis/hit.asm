;==============================================================================
; hit.asm - the wheel bomb against the diver, and the lives
;
; Once per step, after everything has moved, the bomb's box is tested
; against the diver's. A hit costs a life, the bomb is taken away the
; same way it leaves through the left edge, and the border flashes red.
; The game then stops while he dies (death.asm), and the life is taken
; at the end of that. The last life sends the game back to the menu,
; which says GAME OVER.
;
; There is no time without hits after one. The bomb is gone at once, the
; next waits WHEEL_GAP and then starts off the right edge, and the
; diver cannot swim past CFG_DIVER_MAX_X. So the next bomb is at least
; two seconds away, and one overlap cannot cost two lives.
;
; The boxes are smaller than the pictures. The diver's leaves out the
; tips of his flippers (three pixels at either side, so it is the same
; box whichever way he faces), the top row (only the top of the helmet)
; and the bottom row. The bomb's leaves out two pixels of rim all round.
; A corner that only grazes the flippers or the rim does not count.
;
; Cost: at most about 210 T-states on a step with a bomb in flight,
; the call included. Under one scanline (224). Nothing at all while the bomb is between flights.
;
; The soak does not call hit_check. Its script steers the diver through
; the bomb on purpose (reason 9 wants to see them cross), and a hit
; would take the bomb away before the frames the soak checks it on.
;==============================================================================

; The counted pixels of each picture, from its own top-left corner,
; inclusive.
HIT_DIVER_L     equ 3
HIT_DIVER_R     equ DIVER_WIDTH - 1 - 3
HIT_DIVER_T     equ 1
HIT_DIVER_B     equ DIVER_HEIGHT - 2
HIT_WHEEL_L     equ 2
HIT_WHEEL_R     equ WHEEL_WIDTH - 1 - 2
HIT_WHEEL_T     equ 2
HIT_WHEEL_B     equ WHEEL_HEIGHT - 1 - 2

; The boxes overlap when the bomb's x minus the diver's x is between
; HIT_X_LO and HIT_X_LO + HIT_X_SPAN - 1. Adding -HIT_X_LO turns that
; into one unsigned compare. The same for y.
HIT_X_LO        equ HIT_DIVER_L - HIT_WHEEL_R
HIT_X_SPAN      equ HIT_DIVER_R - HIT_WHEEL_L - HIT_X_LO + 1
HIT_Y_LO        equ HIT_DIVER_T - HIT_WHEEL_B
HIT_Y_SPAN      equ HIT_DIVER_B - HIT_WHEEL_T - HIT_Y_LO + 1

lives:          db CFG_LIVES
diver_touch:    db 0            ; 1 = the terrain clamp stopped him on the black
hit_flash:      db 0            ; steps of red border left; 0 = the heartbeat

; The hearts sit at the right-hand end of row 1, one cell each. Row 0 is
; the stat line's, and that line rewrites its digits under the sprites;
; row 1 only changes on a hit, so the sprites can photograph it like
; water. Lost lives go from the right.
LIVES_ROW       equ 1
; A heart power-up can bring him up to CFG_LIVES_MAX, so with power-ups
; there are that many cells. The soak has none, and keeps CFG_LIVES.
    IFDEF POWERUPS
LIVES_CELLS     equ CFG_LIVES_MAX
    ELSE
LIVES_CELLS     equ CFG_LIVES
    ENDIF
LIVES_COL       equ 32 - LIVES_CELLS
LIVES_SCREEN    equ SCREEN + LIVES_ROW * 32 + LIVES_COL

;------------------------------------------------------------------------------
; hit_check - the bomb against the diver
; Out: carry set if the diver was hit. The caller stops the step and
;      starts the death (death_hit, death_begin). The other hit
;      routines (ground_hit, fish_hit, missile_hit) say the same.
; Corrupts: AF, BC, DE, HL
;------------------------------------------------------------------------------
    IFDEF TWO_BOMBS
HIT_NO_BOMB     equ tb_hit_none ; Trigon: the second bomb, then the fish
HIT_MISSED      equ tb_hit_miss
    ELSE
HIT_NO_BOMB     equ fish_hit
HIT_MISSED      equ fish_cheap
    ENDIF
hit_check:
        ld a,(wheel_phase)
        or a
        jp z,HIT_NO_BOMB        ; no bomb: the fish, on this cheap frame

        ; x is 16 bits: the bomb can hang off either edge.
        ld hl,(wheel_x)
        ld a,(diver_x)
        ld e,a
        ld d,0
        or a
        sbc hl,de               ; bomb x - diver x
        ld de,-HIT_X_LO
        add hl,de
        ld a,h
        or a
        jp nz,HIT_MISSED        ; missed the bomb; the fish is still fair game
        ld a,l
        cp HIT_X_SPAN
        jp nc,HIT_MISSED

        ; y is 8 bits. Both are 0..191, so a difference that wraps is
        ; 73 or more after the add, never inside the span.
        ld a,(diver_y)
        ld b,a
        ld a,(wheel_y)
        sub b
        add a,-HIT_Y_LO
        cp HIT_Y_SPAN
        jp nc,HIT_MISSED

        call wheel_remove
        call boom_at_bomb
        call fish_aside         ; a fish in the same place goes too
        jp diver_hurt

;------------------------------------------------------------------------------
; ground_hit - he sank onto the black ground (or a rock or a silo top)
; clamp_to_terrain sets diver_touch when it has to hold him up. That is
; a hit, the same as a bomb. When he comes back he also goes back up to
; the depth a game starts at (death_lift): still holding Down at the
; bottom, he would touch again on the next step and lose every life in
; three steps.
; main_loop calls this only when diver_touch is set.
; Out: carry set (a hit).
; Corrupts: AF
;------------------------------------------------------------------------------
ground_hit:
        ld a,1
        ld (death_lift),a
        ; fall through

; One column in from the left edge. DIVER_MIN_X is 0.
DIVER_HIT_X     equ DIVER_MIN_X + 8
DIVER_START_Y   equ 110             ; game_reset puts him here too

; Every hit ends here. The step stops at the first one, so a bomb and
; the ground together cost one life. death_begin does the rest.
; Out: carry set (a hit). Corrupts: AF
diver_hurt:
    IFDEF INV_PILL
        jp inv_hurt             ; the pill first (invincible.asm): it comes back to .hurt
.hurt:
    ELSE
        xor a
        ld (diver_touch),a
    ENDIF
    IFDEF TRIGON
    IFDEF POWERUPS
    IF CFG_GOD_MODE
        ld a,(cheat_on)
        or a
        ret nz                  ; Trigon, the testers' switch: no hit (carry clear)
    ENDIF
    ENDIF
    ENDIF
        ld a,CFG_HIT_FLASH
        ld (hit_flash),a
        scf
        ret

;------------------------------------------------------------------------------
; lives_draw - the hearts on row 1, one for each life left
; hud_draw calls this only when HUD_HEARTS is set, straight after the
; restores and before any sprite photographs the screen. Every sprite is
; off the screen then, so no photograph holds the old hearts, and the
; next restore cannot paint one back.
; It runs at the start of a game and once a hit: about 4 scanlines,
; on a step whose bomb has just been taken away.
; Corrupts: AF, BC, DE, HL
;------------------------------------------------------------------------------
lives_draw:
        ld hl,hud_dirty
        res HUD_HEARTS,(hl)
        ld a,(lives)
        ld c,a                  ; hearts still to draw
        ld hl,LIVES_SCREEN
        ld b,LIVES_CELLS
.cell:  push bc
        push hl
        ld de,lives_heart
        ld a,c
        or a
        jr nz,.glyph
        ld de,udg_water         ; eight zero bytes: water
.glyph: ld b,8
.line:  ld a,(de)
        ld (hl),a
        inc de
        inc h                   ; next pixel line of the cell
        djnz .line
        pop hl
        pop bc
        inc l
        ld a,c
        or a
        jr z,.next
        dec c
.next:  djnz .cell
    IFDEF POWERUPS
    IFDEF LANCEGUN
        call lance_cell_draw    ; Trigon: the Lance's gauge (lance.asm)
    ENDIF
    IF CFG_LIVES_INK != WHITE
        ; The hearts' cells in their ink, each time: anything that
        ; repainted row 1's colours is put right here. A lost life is
        ; a blank cell, which shows only its blue paper.
        ld hl,ATTRS + LIVES_ROW * 32 + LIVES_COL
        ld b,LIVES_CELLS
.ink:   ld (hl),CFG_LIVES_INK | SEA
        inc l
        djnz .ink
    ENDIF
        ; The double shot's bubble, a cell of water away from the hearts,
        ; while it lasts, and the special bomb he carries two cells left
        ; of that; water when not. A cell is udg_water + 8 * its kind.
        ld a,(double_on)        ; 1: kind 2, the bubble
        add a,a
        ld hl,LIVES_SCREEN - 2
        call hud_cell
        ld a,(sp_held)          ; 0, or a special bomb's kind
    IF CFG_HELD_INK
    IFDEF TRIGON
        call tp_held            ; its cell in its colour (theme.asm, TP_DATA)
    ELSE
        call ink_held           ; its cell in its colour (missile.asm)
    ENDIF
    ENDIF
        ld hl,LIVES_SCREEN - 4
        ; fall through
; A = a power-up's kind (0 = water), HL = its cell on row 1.
; Corrupts: AF, B, DE, H
hud_cell:
        add a,a
        add a,a
        add a,a
        add a,udg_water & $FF
        ld e,a
        ld d,udg_water >> 8
        ld b,8
.line:  ld a,(de)
        ld (hl),a
        inc de
        inc h
        djnz .line
        ASSERT LIVES_COL - 2 >= HUD_LEN, "the double shot's bubble would cover the score line"
    ENDIF
        ret
