;==============================================================================
; main.asm - ATLANTIS
;
; The game. Engine Demo 1 (src/main.asm, tag engine-demo-1) is the same
; engine with the old two-strip seabed; this file is the Atlantis seabed,
; the frame loop, and the stat overlay. Shared code is included from src/.
;
; The tape opens on the start screen (menu.asm). Play has no words on it.
; Distances are per 1/50 second. At 25 frames a second the loop waits for
; a second interrupt and every distance is applied twice, so a minute of
; swimming covers the same water. The pictures and the tables live at
; DATA_START ($C400), above the instructions. Code that only runs on the
; menu or at start-up is in a cold block at $6000 (COLD, below).
;
; Assemble with -DTIMING_BARS for build/atlantis-timing.sna. The border is
; a clock for that build:
;   white    restore, wipe the overlay if a sprite is on row 0, draw
;            sprites that are still above the seabed (fish, wheel bomb,
;            and the diver while he is up in the water)
;   cyan     copy the seabed. The full-copy frame also repaints the weed
;            colours here, before the beam reaches that row.
;   magenta  the diver, if his feet are on the seabed
;   red      rotate the ground buffer (every frame)
;   green    rotate the slow buffer. Absent on the frames it does not move.
;   yellow   stat overlay, then move the diver, the fish and the wheel bomb
;   black    this frame's work is done
; A frame with no green band is the one that shows a new sand position:
; it copies all 16 slow rows and recolours the weed. The green frame
; only repairs the sand (the silo tops moved) and then rotates the slow
; buffer for next time. See docs/SCROLLING.md.
;
; Assemble with -DSOAK for the background-restore check (not the tape).
;
; Build:  make            (build/atlantis.tap and build/atlantis.sna)
;         make demo       (build/diver.tap, Engine Demo 1, unchanged)
;==============================================================================

        DEVICE ZXSPECTRUM48

        ; fish.asm reads this. See the FISH_SWIM_Y note in that file.
        DEFINE ATLANTIS

        ; The jet's second still picture (preshift.asm, diver_jet_build).
        ; The soak's code fills the room it would take.
    IFNDEF SOAK
    IFNDEF MEASURE              ; Finale: its measurements need the room for
        DEFINE DIVER_JET        ; their code (the same size of picture: no cost)
    ENDIF
    ENDIF

        INCLUDE "../constants.asm"
        INCLUDE "layout.asm"
    IFDEF TRIGON
        ; Trigon (src/trigon/main.asm) is this game with its own numbers,
        ; art and colours: everything it changes is under IFDEF TRIGON.
        INCLUDE "config.asm"
    ELSE
        INCLUDE "config.asm"
    ENDIF

        ; The debug stat line (stats.asm) is in every test build, and
        ; left out of the tape: Symbol Shift + S does nothing there.
        ; -DSTATS puts it in the tape; -DNO_STATS takes it out of a test
        ; build, to check that build against the tape's code.
    IFNDEF NO_STATS
    IFDEF SOAK
        DEFINE STATS
    ENDIF
    IFDEF MEASURE
        DEFINE STATS
    ENDIF
    IFDEF TIMING_BARS
        DEFINE STATS
    ENDIF
    IFDEF SLACK_LINES
        DEFINE STATS
    ENDIF
    IFDEF SHOT_FRAME
        DEFINE STATS
    ENDIF
    ENDIF

        ; Two fish, the piranha and the round one (boom.asm,
        ; fish_kind_pick). The round one's shifted pictures take 1,728
        ; bytes below the jet's, and only the tape's code is short enough
        ; to leave that room: a build with the stat line (every test
        ; build) or the soak keeps the piranha alone. Both fish are 16 by
        ; 9, so the draw costs the same whichever is drawn.
        ; Finale: no fish, so no round one (TWO_FISH). The Trigon divers
        ; take the fish's place (ediver.asm); the soak, written round a
        ; fish, keeps it instead.
    IFNDEF SOAK
        DEFINE ENEMY_DIVER
        ; The computer-style letters (font.asm), in the fish's old room
        ; the divers leave free; the soak keeps its fish and the ROM's.
        DEFINE FIN_FONT
    ENDIF

        ; Power-ups (missile.asm): a heart for a life, a bubble for the
        ; double shot (two torpedoes out at once, torpedo.asm). Not in the soak, whose script counts its missiles,
        ; nor in a measurement, which holds its own cases steady.
        ; MEAS_DOUBLE measures the double shot: every shot may be a second.
    IFNDEF SOAK                 ; Finale: measurements have them too
        DEFINE POWERUPS
    ENDIF
        ; The level's progress bar on row 0 (bar.asm, Atlantis's): not the
        ; soak, whose script checks row 0 is plain water. The
        ; measurements run it.
    IFNDEF SOAK
        DEFINE PROGRESS_BAR
    ENDIF
        ; Finale: the double shot from level 2 and the Lance from level 3
        ; are given, not caught, so every build but the soak (level 1
        ; only, which has neither) has them, measurements too.
    IFNDEF SOAK
        DEFINE DOUBLE_SHOT
    ENDIF
        ; The story when 1 starts a game: only where boot goes to the menu.
    IFNDEF SOAK
    IFNDEF MEASURE
    IFNDEF TIMING_BARS
    IFNDEF SHOT_FRAME
    IFNDEF SLACK_LINES
        DEFINE TYPEWRITER
        DEFINE AUTOPLAY         ; the attract demo (demo.asm)
    IFNDEF TRIGON
        DEFINE CITY_SHOW        ; the city between Atlantis and Trigon (interlude.asm)
    ENDIF
    ENDIF
    ENDIF
    ENDIF
    ENDIF
    ENDIF
    IFDEF MEAS_DOUBLE
        DEFINE DOUBLE_SHOT
    ENDIF
    IFDEF TRIGON
    IFNDEF SOAK                 ; whose script presses 1 to start
        DEFINE CODE_GATE        ; Trigon's menu asks for its code first (gate.asm)
    ENDIF
    IFNDEF SOAK
        DEFINE LANCEGUN         ; the Lance laser, from CFG_LANCE_LEVEL (lance.asm)
    ENDIF
    IFDEF TYPEWRITER
        DEFINE TRIGON_END       ; the end: the city and the bomb drop (city.asm)
    ENDIF
    ENDIF

    IFDEF MEASURE
        IFNDEF MEAS_STATS
MEAS_STATS      equ 0
        ENDIF
        IFNDEF MEAS_RATE
MEAS_RATE       equ CFG_START_RATE
        ENDIF
        IFNDEF MEAS_WARMUP
MEAS_WARMUP     equ 40
        ENDIF
        IFNDEF MEAS_WINDOW
        ; Steps after the warmup whose spare count is kept. 512 is the
        ; same window the nop sled uses, so a rare heavy frame (the
        ; weed copy, with the bomb three bytes wide) is not missed.
        ; 64 steps can land entirely on the cheaper copies.
MEAS_WINDOW     equ 512
        ENDIF
    ENDIF

;------------------------------------------------------------------------------
; Hot and cold code
; Everything that runs while the game is played lives at $8000 and up,
; out of the RAM the ULA slows down. Code and words that only run on the
; menu, at start-up, or once in a while (a new game, game over, level 2's
; message) live at COLD_START instead, in the contended RAM from $6000.
; It is slower there, and nothing in it is timed. COLD and HOT switch
; between the two in the middle of a file, so a routine stays next to
; the code it belongs with. Each must come at a routine boundary.
;------------------------------------------------------------------------------
COLD_START      equ $6000

cold_ptr = COLD_START
hot_ptr = CODE_START

        MACRO COLD
hot_ptr = $
        ORG cold_ptr
        ENDM

        MACRO HOT
cold_ptr = $
        ORG hot_ptr
        ENDM

        ; The printer buffer ($5B00, 256 bytes; docs/MEMORY.md): cold code
        ; that runs only after start-up. It cannot come from the tape (a
        ; 128 in 128 BASIC keeps its paging code there while it loads), so
        ; its bytes sit in the scroll buffers, which are built later, and
        ; boot copies them up once IM2 is set. The packed tape brings them
        ; there too (city_go). From COLD: PBUF ... PB_COLD.
PB_RUN          equ $5B00
PB_SRC          equ SCROLL_BASE
pb_lpos = PB_RUN
        MACRO PBUF
cold_ptr = $
        ORG PB_SRC + pb_lpos - PB_RUN
        DISP pb_lpos
        ENDM

        MACRO PB_COLD
pb_lpos = $
        ENT
        ORG cold_ptr
        ENDM

        ORG CODE_START
code_start:

;------------------------------------------------------------------------------
; entry - RANDOMIZE USR 32768
;------------------------------------------------------------------------------
entry:
        di
        ld sp,STACK_TOP
        jp boot

        COLD
; The rest of the start-up, once, in the cold block.
boot:
        ld hl,BSS_START         ; the buffers the tape no longer carries
        ld de,BSS_START + 1
        ld bc,BSS_LENGTH - 1
        ld (hl),0
        ldir
        call im2_init
    IFDEF TRIGON_END
        ld hl,PB_SRC            ; the printer buffer's routines, now
        ld de,PB_RUN            ; that the ROM's paging code is not
        ld bc,PB_LEN            ; needed (PBUF, above)
        ldir
    ENDIF
        call build_row_table
        call slope_build        ; the seabed's sloped tops (scroll.asm)
        call preshift_all       ; the diver's, the fish's and the bombs' shifted pictures
    IFDEF POWERUPS
        call power_build        ; the sinking power-ups' masks (special.asm)
    ENDIF

        call rate_init

        ; A measurement build, the timing border and the spare-scanline
        ; sled start straight in the water. They would sit on the menu
        ; forever, because nothing presses key 1 for them. The tape, and
        ; the soak, open on the menu.
    IFDEF SLACK_LINES
        jp game_reset
    ELSE
    IFDEF TIMING_BARS
        jp game_reset
    ELSE
    IFDEF SHOT_FRAME
        jp game_reset
    ELSE
    IFDEF MEASURE
        jp game_reset
    ELSE
      IFDEF TYPEWRITER
        call screen_pause       ; the loading screen a little longer (story.asm)
      ENDIF
        jp enter_menu
    ENDIF
    ENDIF
    ENDIF
    ENDIF
        HOT

;------------------------------------------------------------------------------
; main_loop - one step
; At 50 frames a second that is one television frame. At 25 it is two.
; The picture frame only restores, draws and copies the seabed. The idle
; frame (idle_tick) does the step's shifts and both moves, draws
; nothing, and starts on an interrupt.
;------------------------------------------------------------------------------
; The black ground, after the bomb and the fish. Carry set: a hit.
; Not taken: carry is clear (hit_check returned no carry, and OR A
; clears it). A measurement build holds Down on the seabed on purpose,
; so there it only clears the flag.
        MACRO GROUND_CHECK
    IFDEF MEASURE
        xor a
        ld (diver_touch),a
    ELSE
        ld a,(diver_touch)
        or a
        call nz,ground_hit
    ENDIF
        ENDM

    IFDEF SLACK_LINES
        IFNDEF SLACK_WARMUP
SLACK_WARMUP    equ 0
        ENDIF
    ENDIF
main_loop:
        ; The spare-scanline count already waited for the interrupt at
        ; the end of the previous step. Clear the flag now, so this
        ; step can see whether its own work runs past the next one.
        ; The sled and the timing border keep the old wait instead:
        ; the count would swallow the interrupt those builds are timing.
    IFDEF SLACK_LINES
        call wait_frame
    ELSE
    IFDEF TIMING_BARS
        call wait_frame
    ELSE
    IFDEF SHOT_FRAME
        call wait_frame
    ELSE
        xor a
        ld (vsync_flag),a
    ENDIF
    ENDIF
    ENDIF

    IFDEF SLACK_LINES
        ; Not in the tape. Count loops against interrupts so a nop sled
        ; (below) can say how many spare scanlines the frame has.
        ; -DSLACK_WARMUP=n ignores the first n loops, which is how the
        ; "diver on the bottom" measurement skips the dive down.
        ; (SLACK_WARMUP's default is set above main_loop: a label here
        ; would start a new scope for main_loop's local labels.)
        ld hl,(slack_loops)
        inc hl
        ld (slack_loops),hl
        ; 16-bit compare against the warmup. A bare "cp low" after the
        ; high bytes match is not enough: once the high byte moves on,
        ; a low byte that happens to be small is still past the warmup.
        ; Those loops used to be left out of the count, and the
        ; interrupts they spent showed up as dropped frames.
        ld a,h
        cp SLACK_WARMUP / 256   ; immediate. Parentheses would be CP (HL).
        jr c,.slack_play        ; high byte still below
        jr nz,.slack_go         ; high byte above: warmup is over
        ld a,l
        cp SLACK_WARMUP & 255
        jr c,.slack_play
.slack_go:
        ld a,(slack_armed)
        or a
        jr nz,.slack_tick
        ld a,1
        ld (slack_armed),a      ; this return is the start of the window
        ld hl,(frame_count)
        ld (slack_base),hl
        jr .slack_play
.slack_tick:
        ld hl,(slack_measured)
        inc hl
        ld (slack_measured),hl
        ld a,h
        cp 2                    ; 512 measured loops
        jr c,.slack_play
        ld hl,(frame_count)
        ld de,(slack_base)
        or a
        sbc hl,de               ; interrupts since the window opened
        ld de,(slack_measured)
        or a
        sbc hl,de               ; 0 = one interrupt each loop, no frame dropped
        push hl
        ld a,h
        or l
        ld a,GREEN
        jr z,.slack_colour
        ld a,RED
.slack_colour:
        out (ULA_PORT),a
        ld a,WATER_ATTR
        ld (text_attr),a
        pop hl                  ; extra interrupts over the 512 loops
        ld bc,(8 << 8) | 12
        call print_hex16
        di
.slack_halt:
        halt
        jr .slack_halt
.slack_play:
    ENDIF

    IFDEF SOAK
        call soak_begin         ; scripted keys / fish depth for this frame
    ENDIF
        ; Before anything moves, so the whole step is one speed and a
        ; return to the menu does not swim a frame on the way out.
.chord_call:                   ; sp_poll while a special bomb is held (special.asm)
        call chords_poll        ; Symbol Shift with P, F or S. One read of Shift.
.input_call:                   ; demo_input in the attract demo (demo.asm)
        call read_input
    IFDEF SOAK
        call soak_apply_input   ; the script wins over the real keyboard
    ENDIF
    IFDEF MEAS_DOWN
        ld a,IN_DOWN
        ld (input_state),a
    ENDIF
    IFDEF MEAS_BOOM
        ; Measurement only. An explosion over the diver all the time: a
        ; new one starts as soon as the last ends, bomb or no bomb, with
        ; the life-loss crunch (the longest bursts) each time.
        ld a,(boom_t)
        or a
        jr nz,.meas_boomed
        call boom_at_diver
    IFNDEF NO_SOUND
        call snd_diver_start    ; the longest crunch, again and again
    ENDIF
.meas_boomed:
    ENDIF
    IFDEF MEAS_FIRE
        ; Measurement only. Fire goes down on every other step, so a
        ; new torpedo leaves as soon as the last one is spent and one
        ; is nearly always running.
        ld a,(frame_count)
        and 1
        jr z,.meas_nofire
        ld a,(input_state)
        or IN_FIRE
        ld (input_state),a
.meas_nofire:
    ENDIF

    IFDEF TIMING_BARS
        ld a,WHITE
        out (ULA_PORT),a
    ENDIF
        ; Restore first, while the screen still matches the photographs.
        ; Restore is the reverse of last step's draw order, so where two
        ; sprites overlap, the one drawn later (whose photograph holds
        ; the other) is put back first.
        ;
        ; Draw order:
        ;   up in the water, before the seabed copy: a silo's missile
        ;       (first, over the burst), the higher of the
        ;       diver and the wheel, then the lower one, then the fish.
        ;       The torpedo goes straight after the diver: it is new at
        ;       his height, so it shares his place in the race.
        ;       The Trigon divers (ENEMY_DIVER) follow the torpedo, or
        ;       go first, after the missile, when one is above him
        ;       (ed_order): restored just before the torpedo, or just
        ;       before that missile.
        ;   on the seabed, after the copy: missile, diver, wheel, torpedo
        ; The beam runs down the picture while this happens. A sprite is
        ; missing from the picture if the beam reaches it after it was
        ; erased and before it is drawn again. With a fixed order, the
        ; one drawn second lost that race whenever it was near the top:
        ; first the diver, behind a bomb, and then, the other way round,
        ; a bomb at the surface. Drawing the higher one first, and
        ; restoring it last, gives each the shortest gap where the beam
        ; reaches it soonest. The fish swims at pixel row 76, which the
        ; beam reaches much later, so it goes last.
        ; The order between the diver and the bomb is not about which
        ; is in front. If they overlap it is a hit and the bomb goes.
        ; diver_late, wheel_late, wheel_first and torp_vn remember what
        ; was done,
        ; so the restore below runs in exactly the reverse order.
        ;
        ; The fish and the diver go through the tight walker. The shared
        ; routines are what Engine Demo 1 still calls.
        ; NO_WHEEL is a measurement switch, the same kind of thing as
        ; SLACK_LINES. The tape does not define it. It leaves the bomb
        ; out so the spare-scanline count can be taken with no bomb
        ; on screen.
        ld a,(torp_vn)          ; drawn after the copy: TORP_LOW is set
        rla
.torp_rc1:                     ; patched for the double shot (torpedo.asm, DOUBLE_DATA)
        call c,torpedo_restore
    IFNDEF NO_WHEEL
        ld a,(wheel_late)
        or a
        call nz,wheel_restore
    ENDIF
        ld a,(diver_late)
        or a
        call nz,diver_restore_fast
        ld a,(msl_vn)           ; drawn after the copy, before the diver
        rla
        call c,missile_restore
    IFDEF TWO_BOMBS
.tb_c1:  call tb_restore         ; drawn after the fish (src/trigon/twobomb.asm)
    ENDIF
fish_rest_call:
        call fish_restore_fast
    IFNDEF NO_WHEEL
        ld a,(wheel_first)
        or a
        jr nz,.wheel_was_first
        ld a,(wheel_late)
        or a
        call z,wheel_restore
    ENDIF
    IFDEF ENEMY_DIVER
        ld a,(ed_first)         ; the Trigon divers, drawn after the
        or a                    ; torpedo, or first (ed_order)
        call z,ed_restore
    ENDIF
        ld a,(torp_vn)          ; 1 or 2: drawn before the copy
        dec a
        cp 2
.torp_rc2:                     ; patched for the double shot (torpedo.asm, DOUBLE_DATA)
        call c,torpedo_restore
        ld a,(diver_late)
        or a
        call z,diver_restore_fast
    IFNDEF NO_WHEEL
        jr .restored
.wheel_was_first:
    IFDEF ENEMY_DIVER
        ld a,(ed_first)
        or a
        call z,ed_restore
    ENDIF
        ld a,(torp_vn)          ; 1 or 2: drawn before the copy
        dec a
        cp 2
.torp_rc3:                     ; patched for the double shot (torpedo.asm, DOUBLE_DATA)
        call c,torpedo_restore
        ld a,(diver_late)
        or a
        call z,diver_restore_fast
        ld a,(wheel_late)       ; set only with wheel_late clear,
        or a                    ; but the test keeps the rule simple
        call z,wheel_restore
.restored:
    ENDIF
    IFDEF ENEMY_DIVER
        ld a,(ed_first)         ; drawn first: put back last but the
        or a                    ; missile
        call nz,ed_restore
    ENDIF
        ld a,(msl_vn)           ; 1 or 2: drawn first, up in the water
        dec a
        cp 2
        call c,missile_restore
boom_hook:
        call stats_prepare      ; drop the digits if a sprite is about to
                                ; photograph row 0. Otherwise leave them:
                                ; the beam is about to read that row.
                                ; boom_step while an explosion is up: it
                                ; goes under the sprites (boom.asm).
        ld a,(hud_dirty)        ; row 1: hearts, score, level, and the
        or a                    ; banner's clock, while no sprite is on
        call nz,hud_draw        ; the screen (score.asm)
    IFDEF SOAK
        call soak_after_restore
    ENDIF
        ; A silo's missile up in the water: the first sprite over the
        ; burst. It is small and quick, so near the top it is back on
        ; the screen soonest after its restore.
        ld a,(msl_phase)
        or a
        call nz,missile_draw_early
    IFDEF ENEMY_DIVER
        ; The Trigon divers: first if one is above ours, else just after
        ; him and the torpedo. Drawn last, as they were, the beam reached
        ; a diver in the top third after his restore and before his draw,
        ; and at 50 he was not on the picture at all.
        call ed_order
        call nz,ed_draw
    ENDIF

        ; Which half each is drawn in. Once the diver's feet reach the
        ; weed he is drawn after the copy (draw_late), or the copy would
        ; paint over him. The same for the bomb. SBC A,A turns the
        ; carry into 0 (up in the water) or $FF (drawn late).
        ld a,(diver_y)
        add a,DIVER_HEIGHT - 1  ; his lowest pixel
        cp BACK_ROW * 8         ; seabed starts at row 21
        ccf
        sbc a,a
        ld (diver_late),a
    IFNDEF NO_WHEEL
        call wheel_is_low       ; carry set: up in the water, or not shown
        ccf
        sbc a,a
        ld (wheel_late),a
        ; The bomb goes first if it is in the water and its top is
        ; above the diver's. A diver on the seabed is drawn late
        ; anyway, so that order does not matter there.
        ld b,0
        or a
        jr nz,.order
        ld a,(diver_y)
        ld c,a
        ld a,(wheel_y)
        cp c
        jr nc,.order
        dec b                   ; $FF: the bomb first
.order: ld a,b
        ld (wheel_first),a
        or a
        call nz,wheel_draw_early
    ENDIF
        ld a,(diver_late)
        or a
        call z,diver_draw_fast
        ; The torpedo, if one is running above the weed. It is drawn here
        ; even when the diver is late: the order is the same either way.
        ld a,(torp_on)
        dec a                   ; TORP_HIGH is 1
.torp_dc1:                     ; patched for the double shot (torpedo.asm, DOUBLE_DATA)
        call z,torpedo_draw
    IFDEF ENEMY_DIVER
        ld a,(ed_first)
        or a
        call z,ed_draw          ; the Trigon divers, then their shots (ediver.asm)
    ENDIF
    IFNDEF NO_WHEEL
        ld a,(wheel_first)
        or a
        jr nz,.wheel_drawn
        ld a,(wheel_late)
        or a
        call z,wheel_draw_early
.wheel_drawn:
    ENDIF
fish_draw_call:
    IFDEF TRIGON
        call trigon_paint       ; the fish's and the missile's colours, then the fish
    ELSE
        call fish_draw_fast
    ENDIF
    IFDEF TWO_BOMBS
.tb_c2:  call tb_draw            ; the second bomb, in the fish's place
    ENDIF
        ; If a sprite is on row 0, the digits go back on top now,
        ; after the photograph and before we spend the frame on the seabed.
        ; The wheel is included: it can bob up to y = 0.
    IFDEF STATS
        call stats_overlay_if_row0
    ENDIF

        ; At 50: the blit, one shift, the border, one move. At 25 this
        ; frame only draws. The idle frame after it does both shifts and
        ; both moves, so the picture has the whole frame for the copy.
    IFDEF TIMING_BARS
        ld a,CYAN
        out (ULA_PORT),a
    ENDIF
        call scroll_blit        ; also paints the weed, on the full-copy frame
    IFDEF SOAK
        call soak_after_blit    ; the picture the next restore must match
    ENDIF
        call draw_late

        ; At 50: shift the seabed, the border, then move one pixel. At 25
        ; this frame only draws: the idle frame shifts and moves twice.
        ; rate_apply points these two jumps, so 50 pays 20 T-states for
        ; them and keeps its old order. Moving the border or the digits
        ; ahead of the shifts changed which writes the screen slowed down,
        ; and the heavy case gained late frames.
step_jp_shift:
        jp step_shift           ; step_skip at 25
step_shift:
    IFDEF TIMING_BARS
        ld a,RED
        out (ULA_PORT),a
    ENDIF
        call scroll_shift_ground
        ; Phase 0 means the screen matches the slow buffer. Flipping
        ; it and rotating only when the result is 1 leaves the buffer
        ; one pixel ahead, which the next full copy shows.
        ld a,(slow_phase)
        xor 1
        ld (slow_phase),a
        jr z,step_skip
    IFDEF TIMING_BARS
        ld a,GREEN
        out (ULA_PORT),a
    ENDIF
        call scroll_shift_slow
step_skip:

    IFDEF TIMING_BARS
        ld a,YELLOW
        out (ULA_PORT),a
    ELSE
    IFNDEF SOAK
        ; The border: the level's steady colour (level_style writes it
        ; over the heartbeat's first four bytes), or, with BORDER_BEAT,
        ; the heartbeat, a round of colours. rrca x3 is / BORDER_FRAMES.
        ; After a hit, hit_flash counts down and the border flashes red
        ; and black, four steps each. Otherwise, after a Symbol Shift
        ; chord, chord_flash blinks it white and black, two steps each.
        ; A hit wins. With neither flash this costs about 58 T-states
        ; more than the plain heartbeat did.
        ld a,(hit_flash)
        or a
        jr z,.nohit
        dec a
        ld (hit_flash),a
        and 4
        ld a,CFG_HIT_INK
        jr nz,.border
        xor a                   ; BLACK
        jr .border
.nohit: ld a,(chord_flash)
        or a
        jr z,.beat
        dec a
        ld (chord_flash),a
        and 2
.flash_ink:                     ; patched: a special bomb's colour (special.asm)
        ld a,WHITE
        jr nz,.border
        xor a                   ; BLACK
        jr .border
.beat:  ld hl,(frame_count)
        ld a,l
        rrca
        rrca
        rrca
.border:
    IFNDEF NO_SOUND
        ld (snd_border),a       ; the beeper keeps this border colour
    ENDIF
        call set_border
    ENDIF
    ENDIF

        ; No sprite on row 0: refresh the digits now, after the beam has
        ; left the row. A sprite on row 0 was already handled above.
    IFDEF STATS
        call stats_overlay_if_clear
    ENDIF

        ; One pixel each, at 50. At 25 the idle frame moves twice.
step_jp_move:
        jp step_move            ; step_moved at 25
step_move:
        call update_diver
fish_mv:
        call update_fish
    IFDEF ENEMY_DIVER
        call ed_move
    ENDIF
        ld a,(torp_on)
        or a
        call nz,torpedo_move
        ld a,(input_state)
        and IN_FIRE
.lf1:   call nz,torpedo_fire    ; Trigon: CALL lance_input once it is his
.msl_uc1:                      ; sp_tick while a shove lasts (special.asm)
        call missile_update
    IFNDEF NO_WHEEL
        call update_wheel
    IFDEF TWO_BOMBS
.tb_c3:  call tb_move            ; the second bomb (src/trigon/twobomb.asm)
    ENDIF
    IFNDEF SOAK
        ; Before hit_check: a bomb that was shot first is already gone.
        ld a,(torp_on)
        or a
.torp_hc1:                     ; patched for the double shot (torpedo.asm, DOUBLE_DATA)
        call nz,torpedo_hit
        call hit_check
        jp c,death_hit          ; the game stops while he dies (death.asm)
        GROUND_CHECK
        jp c,death_hit
        call missile_hit
        jp c,death_hit
    ENDIF
    ENDIF
    IFDEF SOAK
        ; At 25 the script reads the position after the idle frame.
        call soak_after_update
    ENDIF
step_moved:
    IFDEF TIMING_BARS
        ld a,BLACK
        out (ULA_PORT),a
    ENDIF
    IFDEF SLACK_LINES
        ; One scanline (224 T-states) per repetition, after the real work.
        ; Used to measure how close the frame is to the next interrupt.
        ; Not part of the tape. 56 NOPs = 224 T-states.
        dup SLACK_LINES
        dup 56
        nop
        edup
        edup
    ENDIF
    IFDEF SHOT_FRAME
        ; Not the tape. Halt at the end of one loop so a screenshot can
        ; catch the wheel at a known x. The draw for this frame has
        ; already happened. The count is loops, not frame_count, so the
        ; picture matches a movement step even on a build that drops one.
        ld hl,(shot_loops)
        inc hl
        ld (shot_loops),hl
        ld de,SHOT_FRAME
        or a
        sbc hl,de
        jr nz,.shot_go
        di
.shot_halt:
        halt
        jr .shot_halt
.shot_go:
    ENDIF
        ; Sled, timing border, and shot builds sync with wait_frame.
        ; The second tick goes in the frame that wait opens.
    IFDEF SLACK_LINES
        DEFINE IDLE_HOLD
    ENDIF
    IFDEF TIMING_BARS
        DEFINE IDLE_HOLD
    ENDIF
    IFDEF SHOT_FRAME
        DEFINE IDLE_HOLD
    ENDIF
    IFDEF IDLE_HOLD
        call idle_hold
    ENDIF
        ; Count the scanlines left. That wait IS the sync. At 25 this
        ; is the picture frame; the idle frame is counted on its own,
        ; after it has been started on an interrupt.
    IFNDEF SLACK_LINES
    IFNDEF TIMING_BARS
    IFNDEF SHOT_FRAME
teaser_hook:                    ; level 2's message, once (score.asm)
        call spare_count
        ld a,(step_ticks)
        cp 2
        jr nz,.after_idle
        ld a,(spare_lines)
        ld (spare_pic),a
        ld a,(spare_late)
        ld (spare_pic_late),a
        or a
        jr z,.idle_on_time
        ; Already past the beam. Wait for a real interrupt, or the
        ; second tick starts late and the next picture tears.
        call wait_frame
.idle_on_time:
        xor a
        ld (vsync_flag),a       ; this tick owns the frame that just began
        call idle_tick
    IFNDEF NO_SOUND
        ld a,1
        ld (snd_gate),a         ; the sound plays in the idle frame's wait
    ENDIF
        call spare_count
    IFNDEF NO_SOUND
        xor a
        ld (snd_gate),a         ; and not in the picture frame's
    ENDIF
        ld a,(spare_lines)
        ld (spare_idle),a
        ld a,(spare_late)
        ld (spare_idle_late),a
        or a
        jr z,.idle_merge
        call wait_frame         ; next picture starts on an interrupt
.idle_merge:
        ; Stat line shows the tighter frame.
        ld a,(spare_pic_late)
        or a
        jr z,.pic_ok
        ld (spare_late),a
.pic_ok:
        ld a,(spare_idle)
        ld b,a
        ld a,(spare_pic)
        cp b
        jr nc,.idle_soaked     ; idle was tighter; spare_lines is already it
        ld (spare_lines),a
.idle_soaked:
    IFDEF SOAK
        call soak_after_update
    ENDIF
.after_idle:
    IFDEF MEASURE
        ; The warmup is not counted. The window after it keeps the
        ; smallest spare, because the sand-only copy is much cheaper
        ; than the copy that also moves the weed. A single step can
        ; land on the cheap one and look fine while the other misses.
        ld hl,(meas_loops)
        inc hl
        ld (meas_loops),hl
        ld de,MEAS_WARMUP
        or a
        sbc hl,de
        jp c,.meas_go          ; still warming up
        jr nz,.meas_sample
        ld hl,(frame_count)    ; end of the warmup: the window starts now
        ld (meas_base),hl
    IFDEF ENEMY_DIVER
        ld hl,0
        ld (ed_n25),hl          ; Finale: count 25's steps in the window only
        ld (ed_nsw),hl
    ENDIF
        jp .meas_go
.meas_sample:
        ; meas_min / meas_max / meas_zeros: the picture frame at 25,
        ; and the only frame at 50. The idle frame is meas_min2,
        ; meas_max2 and meas_zeros2.
        ld a,(step_ticks)
        cp 2
        jr nz,.meas_one
        ld a,(spare_pic)
        ld hl,meas_min
        call meas_keep
        ld a,(spare_pic_late)
        or a
        jr z,.meas_idle
        ld hl,(meas_zeros)
        inc hl
        ld (meas_zeros),hl
.meas_idle:
        ld a,(spare_idle)
        ld hl,meas_min2
        call meas_keep
        ld a,(spare_idle_late)
        or a
        jr z,.meas_notzero
        ld hl,(meas_zeros2)
        inc hl
        ld (meas_zeros2),hl
        jr .meas_notzero
.meas_one:
        ld a,(spare_lines)
        ld hl,meas_min
        call meas_keep
        ld a,(spare_late)
        or a
        jr z,.meas_notzero
        ld hl,(meas_zeros)
        inc hl
        ld (meas_zeros),hl
.meas_notzero:
        ld hl,(meas_loops)
        ld de,MEAS_WARMUP + MEAS_WINDOW
        or a
        sbc hl,de
        jr nz,.meas_go
        ld hl,(frame_count)
        ld de,(meas_base)
        or a
        sbc hl,de
        ld (meas_frames),hl
        ; Printing is after the timed work, with interrupts off.
        di
        ; Row 2 is open water on this build: the title is not drawn
        ; during play, and neither sprite reaches it. Row 10 is the
        ; fish, and his pixels were being read as the digits.
        ld a,(meas_min)
        ld bc,(2 << 8) | 0
        call print_hex8
        ld hl,(meas_zeros)
        ld bc,(2 << 8) | 2
        call print_hex16
        ld a,(meas_max)
        ld bc,(2 << 8) | 7
        call print_hex8
        ld hl,(meas_frames)
        ld bc,(2 << 8) | 10
        call print_hex16
        ld a,(meas_min2)
        ld bc,(3 << 8) | 0
        call print_hex8
        ld hl,(meas_zeros2)
        ld bc,(3 << 8) | 2
        call print_hex16
        ld a,(meas_max2)
        ld bc,(3 << 8) | 7
        call print_hex8
        ld hl,(meas_loops)
        ld bc,(3 << 8) | 10
        call print_hex16
    IFDEF ENEMY_DIVER
        ; Row 4, Finale: steps at 25 (ed_rate), then the times it went down.
        ld hl,(ed_n25)
        ld bc,(4 << 8) | 0
        call print_hex16
        ld hl,(ed_nsw)
        ld bc,(4 << 8) | 5
        call print_hex16
    ENDIF
        ld a,GREEN
        out (ULA_PORT),a
.meas_halt:
        halt
        jr .meas_halt
.meas_go:
    ENDIF
    ENDIF
    ENDIF
    ENDIF
        jp main_loop

;------------------------------------------------------------------------------
; idle_tick - the second television frame of a 25 step. No drawing.
; The picture frame only drew. This frame does the step's two 1/50
; seconds of work: the ground moves two pixels, the slow buffer one,
; and everything moves twice, each time on the fast one-pixel paths
; (step_ticks is 1 while it runs). A hit starts the death (death.asm).
; Corrupts: AF, BC, DE, HL, IX, IY
;------------------------------------------------------------------------------
idle_tick:
        ld a,1
        ld (step_ticks),a
    IFDEF TIMING_BARS
        ld a,RED
        out (ULA_PORT),a
    ENDIF
        call scroll_shift_ground
        call scroll_shift_ground
    IFDEF TIMING_BARS
        ld a,GREEN
        out (ULA_PORT),a
    ENDIF
        call scroll_shift_slow
        ; The buffer is now a pixel ahead of the screen: the next copy
        ; is the one with the weed. At 50 the same phase means the same.
        ld a,1
        ld (slow_phase),a
    IFDEF TIMING_BARS
        ld a,YELLOW
        out (ULA_PORT),a
    ENDIF
        call idle_move
        call nc,idle_move
        ld a,2
        ld (step_ticks),a
    IFDEF TIMING_BARS
        ld a,BLACK
        out (ULA_PORT),a
    ENDIF
        ret nc
        jp death_begin          ; a hit: it returns to main_loop

; One 1/50 second of movement. Out: carry set if the diver was hit.
idle_move:
        call update_diver
fish_mv2:
        call update_fish
    IFDEF ENEMY_DIVER
        call ed_move
    ENDIF
        ld a,(torp_on)
        or a
        call nz,torpedo_move
        ld a,(input_state)
        and IN_FIRE
.lf2:   call nz,torpedo_fire    ; Trigon: CALL lance_input once it is his
.msl_uc2:                      ; sp_tick while a shove lasts (special.asm)
        call missile_update
    IFNDEF NO_WHEEL
        call update_wheel
    IFDEF TWO_BOMBS
.tb_c4:  call tb_move            ; the second bomb (src/trigon/twobomb.asm)
    ENDIF
    IFNDEF SOAK
        ld a,(torp_on)
        or a
.torp_hc2:                     ; patched for the double shot (torpedo.asm, DOUBLE_DATA)
        call nz,torpedo_hit
        call hit_check
        ret c
        GROUND_CHECK
        ret c
        jp missile_hit
    ENDIF
    ENDIF
        or a
        ret

; Timing, sled, and shot builds have no spare_count. Open the idle
; frame with a real interrupt, then do the second tick and nothing else.
    IFDEF IDLE_HOLD
idle_hold:
        ld a,(step_ticks)
        cp 2
        ret nz
        call wait_frame
        call idle_tick
    IFDEF SOAK
        call soak_after_update
    ENDIF
        ret
    ENDIF

;------------------------------------------------------------------------------
; draw_late - the diver, the bomb and the torpedo, when the seabed copy
; would cover them
; main_loop already decided which half each one is drawn in, and kept
; that in diver_late and wheel_late for the next restore.
; Corrupts: AF, BC, DE, HL, IX, IY
;------------------------------------------------------------------------------
draw_late:
        ld a,(msl_phase)        ; a missile in the hatch, under the others
        or a
        call nz,missile_draw_late
        ld a,(diver_late)
        or a
        jr z,.diver_done
    IFDEF TIMING_BARS
        ld a,MAGENTA
        out (ULA_PORT),a
    ENDIF
        call diver_draw_fast
.diver_done:
    IFNDEF NO_WHEEL
        ld a,(wheel_late)
        or a
        jr z,.wheel_done
        call wheel_draw
        call wheel_colours
.wheel_done:
    ENDIF
        ld a,(torp_on)
        rla                     ; TORP_LOW is bit 7
        ret nc
.torp_dc2:                     ; patched for the double shot (torpedo.asm, DOUBLE_DATA)
        jp torpedo_draw

    IFNDEF NO_WHEEL
; The bomb above the seabed: the picture, then its colours.
wheel_draw_early:
        call wheel_draw
        jp wheel_colours
    ENDIF

; Which half of the step each sprite was drawn in: 0 before the seabed
; copy, $FF after it. wheel_first is $FF when the bomb was drawn before
; the diver. Read by the next step's restore.
diver_late:     db 0
wheel_late:     db 0
wheel_first:    db 0

;------------------------------------------------------------------------------
; Engine, then the Atlantis-only pieces, then the shared actors.
;------------------------------------------------------------------------------
        INCLUDE "../interrupts.asm"
        INCLUDE "../screen.asm"
        COLD
        INCLUDE "text.asm"       ; the menu's and the message's words only
        HOT
        INCLUDE "../input.asm"
        INCLUDE "../sprite.asm"
        COLD
        INCLUDE "scenery.asm"    ; a new seabed: the menu and a new game
        HOT
        INCLUDE "silo.asm"       ; before scroll.asm: its sizes are used there
        INCLUDE "scroll.asm"
        INCLUDE "stats.asm"
        INCLUDE "rate.asm"
        INCLUDE "wheel.asm"
        COLD
        INCLUDE "preshift.asm"   ; the shifter runs once, at start-up
        HOT
        INCLUDE "hit.asm"
        INCLUDE "score.asm"      ; before its macros are used
    IFDEF PROGRESS_BAR
        INCLUDE "bar.asm"        ; row 0's level progress bar (BAR_CODE, below)
    ENDIF
        COLD
        INCLUDE "codes.asm"      ; before LEVEL_CODES is used
        HOT
        INCLUDE "torpedo.asm"
        INCLUDE "missile.asm"
        INCLUDE "special.asm"    ; the special bombs: shove and the nuke
        INCLUDE "../fish.asm"
        INCLUDE "../diver.asm"
        ; After the fish and the diver, so the wrappers can call their
        ; image-index routines. The demo does not include this file.
        INCLUDE "fastsprite.asm"
        INCLUDE "boom.asm"
        INCLUDE "level.asm"      ; each level's look: the waves, the border
        INCLUDE "sound.asm"
        COLD
        INCLUDE "death.asm"      ; a death stops the game: no hurry there
        HOT
        INCLUDE "menu.asm"
    IFDEF TYPEWRITER
        COLD
        INCLUDE "story.asm"      ; when 1 starts a game
        HOT
    ENDIF
        INCLUDE "demo.asm"       ; the attract demo: hot input, cold the rest
        INCLUDE "interlude.asm"  ; the city, after the last Atlantis level
    IFDEF TRIGON
        INCLUDE "theme.asm" ; the fish's and the missile's colours
    IFDEF CODE_GATE
        COLD
        INCLUDE "gate.asm"  ; the Trigon code on the menu
        HOT
    ENDIF
    IFDEF TRIGON_END
        COLD
        INCLUDE "city.asm"  ; the end: Trigon City and the bomb drop
        HOT
    ENDIF
    ENDIF

    IFDEF SLACK_LINES
slack_loops:    dw 0            ; loops since entry, including the warmup
slack_measured: dw 0            ; loops inside the measured window
slack_base:     dw 0            ; frame_count when the window opened
slack_armed:    db 0
    ENDIF
    IFDEF SHOT_FRAME
shot_loops:     dw 0            ; main-loop passes, 1 on the first
    ENDIF
    IFDEF MEASURE
meas_loops:     dw 0
meas_base:      dw 0            ; frame_count when the window opened
meas_frames:    dw 0            ; interrupts across the window
; In: A = spare count, HL -> min byte. The next byte is the max.
meas_keep:
        cp (hl)
        jr nc,.max
        ld (hl),a
.max:   inc hl
        cp (hl)
        ret c
        ret z
        ld (hl),a
        ret

meas_min:       db 255          ; smallest spare in the picture frame
meas_max:       db 0            ; largest spare in that same frame
meas_zeros:     dw 0            ; picture frames that missed the interrupt
meas_min2:      db 255          ; idle frame, 25 fps only
meas_max2:      db 0
meas_zeros2:    dw 0
    ENDIF

        ; The round fish (TWO_FISH): its raw art goes in the cold block and
        ; its pointer tables in the data block, below.
    IFDEF TRIGON
        INCLUDE "../../gfx/trigon/round-fish_raw.asm"   ; Erin's angler
    ELSE
        INCLUDE "../../gfx/rfish_raw.asm"
    ENDIF

code_end:
CODE_LENGTH     equ code_end - code_start

    IFDEF SOAK
        ; The soak's seabed photograph (768 bytes) and its own code, in
        ; the free room after the game's code. The soak is a snapshot,
        ; never loaded from tape. Its other photograph, the title rows,
        ; is above the run-time buffers (SOAK_TITLE, soak.asm): there is
        ; no longer room for both here. ($F300 is bss.asm's, and the cold
        ; block has no room for the code.)
soak_photos:
        ds 768
soak_photos_end:
soak_start:
        INCLUDE "soak.asm"
soak_end:
        DISPLAY "atlantis soak ", soak_photos, " to ", soak_end
        ASSERT soak_end <= DATA_START, "the soak has run into the pictures"
    ENDIF

        DISPLAY "atlantis code_end ", code_end

        ; Pictures, words and tables. Above the instructions, below the
        ; scroll buffers. Loaded as the second CODE block on the tape.
        ORG DATA_START
data_start:
        INCLUDE "data.asm"
    IFDEF TRIGON
        ; Erin's Trigon art (gfx/trigon/): the same sizes and names as
        ; the Atlantis pictures it stands in for, so the same code draws it.
        INCLUDE "../../gfx/trigon/piranha_raw.asm"
        INCLUDE "../../gfx/diver_raw.asm"
        INCLUDE "../../gfx/trigon/pulsar_raw.asm"
        PRESHIFT_DATA
        INCLUDE "../../gfx/torpedo.asm"
        INCLUDE "../../gfx/trigon/missile.asm"
    ELSE
        INCLUDE "../../gfx/fish_raw.asm"   ; shifted at start-up (preshift.asm)
        INCLUDE "../../gfx/diver_raw.asm"  ; shifted at start-up, likewise
        INCLUDE "../../gfx/wheel_raw.asm"  ; the pulsar, likewise
        INCLUDE "../../gfx/wheel_spin.asm"
        PRESHIFT_DATA           ; the three's pointer tables (preshift.asm)
        INCLUDE "../../gfx/torpedo.asm"
        INCLUDE "../../gfx/missile.asm"
    ENDIF
        SILO_DATA               ; silo.asm
    IFDEF TWO_FISH
        RFISH_TABLES            ; the round fish's pointer tables (preshift.asm)
    ENDIF
    IFDEF DOUBLE_SHOT
        DOUBLE_DATA             ; the double shot's patch tables (torpedo.asm)
    ENDIF
    IFDEF POWERUPS
    IFNDEF TRIGON
        INK_CODE                ; the falling power-ups' colours (missile.asm)
      IF CFG_NUKE_LEVEL
        NUKE_WORD               ; its word across the middle (special.asm)
      ENDIF
    ENDIF
    ENDIF
    IFDEF TRIGON
        ; The second bomb's code, in the data block: uncontended, as the
        ; code is; and the shared bomb copies' rebuild. The ending and
        ; the level tables are in the hot code (src/trigon/theme.asm).
        TP_DATA                 ; the paint's box helpers (src/trigon/theme.asm)
        INCLUDE "lance.asm"
        ; The Trigon divers (ENEMY_DIVER): their code in the data block,
        ; uncontended, as the code is.
        INCLUDE "ediver.asm"
    ENDIF
    IFNDEF SOAK
        HUD_RATE_CODE           ; row 1's speed and carried bomb (score.asm)
    ENDIF
    IFDEF PROGRESS_BAR
        BAR_CODE                ; row 0's level progress bar (bar.asm)
    ENDIF
    IFDEF CITY_SHOW
city_pix_zx0:                   ; Erin's city, a whole screen, packed:
        INCBIN "../../gfx/city_pix.zx0" ; the pixels (interlude.asm)
city_atr_zx0:
        INCBIN "../../gfx/city_atr.zx0" ; and the colours
    ENDIF
data_end:

        ; The raw art that preshift reads once, at start-up, goes in the
        ; cold block: the data block keeps only what play reads.
        COLD
        DIVER_ART
    IFNDEF ENEMY_DIVER                  ; Finale's game has no fish
        FISH_ART
    ENDIF
        WHEEL_ART
    IFDEF TWO_FISH
        RFISH_ART
    ENDIF
    IFDEF ENEMY_DIVER
        EDBLUE_ART
        EDRED_ART
    ENDIF
        HOT
DATA_LENGTH     equ data_end - data_start
        DISPLAY "atlantis data_end ", data_end
        DISPLAY "atlantis data bytes ", DATA_LENGTH

        ; The cold block: COLD_START up to here. Loaded as its own CODE
        ; block, before the instructions.
cold_end        equ cold_ptr
    IFDEF TRIGON_END
PB_LEN          equ pb_lpos - PB_RUN
        ASSERT PB_LEN >= 1 && PB_LEN <= 256, "the printer buffer holds 256 bytes"
        ASSERT PB_SRC + PB_LEN <= BSS_START, "the printer buffer's bytes would reach the run-time buffers"
        DISPLAY "finale printer buffer ", PB_LEN, " bytes, room ", 256 - PB_LEN
    ENDIF
COLD_LENGTH     equ cold_end - COLD_START
        DISPLAY "atlantis cold_end ", cold_end

    IFDEF TRIGON_END
        ; Finale's city (city.asm), packed, at the top of the cold
        ; block's room, up to the code: free while the game runs. The tape
        ; carries it at the end of its second block (tape.asm), and
        ; city_go puts it here.
        ORG CITY_ORG
city_pix_zx0:
        INCBIN "../../gfx/finale/city_pix.zx0"
city_atr_zx0:
        INCBIN "../../gfx/finale/city_atr.zx0"
city_end:
CITY_LEN        equ city_end - city_pix_zx0
CITY_ORG        equ CODE_START - CITY_LEN
        ASSERT city_end == CODE_START
        ASSERT cold_end <= CITY_ORG, "the cold block has run into the city"
        DISPLAY "finale city ", CITY_ORG, " to ", city_end
    ENDIF

        INCLUDE "bss.asm"       ; after the pictures: it needs their sizes
        DISPLAY "atlantis bss ", BSS_START, " to ", BSS_END

    IFDEF TRIGON_END
        ; The busier half of Finale's ending, above the run-time buffers
        ; (cityhi.asm): copied up by city_go from the tape.
        ORG BSS_END
        INCLUDE "cityhi.asm"
        DISPLAY "finale ending ", ct_high, " to ", ct_high_end, ", room ", /D, BSS_LIMIT - CT_DX - 64
    ENDIF

    IFDEF FIN_FONT
        ; The letters, at the end of the fish's old room: the blue diver's
        ; pictures take the rest (ediver.asm), and preshift writes only
        ; those. On the plain tape the data block runs on over them; the
        ; packed tape's city_go copies them here.
FONT_RUN        equ ED_BUF_BLUE + ED_SHIFTED
        ORG FONT_RUN
        INCLUDE "font.asm"
        ASSERT FONT_RUN + FONT_LEN <= WHEEL_BUF, "the letters run into the bomb's pictures"
        ASSERT ED_BUF_BLUE == FISH_BUF && WHEEL_BUF == FISH_BUF + FISH_SHIFTED
        DISPLAY "finale font ", FONT_RUN, " to ", FONT_RUN + FONT_LEN, ", room ", /D, WHEEL_BUF - FONT_RUN - FONT_LEN
    ENDIF

        ; The one-cell pictures and the title's letters, in the ROM's UDG
        ; area (udg.asm). Its own tape block, unpacked last.
        ORG UDG_START
        INCLUDE "udg.asm"
UDG_LENGTH      equ udg_end - udg_start
        DISPLAY "atlantis udg ", udg_start, " to ", udg_end
        ASSERT udg_start == UDG_START && udg_end <= $10000, "the UDG block does not fit UDG_START-$FFFF"
        ASSERT UDG_START > IM2_TABLE + 256, "the UDG block overlaps the IM2 table"
        ASSERT STACK_TOP < IM2_TABLE && STACK_TOP + 2 <= UDG_START, "the stack comes near the UDG block"


        ASSERT (ANIM_FRAMES & (ANIM_FRAMES - 1)) == 0, "ANIM_FRAMES must be a power of 2"
        ASSERT DIVER_ANIM_STEP == 4, "diver_image_index divides by 4 with two RRCAs"
        ASSERT DIVER_FRAMES == 3, "diver_image_index multiplies facing by 3"
        ASSERT FISH_FRAMES == 2, "fish_image_index multiplies facing by 2"
        ASSERT WHEEL_FRAMES == 8, "the pulsar animation is eight steps"
        ASSERT (WHEEL_FRAMES & (WHEEL_FRAMES - 1)) == 0, "wheel frame mask"
        ASSERT WHEEL_WIDTH == 12
        ASSERT WHEEL_BYTES == 3, "the widest shift of the 12px wheel is 3 bytes"
        ASSERT WHEEL_HEIGHT == 12
        ASSERT WHEEL_SPEED == 1, "the soak's frame numbers assume 1px per 1/50 second"
        ASSERT WHEEL_GAP == 48, "the soak's frame numbers assume this pause"
        ASSERT WHEEL_BOB == 6, "the sine table is drawn for a swing of 6"
        ASSERT WHEEL_TOP_BASE == WHEEL_TOP_Y + CFG_WHEEL_BOB, "the surface spawn is one swing below the score row"
        ASSERT WHEEL_LOW_BASE + CFG_WHEEL_BOB + WHEEL_HEIGHT <= BACK_ROW * 8, "the lowest spawn enters the seaweed"
        ASSERT cold_end <= WSPIN_BUF, "the cold block has run into the spinning wheel"
        ASSERT code_end <= DATA_START, "instructions have run into the pictures"
    IFDEF DIVER_JET
        ASSERT code_end <= JET_BUF, "instructions have run into the jet's still pictures"
    ENDIF
    IFDEF TWO_FISH
        ASSERT code_end <= RFISH_BUF, "instructions have run into the round fish's pictures"
        ASSERT BSS_END <= RFISH_HI, "the run-time buffers have run into the round fish's pictures"
    ENDIF
        ASSERT data_end <= PRESHIFT_START, "pictures have run into the diver's, the fish's and the pulsar's shifted copies"
    IFDEF ENEMY_DIVER
        ASSERT code_end <= ED_BUF_RED, "instructions have run into the red diver's pictures"
    ENDIF
        ASSERT COLD_START - 1 == 24575, "the BASIC's CLEAR 24575 (loader.asm) must sit just below the cold block"
        ASSERT SCROLL_BUF_END <= ROW_TABLE, "scroll buffers run into the row table"
        ASSERT BSS_START >= SCROLL_BUF_END && BSS_END <= BSS_LIMIT, "the run-time buffers run into the BASIC's scratch at BSS_LIMIT"
        ASSERT BSS_LIMIT <= ROW_TABLE, "BSS_LIMIT is past the row table"
        ASSERT ROW_TABLE_END <= STACK_TOP - STACK_NEED, "the row table leaves the stack less than STACK_NEED bytes"
        ASSERT (SCROLL_BASE & 255) == 0, "shift_one_row uses DEC L, so a row must not cross a page"
        ASSERT (BACK_BUF & 31) == 0, "each slow row must be 32-byte aligned"
        ASSERT (GROUND_BUF & 31) == 0, "each ground row must be 32-byte aligned"
        ASSERT BACK_PX == 16, "the slow buffer is weed (8) plus sand (8)"
        ASSERT GROUND_PX == 8, "the ground row is one character tall"
        ASSERT SILO_H == 24, "a silo is base, tower and dome, one row each"
        ASSERT BACK_ROW == 21, "seaweed is the row above the sand"
        ASSERT SAND_ROW == 22, "sand is the row above the ground"
        ASSERT GROUND_ROW == 23, "the black ground is the bottom row"
        ASSERT NEAR_BOTTOM == 192, "the clamp measures from the bottom of the screen"
        ASSERT DIVER_MIN_Y == 0, "he is allowed up onto row 0"
        ASSERT FISH_SWIM_Y == 76, "the fish stays at the demo's depth"
        ASSERT FISH_SWIM_Y + FISH_HEIGHT <= BACK_ROW * 8, "the fish reaches the seabed; it is drawn before the blit"
        ASSERT TORPEDO_WIDTH == 7 && TORPEDO_BYTES == 2, "the torpedo is one or two bytes a row"
        ; A hasty level's bomb can move a second pixel in a 1/50 second.
        ASSERT 2 * (TORP_SPEED + WHEEL_SPEED + 1) < TORP_X_SPAN, "at 25 a torpedo could jump over a bomb"
        ASSERT CFG_LIVES >= 1 && CFG_LIVES <= 9, "the stat line has one digit for the lives"
        ASSERT CFG_LEVEL_LIVES <= LIVES_CELLS, "CFG_LEVEL_LIVES: more hearts than row 1 has cells for"
        ASSERT HIT_X_SPAN > 0 && HIT_Y_SPAN > 0, "a hit box has no size"
        ASSERT BORDER_FRAMES == 8, "the rrca x3 above assumes BORDER_FRAMES = 8"
    IFDEF SOAK
        ASSERT CFG_START_RATE = 25 || CFG_START_RATE = 50, "soak rate is 25 or 50"
        ASSERT CFG_WHEEL_WOBBLE == 0, "the soak expects a smooth bob"
        ASSERT CFG_WHEEL_BOB == 6, "the soak expects a swing of 6"
        ASSERT CFG_WHEEL_BOB_SPEED == 1, "the soak expects one sine step per frame"
        ASSERT SOAK_SNAP + 24 * 32 <= soak_photos_end, "the soak's seabed photograph is bigger than the room kept for it"
        ASSERT SOAK_TITLE >= BSS_END && SOAK_BUF_END <= BSS_LIMIT, "the soak's title photograph does not fit above the run-time buffers"
    ENDIF

        INCLUDE "../loader.asm"

        ; Where each part must stop (the ASSERTs above), exported with
        ; the ends for the room tape.asm DISPLAYs.
hot_top = DATA_START
    IFDEF DIVER_JET
        IF JET_BUF < hot_top
hot_top = JET_BUF
        ENDIF
    ENDIF
    IFDEF TWO_FISH
        IF RFISH_BUF < hot_top
hot_top = RFISH_BUF
        ENDIF
    ENDIF
    IFDEF ENEMY_DIVER
        IF ED_BUF_RED < hot_top
hot_top = ED_BUF_RED
        ENDIF
    ENDIF
data_top = PRESHIFT_START
    IFDEF TRIGON_END
cold_top        equ CITY_ORG        ; the city above it (city.asm)
    ELSE
cold_top        equ WSPIN_BUF
    ENDIF

        ; Trigon writes its own files (src/trigon/main.asm).
    IFNDEF TRIGON
    IFNDEF TIMING_BARS
    IFNDEF SOAK
    IFNDEF SLACK_LINES
    IFNDEF SHOT_FRAME
    IFNDEF MEASURE
        ; The loading screen goes straight into screen memory: the BASIC
        ; loads it with LOAD ""SCREEN$, which is a CODE block of 6912
        ; bytes at 16384. tools/mkloadscreen.py draws it from gfx/*.txt.
        ORG SCREEN
loading_screen:
        INCBIN "../../gfx/loading.scr"
        ASSERT $ - loading_screen == 6912, "a Spectrum screen is 6912 bytes"
        ; The plain tape: every block as it is in memory. The Makefile
        ; packs the same blocks (SAVEBIN, below) into build/atlantis.tap
        ; with ZX0 (src/atlantis/tape.asm). This one needs nothing but
        ; sjasmplus, so a build without the packer still has a tape.
        EMPTYTAP "build/atlantis-plain.tap"
        SAVETAP  "build/atlantis-plain.tap", BASIC, "atlantis", basic_start, BASIC_LENGTH, 10
        SAVETAP  "build/atlantis-plain.tap", CODE, "atlantis", loading_screen, 6912
        SAVETAP  "build/atlantis-plain.tap", CODE, "atlantm", COLD_START, COLD_LENGTH
        SAVETAP  "build/atlantis-plain.tap", CODE, "atlantc", code_start, CODE_LENGTH
        SAVETAP  "build/atlantis-plain.tap", CODE, "atlantd", data_start, DATA_LENGTH
        SAVETAP  "build/atlantis-plain.tap", CODE, "atlantu", udg_start, UDG_LENGTH
        SAVEBIN  "build/atlantis-cold.bin", COLD_START, COLD_LENGTH
        SAVEBIN  "build/atlantis-code.bin", code_start, CODE_LENGTH
        SAVEBIN  "build/atlantis-data.bin", data_start, DATA_LENGTH
        SAVEBIN  "build/atlantis-udg.bin", udg_start, UDG_LENGTH
        ; What tape.asm needs to know: --exp=build/atlantis.exp
        EXPORT hot_top
        EXPORT data_top
        EXPORT cold_top
        EXPORT cold_end
        EXPORT code_end
        EXPORT data_end
        EXPORT udg_start
        EXPORT udg_end
        EXPORT entry
        SAVESNA  "build/atlantis.sna", entry
    ENDIF
    ENDIF
    ENDIF
    ENDIF
    ENDIF

    IFDEF TIMING_BARS
        SAVESNA "build/atlantis-timing.sna", entry
    ENDIF
    IFDEF SOAK
        SAVESNA "build/atlantis-soak.sna", entry
    ENDIF
    IFDEF SLACK_LINES
        SAVESNA "build/atlantis-slack.sna", entry
    ENDIF
    IFDEF SHOT_FRAME
        SAVESNA "build/atlantis-shot.sna", entry
    ENDIF
    IFDEF MEASURE
        SAVESNA "build/atlantis-measure.sna", entry
    ENDIF
    ENDIF
