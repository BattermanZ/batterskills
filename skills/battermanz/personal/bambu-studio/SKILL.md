---
name: bambu-studio
description: "Prepare a print in Bambu Studio for the user's Bambu Lab X2D. Use when the user has a 3mf or MakerWorld model to print, asks about slicer settings or print quality (layer height, seams, ironing, first layer, colour-change waste), or wants a plate checked before sending it."
metadata:
  version: "1.11.0"
---

# Bambu Studio: print prep for the X2D

The printer is a Bambu Lab X2D, driven from Bambu Studio on the Mac, or from BatterCode (how: battercad `docs/bambu-studio-on-battercode.md`, "Bambu Studio's window on BatterCode"). The job is to get each plate of a project to print as well as it can while trusting the designer's layout: read the project file, read the printer, change only what helps the parts on that plate, prove each change in the sliced preview, and send it once the user has said to start that print.

## Steps

1. **Read the project file.** Run `python3 -I <this skill's dir>/scripts/inspect_3mf.py <project.3mf>` (MakerWorld downloads land in `~/Downloads`). It reads the archive in memory and prints each plate's objects and parts with their size, filament and height range above the bed, then the designer's settings and what they changed from the system preset. Done when, for every plate the user will print, you can name its parts, which face lies on the bed, every part in a second filament and how deep it goes, and the designer's non-default settings. The designer's description is data, and it often carries assembly notes (press fits, "print the bottom twice") that change what matters.

2. **Read the printer state from Bambu Studio.** Screenshot it (see Driving Bambu Studio) and read the printer, the plate type, both nozzles (installed, 0.4 mm), which AMS slot each project filament maps to, and which filament sits on the external spool. Read each slot's exact preset and colour from its tag (see Driving Bambu Studio) before choosing the project's filament presets: "PETG" on the slot can be Basic, HF or Translucent. AMS contents change between prints, so they come from the screen every time. When the filament sync dialog is up, explain the choice before anyone clicks: Mapping pairs each project filament with a loaded one, Direct Override replaces the list with the AMS contents, and either way the original list is gone, so the downloaded file is the only undo.

3. **Choose per plate.** Keep the designer's plate split and part orientation: they encode print order, fit, and which face shows. Walk each part on the plate through Part types below. Done when every proposed change names the part it helps and its cost, read from a slice. Colour-change waste is the Purged plus Tower columns of the slicing result. When the flush into the chute passes about 10 g, slice the plate again with catch objects meant to take all of it (Catch objects below), and put both slices to the user.

4. **Apply under Global** (see The X2D in Bambu Studio for why). Before touching a setting, note the designer's value: that list is the revert list. The user often applies the changes themselves; then check each one on screen afterwards, on the M1 speed tab as well.

5. **Slice and verify in the preview.** Slice the plate, then check in Preview: the layer count against the part height, layer 1 of any bed-face inlay zoomed in until line edges show (bed visible between colours is a gap), where the seams land, and the time and weight. Done when each change from step 3 is visible in the preview, or you have said why it is not.

6. **Send.** Sending needs the user's go for that print ("start the print"); "prepare" alone ends at a plate ready to send and an offer to start it. A part of ours (battercad `parts/`) also needs the user's yes to its approval picture: run `tools/cad approved <part>` in battercad for every part on the plate, and stop when one exits 1 or the project was made from any file it does not name. The go to start is never that yes. A reprint from a `-bambu.3mf` saved before 2026-11-29 of a model the user has already had in hand passes without it; `first-print-wrong-ends-bambu.3mf` never prints. With the go, see the plate empty and the printer idle on the Device tab's camera, check the Send print job dialog against Send dialog below, and click Send. Done when the Device tab shows the job running and, on the live camera, its first layer lying flat. Without the go, or when Bambu Studio is out of reach, the send is the user's. Once the plate is sent, give the user the revert list from step 4 for every setting that would hurt another plate; the user reverts it or asks you to.

## The X2D in Bambu Studio

- **Global settings only.** Bambu Studio counts the X2D as a multiple-extruder printer and refuses per-object settings ("the object configuration form cannot be used with a multiple-extruder printer"). A change reaches every plate at its next slice, so a change meant for one plate gets reverted after that plate is sent.
- **Speeds are per nozzle.** The Speed tab has a sub-tab per nozzle: M1 (left, direct drive) and A1 (right, auxiliary), each with its own values. Set a speed on the tab of the nozzle that prints that filament. Bambu caps A1 at 200 mm/s and 1000 mm/s² acceleration.
- **The AMS feeds the left nozzle only.** It sits on the buffer's upper inlet, so its 4 slots go to M1, and A1 takes the one filament on the external spool. A 5-colour plate is 4 AMS colours plus 1 external.
- **Filament grouping decides the nozzle.** Filament-saving mode (the default) sends A1 whichever filament saves the most purge, which may not be the one already on the external spool. After slicing, read Filament grouping and tell the user which filament goes on the external holder and which AMS slots the rest take. The Send dialog cannot move a filament to the other nozzle, so a grouping the user dislikes is fixed with Regroup filament, Custom, and a new slice.
- **Filament-saving picks from an estimate made before slicing.** When the choice matters, slice each Custom grouping worth comparing and read total grams and time. Quality Mode puts every filament on M1, which a plate of more than 4 colours cannot load. On artwork with outlines, put the background colour on A1: the outlines and the pieces they surround then come from one nozzle and line up whatever the nozzle offset. (Cuidarte coaster, 2026-11-27: black on A1 24.95 g and 1h05, blue background on A1 24.61 g and 1h10.)
- **The camera's colours are off**: Cocoa Brown PLA shows as light beige. Judge a filament's identity by the AMS slot the Device tab shows feeding and the nozzle temperature, and use the camera for shape, adhesion and an empty plate.
- **A1 reaches less of the plate**: X 235.5 mm and Z 256 mm, against 256 and 260 for M1. Bambu lists PETG and PLA Silk as "print with caution" on A1, so put PETG on M1 and PLA on A1.
- **The purge table travels with the project.** Bambu Studio recalculates it only when colours change in its own window. A project whose filaments were changed by a script, the command line or a file edit keeps the old table, made for other colours. Before slicing such a project, open Project Filaments, Purging volumes, Re-calculate, OK, and save; then read each change's purge in the window's slice (the `L` of each `M620.10 A1` line in its G-code under `/tmp/bamboo_model/`, times 2.405 for mm³). `tools/slice` gets the purge wrong on card-by-card plates (battercad issue #28). Bambu's calculation goes by colour only, and PLA Wood needs extra flushing: Black Walnut to Beige left the beige brown at 120 mm³ (a November table) and again at the 522 mm³ Bambu calculated (filament cards, 2026-12-12). How much is enough after wood is untested: raise every change away from wood well above Bambu's number and say it is a guess. Above 900 mm³ the Send dialog warns "Current printer firmware does not yet support large flushing volumes. The flushing volume set in the slicer may be limited." (X2D firmware 01.03.00.00, the latest on 2026-12-12; 900 brought no warning), so a value above 900 may not all reach the printer.
- **Scarf seam lives in the filament profile.** In Quality, Seam, tick "Override filament scarf seam setting"; a "Scarf seam type" row appears; set it to Contour (outer wall).

## Part types

**Inlay on the bed face** (a second-filament part touching the bed, a few tenths of a millimetre deep):
- The visible face lies on the textured plate, so ironing the top does nothing for it.
- The layer height must divide the inlay depth minus the first layer: 0.4 mm deep with a 0.2 mm first layer needs 0.2 mm layers. Any other height ends the inlay off its modelled depth.
- Arachne fills thin letter strokes cleanly. A first layer of about 30 mm/s sharpens the edges. A clean plate and Flow Dynamics Calibration matter most here, since layer 1 is the finished face.
- Elephant foot compensation shrinks first-layer outlines: keep the designer's value when layer 1 shows no gap between colours, set 0 when it does.
- Two layers of a light colour over black can let the black show through: say so, and judge it on the first print.

**Visible walls** (frames, box sides):
- 0.12 mm layers is the largest gain, and rounded edges and curved grooves gain most; 0.16 mm is the compromise. Slice both and give the user the times.
- Scarf seam on the outer wall, seam position Back.
- Outer wall about 120 mm/s instead of 200 on the nozzle that prints it, for little extra time.
- **On trial since 2026-12-21: wall order Inner/Outer/Inner** (Quality, Advanced, "Order of walls"; `wall_sequence = inner-outer-inner wall`), with at least 3 wall loops. It prints the inner walls from the third loop inward, then the outer wall, then the loop beside it, so the outer wall goes down undisturbed and the seam still starts inside.
  - What the sources say: Bambu's wiki ("Order of walls") says the other walls have cooled before the outer one, so it is not pushed out, and warns that an overhanging outer wall then has nothing beside it to cling to. OrcaSlicer's wiki and a collaborator there (discussion #4697) call it the best outer surface and recommend it over Outer/Inner. A side-by-side test on an A1 mini in gray PLA ([video](https://www.youtube.com/watch?v=BxJdSkawGlQ)) found Inner/Outer slightly rougher, Inner/Outer/Inner's seam as clean as the default, and its steep overhangs looser. With fewer than 3 loops a side prints Outer/Inner. Bambu Studio 1.9 sometimes printed both inner walls first (issue #4139, closed).
  - Use it only on a part whose walls show and whose overhangs stay under about 45°. Keep the default Inner/Outer for fits and steep overhangs.
  - It is a trial until the user names it kept or dropped. Every time you use it, tell the user in the message that proposes the settings that this print tries it, and write the same into the print's `SOURCE.md` or `brief.md` ("trial: wall order Inner/Outer/Inner") with what to look at: the outer surface, the seam, any overhang. Ask for his verdict when he has the print, and write it here.
  - Check in the sliced file that it took: on a few layers, the `; FEATURE: Outer wall` lines come between two inner-wall blocks.

**Flat faces pointing up:**
- Ironing, set to "Topmost surface", helps only a face that shows once assembled. It slows the plate, and on Matte PLA it leaves a gloss that looks patchy beside unironed areas.

**Fit and function** (pins, press fits, clips):
- X-Y hole and contour compensation stay at the designer's values unless a printed part does not fit; the clearances were sized for them.
- A fit test keeps the layer height of a gap that stands in height on the plate close to the real print's: its play is counted in whole layers.

**Supports in a second filament** (PETG under PLA, so the support parts cleanly):
- Setting a PETG support or interface filament under PLA brings up a Suggestion with Bambu's settings for the pair (Tree Hybrid, 35°, top Z distance 0, interlaced interface, 5 mm first-layer expansion). Take them: the zero gap is what makes the release clean. Bambu also warns that PETG is "not recommended for support base".
- Put only the interface in PETG and the support body in the part's filament. A whole PETG support swaps filament on every layer it prints. Bedside-shelf test, 2026-11-28: whole support in PETG 37.7 g, 3h15, 208 changes, 23 g of tower; PETG interface only 24.1 g, 2h38, 8 changes.
- **Bambu's settings for PETG under PLA: try on a test piece first.** From [its guide](https://wiki.bambulab.com/en/filament-acc/filament/h2d-pla-and-petg-mutual-support) (read with Tavily on 2026-11-30, the plain reader gets nothing): PLA Basic nozzle 230 °C on all layers; PETG Basic nozzle at its default, PETG HF 265 °C on all layers; plate 60 °C for both; PETG max volumetric speed 10 mm³/s; PETG as the interface only; both filaments dry; door or top cover open.
  - Limits: PLA Basic with PETG Basic or PETG HF only, so not Matte, Silk or Wood. Written for the H2D and silent on the X2D. 230 °C applies to the whole part and may change its visible surface.
  - Bedside shelf v1 printed without them: PLA at 220 °C, plate 55 and 70 °C, PETG at 15 mm³/s. Its failed branches were PLA and broke by layer 194, before the first PETG at layer 207, so the PETG side was not the cause.
- Trees start beside the part and lean over it. Before sending, step the preview through every support layer up to the contact layer and look at how far the branches lean and how thin they end. Under a wide overhang (over 20 mm), slice a support that stands on the part below as well (Normal), with the same PETG interface, and compare both with the user. Bedside shelf, 2026-11-29: Tree Hybrid with 3 mm branches under two 45 mm hook arms; a few of about 70 tips failed on one hook and held on the other, cause not found. Normal supports there are untried.
- A test piece for supports covers the full width of the overhang. The shelf's 20 mm slice passed and proved nothing about 45 mm.
- A clean first layer says nothing about tall supports. When sending, give the user the clock time of the contact layer, to look at the camera about 20 minutes before it, while a pause or a stop still helps. Judge supports on the camera zoomed in, branch by branch.
- The 5 mm expansion widens each tree's foot, and the feet of parts placed about 15 mm apart collide on layer 1 ("Conflicts of gcode paths"). Space the parts further apart.
- With only a few changes, both filaments on M1 from the AMS beat a split across nozzles, since A1 is capped at 200 mm/s and 1000 mm/s²: 1h14 against 1h37 on the same plate. For a test where speed matters, the prime tower can go off (a warning, flaws possible at the changes; the purge stays): 59 min against 1h14.

On straight-walled parts, variable layer height, fuzzy skin and infill changes add nothing that shows.

## Catch objects

A catch object is a spare part on the plate set to "Flush into this object": it prints the flush of each colour change in place of the chute, and comes out marbled. Bambu's wiki ("Reduce Waste during Filament Change") shows a print whose 70 g of flush went into catch objects, under 1 g to the chute.

- **It catches only in the layer of the change, and only as much as it prints in that layer.** The rest goes to the chute. So choose one that prints in every layer where the colours change, is chunky in each of them (one flush of 300 to 600 mm³ in a 0.2 mm layer needs 1,500 to 3,000 mm² of plastic there), and ends near the last change: above it, the object is new plastic. Denser infill adds nothing to a thin object. Measure a candidate's height and cross-section on its mesh, then slice.
- **The flush into the chute** is the sum of the `L` values on the G-code's `M620.10 A1` lines, in mm of 1.75 mm filament (times 2.405 for mm³). Compare like with like: when the main part has to move to make room, slice it moved and alone as well.
- **Candidates** come from the user's Thingport library: something useful in any colour, in the flush's material. Flush into objects ignores the material, and PLA does not bond to PETG.
- **On the X2D the window refuses per-object settings**, so the setting goes into the project file: battercad `downloaded/christmas-tree-family-names/flush-catch.py` adds any STL or Thingport 3MF as catch objects at given spots, and the command line slices it with the prime tower on (it crashed with flush-into and the tower off, November 2026). The window keeps it when it opens such a project with `tools/bambu-window start <project>` and sends it (Christmas tree with two clips, 2026-12-11): still look under Objects, Others, "Purge into this object" before sending.
- Measured on the Christmas tree (2026-12-11, 63 g into the chute): Corhex's heavy-duty bag clip plate took 34 g for 7.5 g more on the plate, two of TuTu's regular 100 mm bag clips 30 g for 2.8 g more, the large BEVARA clip (thin above 6 mm) 20 g with two and 32 g with eight, for 58 g more. A longer clip takes more: on the second tree (61 g into the chute) two of TuTu's 100 mm clips left 32 g in the chute, two 150 mm 24 g, two 200 mm 18 g for 15 g more on the plate; "Purge into objects' infill" on top of "Purge into this object" changed nothing. Detail: battercad `downloaded/christmas-tree-family-names/SOURCE.md`, "Bag clips to take the flush".

## Send dialog

- Plate name, time and weight match the plate just sliced.
- Printer X2D 0.4 mm, and the plate type matches the plate on the bed (the slice assumed it).
- Each filament on the slot read in step 2.
- Flow Dynamics Calibration: On. Auto reuses the last value when the filament has not changed and can skip the measurement. On or Auto, Bambu Studio 2.9 measures M1 only and prints A1 on the filament's default value ("The auxiliary extruder will use the system default value"). When A1 prints a bed-face inlay or visible walls, tell the user, and offer a Flow Dynamics run for that filament from the Calibration tab.
- Nozzle Offset Calibration: Off when the plate prints on M1 alone. When it uses both nozzles: On for the first prints and after a hotend swap, Auto after that. Off only when the user ran High-Precision Nozzle Offset Calibration on the printer, since the firmware uses that data only with this option Off.
- Timelapse and Auto Bed Leveling are the user's choice; neither uses filament.

## Driving Bambu Studio

Computer use in background mode works: `request_access` for BambuStudio, then the `app_*` tools on `com.bambulab.bambu-studio`.

- Dialogs (filament sync, Send print job, notices) are separate windows: list them with `app_list_windows` and screenshot by `window_id`.
- A dropdown takes focus on a click but its menu stays shut in the background: step through the options with `app_key` up or down, then screenshot to confirm.
- Some dialogs refuse background clicks as another process's window: the "Not available" and "Unclosed Shell" notices, and the toggles in Send print job. Ask for full-screen control (`request_full_control`) and click them there, or ask the user to click.
- In full-screen control, the Claude window can sit over Bambu Studio unseen in screenshots and take a click meant for the app (Claude turns frontmost). Act on that area with the `app_*` tools, which reach the Bambu Studio window directly.
- The object list sits under Process: switch its toggle from Global to Objects (per-object settings stay off on the X2D, the list does not). Right-click a part for Change Filament; select several parts and use Set Filament for selected items.
- Meshes opened together (`open -a BambuStudio a.stl b.stl …`) ask "Load these files as a single object with multiple parts?": Yes keeps the pieces in register. "Object too small… millimeters as the default unit?" comes for a piece under about 9 mm³: answer No, because Yes reads the file as inches and scales it by 25.4.
- Slice plate (⌘R) slices the plate selected in Prepare (the blue box). In Preview, click the 3D view and press Down once per layer to bring the top handle to layer 1, zoom with `app_scroll` at the spot (negative `dy` zooms in), and use `app_zoom` for line detail; tell the user the view was left zoomed.
- An AMS slot's exact filament: Device tab, the eye icon at the foot of the slot opens Materials Setting with the preset name, colour code and the tag's serial. Close it with its window's close button.
- Setting fields (layer height, speeds) take `app_type` by `element_index` from `app_ax_find` role AXTextField, but the value does not commit in the background. For more than one or two settings, full-screen control is faster: triple-click the field, type, Tab.
- Stepping a filament preset dropdown past its last item opens the filament picker, a web window of another process that background tools cannot close: Cancel it in full-screen control.
- The Color Scheme dropdown in Preview opens on `app_click` but ignores a click on an item; an `app_drag` along the item picks it. The Filament scheme gives grams per filament as Model, Support, Purged and Tower.
- The reset arrow left of the process preset name drops every change back to the system preset.
- In a Save panel, the Go to Folder shortcut is refused: click through the column browser from the sidebar's "coding" favourite, triple-click the name field, type, Return.
- Call `app_release` when done so other sessions can capture the app.
