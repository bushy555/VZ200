Richard Banks & Mark S --- List of text based games.
----------------------------------------------------
Arthurs day out
Ballyhoo
Cutthroats
Deadline
Enchanter
Hitchhikers Guide
Hollywood Hijinx
Infidel
Moonmist
Pirate Adventure
Planetfall
Plundered Hearts
README_disk_structure.txt
Seastalker
Sorcerer
The Leather Goddesses of Phobos
zork
Zork][



Jan 2022
=========
I had no idea about the VZ disk image file structure so I took a look at one and reproduced 
the general structure.  It was pretty simple and consists of (from memory, PC with the source 
code isn't turned on) IDAM block, then DAM block and the sector data along with checksum.  
Every track has an additional 16 0 bytes after it, not sure why, maybe flags for stepper phases?, 
but I left them all 0.

There aren't any files on the save and data disks.  There is a dummy directory entry in sector 0 
but that's just for disc identification.  The data is read and written via direct sector access.  
The storage area starts at track 0, sector 1.  For the data disk it is simply one contiguous block
of sectors.  For the save disk, each slot is 12288 bytes long and follows on from the final sector
of the last block.

The crude VZ file system writes a pointer to the next sector in a file in the last 2 bytes of the 
current sector, with the last sector in the file having 0:0.  The data and save game disks do not 
follow this.  The sectors to read / write are calculated as per below.  Since data starts at t0:s1 
the bam on these two disks is definitely not valid and should not be used by a quick copier that 
only copies allocated blocks.  A copier that simply reads sectors 0 to 15 on tracks 0 to 39 should 
be able to reproduce all 3 disks (vzork, data, save).

My code for the port handles the trs-80 DOS requests by using the FCB next record field, maintained 
by the interpreter for game IO but maintained by me for save IO.  Double that to get a 128 byte 
sector LBA add 1 to it to allow for the fake dir sector at 0:0, then convert that to track, sector 
and finally call the vz read / write routine twice to do the actual disk io and write or read the 
256 byte record that the interpreter expects trs-80 dos to handle.

The disk with vzork on it should be a normal VZ disk, including pointers at the end of the sectors, 
apart from the free space bitmap not being filled in, as it has to be and can be read by the DOS ROM
brun routine.

I think I built the images with a 2:1 sector interleave, was testing different interleaving for 
speed, but that shouldn't trip up any disc copy programs.

The reason for direct sector access is that the VZ native file structure, as I understand it 
described above, is completely unsuitable for random IO.  The file access would be linear from 
0 for each go, or require caching of the pointers either a pre-read of the entire file or cached 
as encountered during linear access.

============================

Nov 2022
=========
Regarding Mark S & R Banks VZ disc based games working on a BennVenn SD Loader:

From the horses (ie Mark's) mouth; If the SD reader emulates the VZ floppy system 
it might already work. The actual sector IO is done with bog standard ROM calls but 
the test for a disk being in the drive at all is written around the emulator's 
behaviour. Like other systems that are software based disk control the VZ's own ROM 
routines will stall indefinitely until the user presses an escape sequence on the 
keyboard if there isn't a disk present. The VZ ROM authors realised the issue and 
added the keyboard escape but it could also have been handled by setting up the floppy 
drive's peak detector to be a bit edgy so that it would produce random detections with 
no media. The VZEM emulator seems to fudge a away around this by sending 'idle' bits 
to the emulated FDC hardware. At worst I'd have to rewrite the disk inserted code, 
but that has to be done for a real floppy setup anyway.

If it does emulate the VZ floppy I can write a version to handle media detection on 
physical hardware better. Running the 2 disc games off a single drive is possible but 
with the low amount of sector cache on a 32k VZ will drive the user crazy with the 
amount of swapping at the boundary between the discs. It really needs banked RAM to 
cache it or 2 disk drives.

The bank switching isn't anything all that special. When the game starts up it does 
some write / bank select / verify tests to check if the VZEM banked RAM is present 
and sets a flag bit if it is. The disc sectors are direct mapped to RAM rather than 
using an intermediate translation table and there is a sector present bitmap so the 
sector routines can go to physical disc if the sector is not present in cache.


==================================

Apr 2026
The actual games themselves are turned into image files with a simple perl script since 
nothing needs to be changed. The real work was in manipulating the interpreter / runtime / 
what ever you want to call it program. I think we've dug up all the games that are capable 
of running on (in?) the VM the binary supports (it shipped with Hitchhiker's for the 
TRS-80 MI/III/IV), even the new game of Arthur's Day Out (?) by another person in the group. 
If there are any more VM compatible games written since then or ones we haven't come across 
so far they could be turned into images for the VZ too. There is a limit on how complex the 
game can be though. With only 32k of normal RAM max to play with on original unmodified 
hardware, and some of that not being accessible since the ROMs continue to operate and use 
some of it, it was a real squeeze to get enough free RAM to run all the games.



