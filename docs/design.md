# Design

Written from the code; if this and the source disagree, the source wins.

## Direction

**Cream handheld.** Menu and game share one look: a cream toy shell
(`AppColors.shell`), a dark bezelled screen with a bigger rounded
bottom-right corner, and smooth round keys with a drop shadow
(`PixelButton(smooth: true)`; disabled ones go grey, not faded). Inside the
screens the pixel style stays: stepped, bevelled pegs and sockets, the 2x2
and under-square lights. Jersey 10 for titles and key labels, Space Grotesk
Bold caps for printed labels; Press Start 2P / VT323 remain inside the
screens. Pause and win/lose panels are cream cards (shell colour,
grey-cream edge, drop shadow) with dark text; win titles use `ShellColors.win`
because the light green is unreadable on cream. Every screen (menu, board)
uses the same dark navy
(`AppColors.deck`); sockets are a step lighter so they stay visible on it.
Sections of the game screen are spaced by equal gaps that share any spare
height. Replaced the all-navy "Retro Console +
arcade deck" on 2026-12-28.

**How it goes wrong:** colour clarity is the whole game. Anything that tints
or fades a peg (glows, scanlines, translucent previews) works against play.
A faded preview of the selected slot was built and removed for this reason
(orange read as brown).

**Menu: cream handheld.** The menu is a cream toy shell (`AppColors.shell`)
with a dark inset screen (title, pegs, level, best, progress to the next
tier) and two round keys below: a small blue gear (settings: sound, and light /
dark / system theme) and a big red GO (play), matching the game's GO. The two
slanted keys under them, like START and SELECT, are one button: how to play.
GO looks the same whether it starts or resumes a round. Title and key labels use Jersey 10;
printed labels use Space Grotesk Bold caps. Chosen from
`docs/mockups/menu_final.html` (merge of options 3 and 4 in
`menu_merge.html`). The status bar uses dark icons on this screen only.

## Theme

All colours and text styles live in `lib/theme/app_theme.dart`
(`AppColors`, `AppText`). A pastel palette (mockup option C) is kept as a
possible later theme; screens read only from `AppColors` so it can swap in.

## Layout

Screens are laid out on a fixed 282-unit-wide canvas (the mockup's phone
width) and scaled to the device by `DesignCanvas`. Tall phones fill edge to
edge; short screens (iPhone SE, iPad) letterbox. OS text scaling is turned
off inside the canvas because the geometry is fixed.

## Game screen

- Header: level chip, title, pause chip. Stats row: step n/7, best.
- Board: 7 rows of 4 squares (24 units, 16 apart) with a light bar under each
  square, plus a 2x2 light grid. Whichever indicator isn't used at the
  current level is greyed out, so the board looks the same at every level.
  Only the selected square is marked, with a steady yellow outline.
- Control deck (dark arcade panel): blue L/R shoulder tabs on the top
  corners move the cursor; a vertical swipe wheel picks the colour; a round
  red GO submits. A rotary knob was rejected: turning a knob feels wrong on
  a flat touchscreen.

## App icon

Drawn by `tool/make_icon.py` (Pillow on the system Python, not a project
dependency), which writes every iOS and Android size; edit and rerun it.
Cream background, the dark bezelled screen with the big bottom-right corner,
one row of red / blue / yellow / green pegs. Chosen from
`docs/mockups/icon_options.html` (#2). A 2x2 of those four colours was
rejected because it reads as the Windows logo; avoid it anywhere branded.

## How to play

Four swipeable cards, one idea and one picture each, with NEXT and SKIP
(chosen 2026-12-28 from `docs/mockups/how_to_play.html`; a full page of text
gets skipped). Pictures use the real widgets and `DecoderGame.slotLights`.
"Not in the code" is shown with blue, because levels 1-30 use all four colours
in every code.

## Dark mode

Midnight, picked 2026-12-28 from `docs/mockups/dark_mode.html`. Follows the
phone's light/dark setting unless settings picks light or dark (the launch
screen and icon always follow the phone). Only the shell, its printed text
and the grey keys change (`ShellColors` in `app_theme.dart`, read with
`context.shell`); pegs, lights and the red and blue keys don't. The launch
screen and, on iOS 18+, the app icon have dark versions too.
