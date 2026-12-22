This is a demonstration of a fully functioning Z80 disassembler, developed in
Z80 assembler, that fits in less than 1k!

The original files can be found at the link below. 

https://github.com/gp48k/z80-dis-tiny

This was part of trs8bit's 2023 competition to build the smallest Z80
disassembler. 

https://48k.ca/comp2023.html 

I took the code from Matt Boytim's final iteration and modified it slightly
so it could be assembled via the Telmark (tasm) assembler, which is my personal
preference. 

Usage
===== 

"z80dis" is the entry point. HL points to the location in memory to disassemble.
DE points to a string buffer to store the disassembled instruction. The string 
is terminated with a zero byte (00h) which makes it perfect for the VZ rom 
print string routines. On return, HL points to the next instruction in memory.  

Included is a demo harness that disassembles the first 100 bytes of the VZ rom. 

Recommended changes
===================

1. Print the instruction address in hex before decoding the opcode, followed 
by two spaces 

2. Remove the "$" prefix before the hex values, and just assume everything is 
hex 

Building a VZ file from the asm 
===============================

1. Open a dosbox session 
2. Enter the following instructions:

tasm -80 -b z80dis.asm
rbinary z80dis.obj z80dis.vz 

Potential uses 
==============

1. Build a cartridge that sits in the 2k space just above the DOS rom
(6000 - 67FF). Do not set the code to auto execute, it would be called by a 
A% = USR(A%) command, where A% is the start address. On return, A% points to
the next instruction. This would allow a harness to be built in BASIC. The
cartridge could also have a simple user interface built in asm that allows the 
user to enter the start & end address, and optionally send the output to a
printer. This would have been a killer app in 1984!
   
2. Write an extended basic string function that disassembles a memory location,
eg I$ = Z80DIS(A%). The routine could adjust the value of A% to point to the 
next instruction.      
     
