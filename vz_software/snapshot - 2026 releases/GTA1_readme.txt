
VZ Driver – a GTA-style city driving game for the VZ200 / VZ300. 
32 x 32 rooms, 16 landmarks, day/night with headlights and fog.
							v1.7 Dec 2026. Claude & Dave.

VZ Driver is a top-down driving game in the spirit of the original Grand Theft Auto, 
written in Z80 assembly for the VZ200/VZ300 in the 256×192 high-resolution mode. 
You drive a car around a living city, grab cash, run missions and dodge the cops. 
The more trouble you cause, the more stars you get, and the harder the police come 
after you. You score by collecting cash and finishing missions: courier jobs, getaway 
runs and rampages, each against a time limit. Pedestrians wander the pavements and 
traffic follows the roads. A health bar and a wanted-star display run across the top 
of the screen, along with your sector, a car-class letter and an arrow pointing to 
your mission target.

The city is huge for an 8-bit machine: a 32 × 32 grid of screens, 1,024 in all. 
Drive off any edge through the gap in the wall and the next screen is built. 
The roads line up from screen to screen, and the blocks change as you go. 
Downtown has towers and plazas, the south-east is industrial, the north-east has lakes, 
the west is suburbs, and the rest is mixed. There are 16 landmark screens with 13 named 
places, including the Airport, Harbour, Stadium, Hospital, Bank, Prison, Casino, Car Yard 
and Police HQ. Their names appear along the bottom of the screen when you arrive. 

Press W for a map of the whole world that fills in as you explore and marks landmarks and 
your mission target. Missions send you across several screens, and cops chase you through 
the edges as well.

If you want a different car, drive into a car park, stop next to a parked one and press 
E to swap. Sports cars are fast, trucks are slow but tough, and the ordinary sedan sits 
in between. Each has its own look, with the sports car showing a racing stripe and the 
truck cargo ribs. The game also runs on a day and night cycle. At night the building 
roofs dim, the screen switches to white on black (256x192 CSS1), a light haze of fog dots 
settles over the roads, and your car's headlights throw dotted beams ahead of it. 
Day returns on its own after a few minutes (256x192 CSS0).

Keys:  Q      : gas·        	          A                  : brake/reverse 
       M or N : left·  		          comma or full stop : right 
       E      : steal a parked car        W                  : world map 
       S      : sound on/off              J                  : joystick (title screen) 
       ENTER  : quit to BASIC.

Technical notes: the game runs in the 32KB of a VZ300 with its 16KB expansion, from 
$7B00 to $F7FF. It uses a double-buffered screen with only the changed areas redrawn, 
and the whole world is generated from a few tables, so it costs almost no memory. 



; ==========================================================================
;  VZ DRIVER  -  top-down city driving game for the VZ200 / VZ300
;  Release 1.7  (32 x 32 rooms, 16 landmarks, day/night with headlights and fog)
;
;  Screen : Aus 256x192 mono (CSS0), three 2KB banks via OUT (32),28/29/30
;  RAM    : VZ300 16KB + 16KB expansion, the program starts at $7B00 (just above
;           the BASIC system area) and nothing is used above $F7FF.
;           No Ben Venn SD loader banks needed.
;  Origin : $7B00   (the .VZ file header is part of this source, see below)
;
;  Keys   : E = steal the parked car next to you (swap cars)
;           Q = gas   A = brake / reverse   M (or N) = left   , (or .) = right
;           W = world map (any key to go back; the game is paused)
;           J on the title screen enables joystick (port $2B, unverified)
;           S = sound on/off   ENTER = quit to BASIC (JP $1A19)
;
;  World  : 32 x 32 rooms, sectors 00..VV (two glyphs: column, row; 0-9 then
;           A-V).  Every room has the same road lattice, so roads line up
;           across room edges; what changes is the six city blocks in each
;           room.  They are not stored: GEN_ROOM makes them from the room's
;           coordinates (a 16 bit xorshift hash picks from a per-district
;           table: downtown, industry SE, lakes NE, suburbs W, mixed).
;           Drive off an edge through the gap in the wall and the next room
;           is built.  The HUD shows the sector and an arrow towards the
;           mission target.
;
;  Method : the room is built into MAP, rendered into BG (RAM).  Each frame
;           the rectangle around every car (old + new position) is restored
;           from BG into SH, the cars are drawn into SH with a mask, and only
;           those rectangles are copied to the real screen (bank aware).
