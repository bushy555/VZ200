
all:
	tpasm text.asm -o intel z.intel && objcopy -I ihex z.intel -O binary z.bin

up:
	vz2wav -s 31488 -t 241 z.bin | play -

clean:
	rm -f z.bin z.intel
