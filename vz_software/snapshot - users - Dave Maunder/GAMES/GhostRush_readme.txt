=============
; GHOST RUSH  -  VZ200 / VZ300  (Z80, MODE(1) 128x64, CSS0)
;
; Original 6809 game, idea and graphics : Paul Shoemaker for the TRS80 CoCo. 6809.
; MC-10 6803 port                       : Simon Jonassen (Invis) for the TRS80 MC10. 6803.
; VZ200 Z80 port                        : Dave (Bushy). Created from scratch in Z80. Has taken years.
;
; Intro screen's LYNDON91 music player by Lyndon Sharp, music tune example by Shiru.
; All graphics hand drawn, pixel by bloody pixel.
;
; Game Aim : Eat the pills, dodge the falling spikey thing, and later Pac-Man / Ms Pac-Man.
; Controls : SPACE or M to reverse the ghost's direction round the ring.
;
; Assemble : pasmo ghostrus.asm ghostrus.vz


Paul Shoemaker created Ghost Rush back in 2021-2022 for the TRS80 COCO (6809 cpu, 6847). Resolution 129x96.
Days later Simon Jonassen ported this to 6803 for the TRS80 MC10 computer (6803 cpu, 6847). Resolution 129x96.
Sometime shortly after I started from absolute scratch, plotting pixel by pixel to squash the height proportionally each 
of the graphic items for the VZ's 128x64 resolution.
I had a few attempts at creating the circle correctly in basic, before getting it proportioned correct, then dumped it out
as decimal data and copied it back in manually as defined bytes into the assembly listing.
Days were spent on this whilst at work on this --- not many people today can say that they get paid whilst 
writing z80 gaming code. Got to a point in 2023 where the intro was done, the ghost was spinning around the ring 
on the screen, and then I gave up and game deveopment just stopped.

Two plus years later and enter Dec 2026 heat wave weekend, another ~15 hours put in, and the game was finished off. Easy peasy as they say.

All credit to Paul Shoemaker and Simon Jonassen for their creations for the coco and mc10.


-dave.
