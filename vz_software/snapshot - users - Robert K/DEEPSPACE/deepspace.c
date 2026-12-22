/**************************************************************
*                                                             *
*    deepspace.c                                   	          *
*    z88dk Deepspace                                          *
*    Author: RobertK (RetroBertie@outlook.com)                *
*    Version 2022-05-23                                       *
*                                                             *
*    Cross-platform game for Z80-based machines               *
*    using the z88dk Compiler (www.z88dk.org)                 *
*    Based on the Atari 8-Bit type-in game                    *
*    written by Kemal Ezcan (1984)                            *
*                                                             *
**************************************************************/

#include <conio.h>
#include <sys/ioctl.h>	// required for querying system capabilites and for switching screen modes
#include <features.h>
#include <games.h>	// for virtual joystick control and sprites graphics

// Sound on the SMC-777 is partly broken so we disable it
// The Galaksija has 1-Bit sound over Tape output, but it is hardly usable because the
// screen gets blank when a sound is played, so this is included here for demonstration only.
#if ( defined(__HAVE_ONEBITSOUND) && !defined(__SMC777__) ) || defined(__GAL__) || defined(__SAM__)
	#define __MY_HAVE_ONEBITSOUND 1
#endif

// #if defined(__GALPLUSHIRES__) && !defined(__NOPSGSOUND__)
//#if ( defined(__GALPLUSHIRES__) || defined(__MULTI8__)  || defined(__MYVISION__) || defined(__SMS__) || defined(__EG2000__) ) && !defined(__NOPSGSOUND__)
#if ( defined(__HAVE_PSG_AY) || defined(__GAL__) ) && !defined(__NOPSGSOUND__)
	#if !defined(__PC6001__) && !defined(__PC88__) && !defined(__SPECTRUM__)	// disable PSG sound on a few problematic targets
		#define __MY_HAVE_PSGSOUND 1
	#endif
#endif

#if defined(__MY_HAVE_ONEBITSOUND)
	#include <sound.h>
#endif

#if defined(__MY_HAVE_PSGSOUND)
	#include "psg_fabrizio.h"
#endif

#if defined(__FOUR_BY_SIX_CHARACTERS__)
	#include <graphics.h>
#endif

#if defined(__PC88__)
	#include <arch/pc88.h>		// required for disabling the fn line at the bottom
#endif

// Define screen modes
// If no modes are defined here, then the system does not require any mode switching to display hires graphics
#if defined(__GALPLUSHIRES__) || defined(__VZ200__) || defined(__PC6001__) || defined(__SPC1000__) || defined(__Z9001_KRT__) || defined(__Z1013_KRT__)
	#define SCREEN_MODE_STANDARD 0
	#define SCREEN_MODE_GAME 1
#elif defined(__MSX__) || defined(__CPC__) || defined(__LASER500__) || defined(__COLECO__) || defined(__SMS__) || defined(__LM80C__) || defined(__EINSTEIN__) || defined(__BEE__) || defined(__PC88__) || defined(__MULTI8__) // BEE?
	#define SCREEN_MODE_STANDARD 0
	#define SCREEN_MODE_GAME 2 		// TMS9918 (MSX, PV-2000, etc.): 256x192; PC-8001: 640x200 bitmapped
#elif defined(__SMC777__)
	#define SCREEN_MODE_STANDARD 0
	#define SCREEN_MODE_GAME 5		// SMC-777: 40x25, 320x200
#elif defined(__MC1000__)
	// Dom: "The setting of the CSS flag is the same as the other MC6847 machines: 
	// add 32 to the mode number which will set the CSS bit and switch to the alternate colours."
	#define SCREEN_MODE_STANDARD 0
	#define SCREEN_MODE_GAME 33
#elif defined(__TIKI100__)
	#define SCREEN_MODE_STANDARD 1
	#define SCREEN_MODE_GAME 3 		// Tiki: 256x256
#elif defined(__SAM__)
	#define SCREEN_MODE_STANDARD 4
	#define SCREEN_MODE_GAME 2
#endif

#if defined(__MSX__)
	#pragma output nofileio		// we don't need any file I/O in this program, so we can save a few bytes here
#endif

#if defined(__P2000__) || defined(__ZX81__) || defined(__VZ200__) || defined(__EG2000__)
	#define USE_ANSI 1
#elif defined(__OSBORNE1__) || defined(__PACMAN__) || defined(__ATTACHE__) || defined(__QC10__) || defined(__DMV__)
	#define USE_NATIVE_CONSOLE 1 
#else
	#define USE_GENERIC_CONSOLE 1
#endif

#if defined(__PC88__) || defined(__PCW__) || defined(__MULTI8__)
	#define USE_FAT_PIX 1	// double pixels horizontally
#endif

// Some systems do not support clg()
#if defined(__ONDRA__)
	#define DO_NOT_USE_CLG 1
#endif

// On some systems, we disallow bringing the ship to a complete 
// standstill, otherwise the game would be too easy
// Especially on the CP/M targets with their lack of keyboard auto repeat
#if defined(__BONDWELL__) || defined(__BONDWELL2__) || defined(__EG2000__) || defined(__P2000__) || defined(__Z1013__) || defined(__Z9001__) || defined(__ATTACHE__) || defined(__EINSTEIN__)
	#define NO_SHIP_STOPPING 1
#endif

// Default Joystick number to be used, these need to be checked for each new target
#if defined(__ZX81__)
	#if !defined(__ZX81CURSORJOYSTICKDEFAULT__)	// Check compile parameter
		#define JOYSTICK_1 3	// QAOP-MN
	#else
		#define JOYSTICK_1 4	// Cursor, this is for Chroma Users
	#endif
	// #define JOYSTICK_2 4
	#define JOYSTICK_BUTTON_TRIGGER1 MOVE_FIRE1
	#define JOYSTICK_BUTTON_TRIGGER2 MOVE_FIRE2
#elif defined(__SPECTRUM__)
	// #define JOYSTICK_1 4	// Cursor
	#define JOYSTICK_1 6 // QAOP-MN
	// #define JOYSTICK_2 6
	#define JOYSTICK_BUTTON_TRIGGER1 MOVE_FIRE1
	#define JOYSTICK_BUTTON_TRIGGER2 MOVE_FIRE2
#elif defined(__ACE__)
	#define JOYSTICK_1 3
	// #define JOYSTICK_2 99 // -1
	#define ONLY_ONE_JOYSTICK_AVAILABLE 1
	#define JOYSTICK_BUTTON_TRIGGER1 MOVE_FIRE1
	#define JOYSTICK_BUTTON_TRIGGER2 MOVE_FIRE2
#elif defined(__VZ200__) || defined(__ONDRA__)
	#define JOYSTICK_1 3
	#define JOYSTICK_BUTTON_TRIGGER1 MOVE_FIRE1
	#define JOYSTICK_BUTTON_TRIGGER2 MOVE_FIRE2	
#elif defined(__BEE__) 
	#define JOYSTICK_1 1
	// #define JOYSTICK_2 3
	#define JOYSTICK_BUTTON_TRIGGER1 MOVE_FIRE1
	#define JOYSTICK_BUTTON_TRIGGER2 MOVE_FIRE2	
#elif defined(__ALPHATRO__) || defined(__LYNX__) || defined(__SUPER80__) || defined(__TRS80__) || defined(__HOMELAB__)	//  || defined(__AQUARIUS__)
	#define JOYSTICK_1 4	// 1
	// #define JOYSTICK_2 4
	#define JOYSTICK_BUTTON_TRIGGER1 MOVE_FIRE1
	#define JOYSTICK_BUTTON_TRIGGER2 MOVE_FIRE2	
#elif defined(__SVI__) || defined(__RX78__)
	#define JOYSTICK_1 1
	// #define JOYSTICK_2 6
	#define JOYSTICK_BUTTON_TRIGGER1 MOVE_FIRE1
	#define JOYSTICK_BUTTON_TRIGGER2 MOVE_FIRE2	
#elif defined(__VG5000__) || (defined(__SC3000__) && !defined(__SG1000__))
	#define JOYSTICK_1 6	// Cursor
	#define JOYSTICK_BUTTON_TRIGGER1 MOVE_FIRE1
	#define JOYSTICK_BUTTON_TRIGGER2 MOVE_FIRE2	
#elif defined(__SC3000__) && defined(__SG1000__)
	#define JOYSTICK_1 1	// Joystick 1
	#define JOYSTICK_BUTTON_TRIGGER1 MOVE_FIRE1
	#define JOYSTICK_BUTTON_TRIGGER2 MOVE_FIRE2	
#elif defined(__PV1000__) // Casio PV-1000
	#define JOYSTICK_1 0
	// #define JOYSTICK_2 1
	#define JOYSTICK_BUTTON_TRIGGER1 MOVE_FIRE1
	#define JOYSTICK_BUTTON_TRIGGER2 MOVE_FIRE2	
	#define JOYSTICK_BUTTON_SELECT MOVE_FIRE3	// Select
	// #define JOYSTICK_BUTTON_SELECT_BUTTONNUMBER 3	// For Intro Screen
#elif defined(__COLECO__) // ColecoVision or Bit-90
	#if !defined(__BIT90__)
		// ColecoVision
		#define JOYSTICK_1 1 // Joystick 1
		// #define JOYSTICK_2 2
		#define JOYSTICK_BUTTON_TRIGGER1 MOVE_FIRE1
	//	#define JOYSTICK_BUTTON_TRIGGER2 -1			
		#define JOYSTICK_BUTTON_SELECT MOVE_FIRE2	// Select
		// #define JOYSTICK_BUTTON_SELECT_BUTTONNUMBER 2	// For Intro Screen
	#else
		// Bit-90
		#define JOYSTICK_1 4	// Cursor
		// #define JOYSTICK_2 2
		#define JOYSTICK_BUTTON_TRIGGER1 MOVE_FIRE1
		#define JOYSTICK_BUTTON_TRIGGER2 MOVE_FIRE2			
	#endif
#elif defined(__GAMEBOY__) // Nintendo Gameboy
	#define JOYSTICK_1 0
	// #define JOYSTICK_2 1
	#define JOYSTICK_BUTTON_TRIGGER1 MOVE_FIRE1		// A 
	#define JOYSTICK_BUTTON_TRIGGER2 MOVE_FIRE2		// B 
	#define JOYSTICK_BUTTON_SELECT MOVE_FIRE3	// Select	
#elif defined(__MYVISION__) // Nichibutsu My Vision
	#define JOYSTICK_1 1
	// #define JOYSTICK_2 2
	#define JOYSTICK_BUTTON_TRIGGER1 MOVE_FIRE1
	// #define JOYSTICK_BUTTON_TRIGGER2 MOVE_FIRE2	
	#define JOYSTICK_BUTTON_SELECT MOVE_FIRE2	// Select
#elif defined(__VECTOR06C__) || defined(__GL__) // defined(__PENCIL2__) // Pencil 2: 4 = Cursor
	#define JOYSTICK_1 4
//	#define JOYSTICK_2 1
	#define JOYSTICK_BUTTON_TRIGGER1 MOVE_FIRE1
	#define JOYSTICK_BUTTON_TRIGGER2 MOVE_FIRE2
#elif defined(__Z80TVGAME__)
	#define JOYSTICK_1 1
	// #define JOYSTICK_2 2		// The z88dk wiki says that this is a single joystick system, but the Takeda emulator supports two??
	#define JOYSTICK_BUTTON_TRIGGER1 MOVE_FIRE1
//	#define JOYSTICK_BUTTON_TRIGGER2 -1
	#define JOYSTICK_BUTTON_SELECT MOVE_FIRE2	// Select
	// #define JOYSTICK_BUTTON_SELECT_BUTTONNUMBER 2	// For Intro Screen		
//#elif defined(__PACMAN__)	// PacMan-Hardware
//	#define JOYSTICK_1 1
//	// #define JOYSTICK_2 2
//	#define JOYSTICK_BUTTON_TRIGGER1 ...
//	// #define JOYSTICK_BUTTON_SELECT -1  // only 1-player start and 2-player-start button
#elif defined(__LASER500__)
	#define JOYSTICK_1 2	// QAOP-MN
//	#define JOYSTICK_2 1
	#define JOYSTICK_BUTTON_TRIGGER1 MOVE_FIRE1
	#define JOYSTICK_BUTTON_TRIGGER2 MOVE_FIRE2
#elif defined(__SPC1000__)
	#define JOYSTICK_1 5	// Cursor
//	#define JOYSTICK_2 2	// QAOP-MN
	#define JOYSTICK_BUTTON_TRIGGER1 MOVE_FIRE1
	#define JOYSTICK_BUTTON_TRIGGER2 MOVE_FIRE2
#elif defined(__BONDWELL__) || defined(__BONDWELL2__) || defined(__MYVISION__)
	#define JOYSTICK_1 1
	// #define JOYSTICK_2 2
	#define JOYSTICK_BUTTON_TRIGGER1 MOVE_FIRE1
	// #define JOYSTICK_BUTTON_TRIGGER2 MOVE_FIRE2	// not defined here...
	#define JOYSTICK_BUTTON_SELECT MOVE_FIRE2		// ...instead we use the second fire button for exit
#elif defined(__SMS__)
	#define JOYSTICK_1 1
	// #define JOYSTICK_2 2
	#define JOYSTICK_BUTTON_TRIGGER1 MOVE_FIRE1
	// #define JOYSTICK_BUTTON_TRIGGER2 MOVE_FIRE2	// not defined here...
	#define JOYSTICK_BUTTON_SELECT MOVE_FIRE2	 	// ...instead we use the start button for exit
#elif defined(__Z9001__) || defined(__Z1013__) || defined(__SAM__)
	#define JOYSTICK_1 3	// QAOP-MN
//	#define JOYSTICK_2 1	// Joystick 1
	#define JOYSTICK_BUTTON_TRIGGER1 MOVE_FIRE1
	#define JOYSTICK_BUTTON_TRIGGER2 MOVE_FIRE2
#else
	// default values, check for each new system
	#define JOYSTICK_1 1
	// #define JOYSTICK_2 2
	#define JOYSTICK_BUTTON_TRIGGER1 MOVE_FIRE1
	#define JOYSTICK_BUTTON_TRIGGER2 MOVE_FIRE2	
#endif


// Pause after a key press to avoid unwanted multiple keypresses
// Some systems are rather lame and need a shorter pause, while others are more responsive
#if defined(__LYNX__) || defined(__NASCOM__)
	#define DELAY_AFTER_KEYPRESS 20
#elif defined(__ZX81__) || defined(__ZX80__) || defined(__PC6001__) || defined(__EXCALIBUR64__)
	#define DELAY_AFTER_KEYPRESS 40
#elif defined(__PV1000__)
	#define DELAY_AFTER_KEYPRESS 50	
#elif defined(__GAL__)
	#define DELAY_AFTER_KEYPRESS 60
#elif defined(__SUPER80__) || defined(__KAYPRO83__) || defined(__SORCERER__) || defined(__EINSTEIN__) || defined(__ABC80__) || defined(__VECTOR06C__)
	#define DELAY_AFTER_KEYPRESS 100
#elif defined(__ALPHATRO__) || defined(__TRS80__)
	#define DELAY_AFTER_KEYPRESS 130
#elif defined(__SPC1000__) || defined(__GAMEBOY__) || defined(__HOMELAB2__)
	#define DELAY_AFTER_KEYPRESS 250
#elif defined(__Z1013__)
	#define DELAY_AFTER_KEYPRESS 300
#elif defined(__PC88__)
	#define DELAY_AFTER_KEYPRESS 400
#else
	// default value: OK for PV2000, Coleco, KC, Spectrum, VG5000, VZ200, Laser 500, etc.
	#define DELAY_AFTER_KEYPRESS 200
#endif

// On some systems we need to slow down gameplay
#if defined(__SPECTRUM__) || defined(__PENCIL2__) || defined(__BIT90__) || defined(__LM80C__)
	#define DELAY_GAME 10
#elif defined(__SPC1000__)
	// Movement gets erratic on the SPC-1000 with a lower delay value
	#define DELAY_GAME 25
#elif defined(__PC88__)
	#define DELAY_GAME 50
#endif

// To avoid the Sharp MZ run out of stack space - solution according to Dom: 
// "compiling with the atexit size removed - by default on the MZ that's taking up 64 bytes of stack"
// "For your case, I don't think there's any benefit in protecting that #pragma as just for the MZ - 
// I'm guessing you're not using atexit() so it might as well be 0 for all targets."
// #if defined(__SHARPMZ__)	// Sharp MZ
	#pragma output CLIB_EXIT_STACK_SIZE = 0
// #endif


// Text Constants
	
#define INTRO_LINE1 "** Deepspace **\n"

#if defined(USE_ANSI)
	#define INTRO_LINE1_BOLD "%c[1m   Deepspace   %c[27m\n"
	// #define INTRO_LINE1_INVERSE "%c[7m   Deepspace   %c[27m\n"
#else
	#define INTRO_LINE1_BOLD "%c2Deepspace%c3\n"
	// #define INTRO_LINE1_INVERSE "%cp   Deepspace   %cq\n"
#endif

#define INTRO_LINE2 "by RobertK (2022)\n\n"

#if defined(__Z80TVGAME__) || defined(__RX78__)
	#define INTRO_LINE21 "Original Atari 8-bit\nGame by Kemal Ezcan\n(1984)\n\n"
#elif defined(__P2000__)
	#define INTRO_LINE21 "Original Atari\n8-bit Game by\nKemal Ezcan (1984)\n\n"
#else
	#define INTRO_LINE21 "Original Atari 8-bit Game\nby Kemal Ezcan (1984)\n\n"
#endif

//	#if !defined(GAMES_H_NOT_AVAILABLE)
	#define INTRO_LINE3_HEADER "Controls: "		
	// For development purposes, we can show the joystick option number
//		#define INTRO_LINE3_CONTROLS "(%d) %s"		
	#define INTRO_LINE3_CONTROLS "%s"		
//	#else
//		#define INTRO_LINE3_HEADER "Controls: "
//		#define INTRO_LINE3_CONTROLS "QAOP - NM"
//	#endif

#define INTRO_LINE3A "\nSound: "

#define INTRO_LINE4 "\n\nPress...\n"

#if !defined(__INSTRUCTIONS_NOT_AVAILABLE__)
	#if !defined(__HAVE_KEYBOARD) //  defined(JOYSTICK_ONLY)
		#define INTRO_LINE5 "Up for Instructions\n"
	#else
		#define INTRO_LINE5 "I for Instructions\n"
	#endif
#endif

#if defined(__P2000__)
	#define INTRO_LINE6 "C to change\nControls\n"
#else
	#define INTRO_LINE6 "C to change Controls\n"
#endif

#if !defined(__HAVE_KEYBOARD)
	#define INTRO_LINE7 "Down to toggle Sound\n"
	#define INTRO_LINE8 "Trigger to start\n"
#else
	#define INTRO_LINE7 "S to toggle Sound\n"
	#if defined(__P2000__)
		#define INTRO_LINE8 "any other Key\nto start\n"
	#else
		#define INTRO_LINE8 "any other Key to start\n"
	#endif
#endif


#if !defined(__INSTRUCTIONS_NOT_AVAILABLE__)

	#if defined(__Z80TVGAME__) || defined(__RX78__) || defined(__P2000__)
		#define INSTRUCTIONS_LINE1 "Your spaceship is\n"
		#define INSTRUCTIONS_LINE2 "trapped inside a\n"
		#define INSTRUCTIONS_LINE3 "force field. Try to\n"
		#define INSTRUCTIONS_LINE4 "reach the fuel\n"
		#if defined(__P2000__)
			#define INSTRUCTIONS_LINE5 "station before you\nrun out of fuel,\nbut avoid the\ndeadly rocks.\n"					
		#elif defined(__RX78__)
			#define INSTRUCTIONS_LINE5 "station before you\nrun out of fuel, but\navoid the deadly rocks.\n"			
		#else
			#define INSTRUCTIONS_LINE5 "station before you\nrun out of fuel, but avoid the deadly\nrocks.\n"				
		#endif
	#else
		#define INSTRUCTIONS_LINE1 "Your spaceship is trapped\n"
		#define INSTRUCTIONS_LINE2 "inside a force field. Try to\n"
		#define INSTRUCTIONS_LINE3 "reach the fuel station before\n"
		#if defined(__GL__)
			// On systems with a 30 character screen (e.g. Genius Leader), we have to leave out the \n at the end
			#define INSTRUCTIONS_LINE4 "you run out of fuel, but avoid"
		#else
			#define INSTRUCTIONS_LINE4 "you run out of fuel, but avoid\n"
		#endif
		#define INSTRUCTIONS_LINE5 "the deadly rocks.\n"
	#endif
#endif

#if defined(__P2000__)
	#define SCORE_LINE "L:%d   S:%d"
	#define SCORE_LINE_HI "H:%d"
#elif defined(__Z80TVGAME__) || defined(__RX78__)
	#define SCORE_LINE "L:%d  Sc:%d"
	#define SCORE_LINE_HI "Hi:%d"
#elif defined(__KC__) || ( defined(__Z9001__) && !defined(__Z9001_KRT__) ) || defined(__X1__) || defined(__SMC777__) || defined(__EG2000__) || defined(__VG5000__)		// 40 column display, no bold
	#define SCORE_LINE "Ships: %d      Score: %d"
	#define SCORE_LINE_HI "Hi: %d"
#elif defined(__BONDWELL__) || defined(__ATTACHE__) || defined(__MULTI8__)
	#define SCORE_LINE "Ships: %d                           Score: %d"
	#define SCORE_LINE_HI "Hi: %d"
#else
	#define SCORE_LINE "Ships: %d   Score: %d"
	#define SCORE_LINE_HI "Hi: %d"
#endif

#define SCORE_TEXT "%d"
#define GAMEOVER_TEXT " GAME OVER "

#define SOUND_OFF     "Off       "
#define SOUND_ON_1BIT "On (1-Bit)"
#define SOUND_ON_PSG  "On (PSG)  "

#if defined(USE_ANSI)
	#define SCORE_LINE_BOLD "%c[1mShips: %d   Score: %d%c[27m"
	#define SCORE_LINE_HI_BOLD "%c[1mHi: %d%c[27m"
	#define SCORE_TEXT_BOLD "%c[1m%d%c[27m"
	#define GAMEOVER_TEXT_BOLD " %c[1mGAME OVER%c[27m "
#else	
	#if defined(__P2000__)
		#define SCORE_LINE_BOLD "%c2L:%d   S:%d%c3"
		#define SCORE_LINE_HI_BOLD "%c2H:%d%c3"
		#define SCORE_TEXT_BOLD "%c2%d%c3"
	#elif defined(__Z80TVGAME__) || defined(__RX78__)
		#define SCORE_LINE_BOLD "%c2L:%d  Sc:%d%c3"
		#define SCORE_LINE_HI_BOLD "%c2Hi:%d%c3"
		#define SCORE_TEXT_BOLD "%c2%d%c3"
	#elif defined(__PC88__) || defined(__BONDWELL2__)
		#define SCORE_LINE_BOLD "%c2Ships: %d                           Score: %d%c3"
		#define SCORE_LINE_HI_BOLD "%c2Hi: %d%c3"
		#define SCORE_TEXT_BOLD "%c2%d%c3"
	#elif defined(__GL__)
		#define SCORE_LINE_BOLD "%c2Ships: %d  Score: %d%c3"
		#define SCORE_LINE_HI_BOLD "%c2Hi: %d%c3"
		#define SCORE_TEXT_BOLD "%c2%d%c3"	
	#elif defined(__Z9001_KRT__) || defined(__LASER500__) || defined(__ONDRA__)		// 40 column display, bold
		#define SCORE_LINE_BOLD "%c2Ships: %d      Score: %d%c3"
		#define SCORE_LINE_HI_BOLD "%c2Hi: %d%c3"
		#define SCORE_TEXT_BOLD "%c2%d%c3"
	#else
		#define SCORE_LINE_BOLD "%c2Ships: %d   Score: %d%c3"
		#define SCORE_LINE_HI_BOLD "%c2Hi: %d%c3"
		#define SCORE_TEXT_BOLD "%c2%d%c3"
	#endif
	#define GAMEOVER_TEXT_BOLD " %c2GAME OVER%c3 "	
#endif

#if defined(__GL__) || defined(__VZ200__) || defined(__P2000__)
	#define CONTROLS_XPOS 10
	#define CONTROLS_YPOS 0
	#define SOUND_XPOS 7
	#define SOUND_YPOS 1
#elif defined(__Z80TVGAME__)
	#define CONTROLS_XPOS 10
	#define CONTROLS_YPOS 6
	#define SOUND_XPOS 7
	#define SOUND_YPOS 8
#elif defined(__RX78__)
	#define CONTROLS_XPOS 10
	#define CONTROLS_YPOS 7
	#define SOUND_XPOS 7
	#define SOUND_YPOS 8
#else
	#define CONTROLS_XPOS 10
	#define CONTROLS_YPOS 6
	#define SOUND_XPOS 7
	#define SOUND_YPOS 7
#endif

#if defined(__P2000__)
	#define LIVES_XPOS 2	// YPos is 0	
	#define SCORE_XPOS 8	// YPos is 0
	#define HISCORE_TEXT_XPOS 13
#elif defined(__Z80TVGAME__) || defined(__RX78__)
	#define LIVES_XPOS 2	// YPos is 0	
	#define SCORE_XPOS 8	// YPos is 0
	#define HISCORE_TEXT_XPOS 14
#elif defined(__KC__) || defined(__Z9001__) || defined(__X1__) || defined(__SMC777__) || defined(__EG2000__) || defined(__LASER500__) || defined(__ONDRA__) || defined(__VG5000__)	// 40 column display
	#define LIVES_XPOS 7	// YPos is 0	
	#define SCORE_XPOS 21	// YPos is 0
	#define HISCORE_TEXT_XPOS 29
#elif defined(__BONDWELL__) || defined(__BONDWELL2__) || defined(__PC88__) || defined(__ATTACHE__) || defined(__MULTI8__)
	#define LIVES_XPOS 7	// YPos is 0	
	#define SCORE_XPOS 42	// YPos is 0
	#define HISCORE_TEXT_XPOS 69
#elif defined(__GL__)
	#define LIVES_XPOS 7	// YPos is 0	
	#define SCORE_XPOS 17	// YPos is 0
	#define HISCORE_TEXT_XPOS 22
#else
	#define LIVES_XPOS 7	// YPos is 0	
	#define SCORE_XPOS 18	// YPos is 0
	#define HISCORE_TEXT_XPOS 23
#endif
#define GAMEOVER_TEXT_BLANK "           "	// printed above and below the game over text to clear the screen area	


#define FUEL_BAR_VISIBLE 1
#define FUEL_DECREASE_COUNTMAX 2

// Blank line for deleting the controls line on the intro screen before showing the new one 

#if defined(__GL__) || defined(__Z80TVGAME__) || defined(__RX78__) || defined(__P2000__)
	// On systems with a narrow screen we have to make this text shorter
	#define CONTROLS_BLANK "          "				// 10 characters
#else
	#define CONTROLS_BLANK "                     "	// 21 characters
#endif

#if defined(__VZ200__) || defined(__EG2000__) || defined(__BONDWELL__) || defined(__ACE__) || defined(__P2000__) || defined(__AQUARIUS__) || defined(__ALPHATRO__) || defined(__SHARPMZ__) || defined(__VG5000__) || ( defined(__Z1013__) && !defined(__Z1013_KRT__) ) || ( defined(__Z9001__) && !defined(__Z9001_KRT__) ) || ( defined(__GAL__) && !defined(__GALPLUSHIRES__) )
	#define LOW_RES 1
#endif

#if defined(LOW_RES)
	// On lower resolution systems, we reduce the maximum ship speed, and we draw fewer stars
	#define MOVEMENT_MAX 3
	#define STARS_COUNT 50
#else
	#define MOVEMENT_MAX 5
	#define STARS_COUNT 100
#endif


#if defined(__SMALL_SPRITES__)

	#define SHIP_WIDTH 7
	#define SHIP_HEIGHT 3

	#define ROCK_WIDTH 6
	#define ROCK_HEIGHT 3

	#define FUEL_WIDTH 4
	#define FUEL_HEIGHT 4

	#define ROCKCOUNT_MAX 25

	// Sprite Definitions
	const unsigned char sprite_ship[] = { 7, 3,
	  0x38 /* ..###... */,
	  0xee /* ###.###. */,
	  0x7c /* .#####.. */
	};
	const unsigned char sprite_ship_crashed[] = { 7, 3,
	  0xaa /* #.#.#.#. */,
	  0x44 /* .#...#.. */,
	  0xaa /* #.#.#.#. */
	};
	const unsigned char sprite_rock[] = { 6, 3,
	  0x58 /* .#.##... */,
	  0xec /* ###.##.. */,
	  0x50 /* .#.#.... */
	};
	const unsigned char sprite_fuel[] = { 4, 4,
	  0xf0 /* ####.... */,
	  0x90 /* #..#.... */,
	  0xb0 /* #.##.... */,
	  0xf0 /* ####.... */
	};

#else

	#define SHIP_WIDTH 14
	#define SHIP_HEIGHT 4

	#define ROCK_WIDTH 12
	#define ROCK_HEIGHT 6

	#define FUEL_WIDTH 8
	#define FUEL_HEIGHT 7

	#define ROCKCOUNT_MAX 50

	// Sprite Definitions

	const unsigned char sprite_ship[] = { 14, 4,
	  0x0f /* ....#### */,  0xc0 /* ##...... */,
	  0x3c /* ..####.. */,  0xf0 /* ####.... */,
	  0xff /* ######## */,  0xfc /* ######.. */,
	  0x0f /* ....#### */,  0xc0 /* ##...... */
	};

	const unsigned char sprite_ship_crashed[] = { 14, 5,
	  0x33 /* ..##..## */,  0x30 /* ..##.... */,
	  0x0c /* ....##.. */,  0xc0 /* ##...... */,
	  0xf0 /* ####.... */,  0x3c /* ..####.. */,
	  0x0c /* ....##.. */,  0xc0 /* ##...... */,
	  0x33 /* ..##..## */,  0x30 /* ..##.... */
	};

	const unsigned char sprite_rock[] = { 12, 6,
	  0x33 /* ..##..## */,  0xc0 /* ##...... */,
	  0xfc /* ######.. */,  0xf0 /* ####.... */,
	  0x3f /* ..###### */,  0xc0 /* ##...... */,
	  0xff /* ######## */,  0xf0 /* ####.... */,
	  0xf3 /* ####..## */,  0xf0 /* ####.... */,
	  0x3c /* ..####.. */,  0xc0 /* ##...... */
	};

	const unsigned char sprite_fuel[] = { 8, 7,
	  0xff /* ######## */,
	  0x81 /* #......# */,
	  0x9f /* #..##### */,
	  0x87 /* #....### */,
	  0x9f /* #..##### */,
	  0x9f /* #..##### */,
	  0xff /* ######## */
	};

#endif


unsigned int XScreenSize, YScreenSize;		// dimensions of the text display
int xMax, yMax;								// dimensions of the graphics display
int xLeftBorder, xRightBorder;				// left and right border of the inner playfield border
int yUpperBorder, yLowerBorder;				// upper and lower border of the inner playfield border

int joystickNumber;

int systemCapabilities;				// here we store the result of the capabilities query

int shipX, shipY;					// Coordinates of the ship
int shipMovementX, shipMovementY;	// Movement of the ship (e.g. shipMovementX=-1 means: ship is moving to the left by one pixel)

int numberOfShips;
int score;
int highscore;
int fuel;		// It shall take 20 seconds for the fuel to run out

int rockCount;
int rockX[ROCKCOUNT_MAX];
int rockY[ROCKCOUNT_MAX];
int fuelX, fuelY;
int shipXNew, shipYNew;

#if defined(__MY_HAVE_ONEBITSOUND) || defined(__MY_HAVE_PSGSOUND)
	int soundIsOn;
#endif

/* Function prototypes to avoid compiler warnings */
/* Removed again because these would make the game crash on the VZ200 and the EG2000 */
/*
void draw(int,int,int,int);
void drawb(int,int,int,int);
int getmaxx(void);
int getmaxy(void);
void plot(int,int);
void unplot(int,int);
void clg(void);
#if defined(USE_FAT_PIX)
	void gfx_set_fatpix(int);
#endif
*/
	
void myGotoXY(int x, int y)
{
	// moves the cursor to the specified x,y (column and row) 
	// text screen position for the next printk() command
	// This is the place for the platform-dependent 
	// implementation of this function.
    #if defined(__ZX81__) || defined(__ZX80__) // || defined(__SPECTRUM__)
		zx_setcursorpos(y,x);
	#elif defined(__FOUR_BY_SIX_CHARACTERS__)
		x_4x6 = x*4;
		y_4x6 = y*6;
	#elif defined(USE_NATIVE_CONSOLE)
		printk("\033=%c%c",y+32,x+32);
	#elif defined(USE_ANSI) || defined(USE_GENERIC_CONSOLE)
		gotoxy(x,y);
    #endif
}


void myCls()	// clear the screen 
{
#if defined(__PACMAN__)
	printk("%c",12);
	printk("\x0c");  // the "\x0c" (0x0c character) resets the cursor position to the top left corner
#elif defined(USE_NATIVE_CONSOLE)
	printk("\032");
#elif defined(__LYNXSTANDARDCONSOLE__)	// for the Camputers Lynx "rom printer" (when compiling without the generic console parameter)
	printk("%c",4);		// See page 62 of thy Lynx user manual
	clg();
#else
	printk("%c",12);
	printk("\x0c");  // the "\x0c" (0x0c character) resets the cursor position to the top left corner
//	#if defined(__Z9001__)
//		clg();
//	#endif	
#endif
}


unsigned int SpritesCollide(int x1, int y1, int width1, int height1, 
				   int x2, int y2, int width2, int height2) 
{
	// Returns 1 if sprites 1 and 2 overlap, else 0
	if ( x1>(x2-width1) && x1<(x2+width2) && y1>(y2-height1) && y1<(y2+height2) ) return 1; else return 0;
}


int MyDistance(int x1, int y1, int x2, int y2)
{
	// returns a very simple distance approximation
	return abs(x2-x1) + abs(y2-y1);	
}


void DrawPlayfield()		// Draws the play field
{
	int ok;
	
	myCls();	// Clear screen

	// Initial ship position at the centre of the screen
	shipX = xMax/2 - SHIP_WIDTH/2;
	shipY = ((yLowerBorder - yUpperBorder)/2) + yUpperBorder;
	
	shipMovementX = 0;
	shipMovementY = 0;
	
	drawb(0,yUpperBorder-2,xMax+1,yLowerBorder-yUpperBorder+5);	// outer border
	drawb(xLeftBorder,yUpperBorder,xRightBorder-xLeftBorder+1,yLowerBorder-yUpperBorder+1);			// inner border

	#if defined(FUEL_BAR_VISIBLE)
		draw(0,yMax,xMax,yMax);	// draw initial fuel bar
	#endif
		
	myGotoXY(0,0);
	if ((systemCapabilities & CAP_GENCON_BOLD)>0)	
	{
		printk(SCORE_LINE_BOLD,27,numberOfShips,score,27);
		myGotoXY(HISCORE_TEXT_XPOS,0);
		printk(SCORE_LINE_HI_BOLD,27,highscore,27);
	}
	else
	{
		printk(SCORE_LINE,numberOfShips,score);		
		myGotoXY(HISCORE_TEXT_XPOS,0);
		printk(SCORE_LINE_HI,highscore);
	}
	
	// Draw stars
	#if !defined(__NOSTARFIELD__)
		int dotX;
		int dotY;
		int i;	
		for (i=0;i<STARS_COUNT;i++)
		{
			dotX = rand() % (xRightBorder - xLeftBorder - 2) + xLeftBorder + 1;
			dotY = rand() % (yLowerBorder - yUpperBorder - 2) + yUpperBorder + 1;
			plot(dotX,dotY);
		}
	#endif

	putsprite (spr_xor, shipX, shipY, sprite_ship); /* initial drawing of the ship */

	rockCount=0;

	ok=0;
	while (ok<1)
	{
		// Randomly create new fuel coordinates
		fuelX = rand() % (xRightBorder - xLeftBorder - 3*FUEL_WIDTH) + xLeftBorder + FUEL_WIDTH;
		fuelY = rand() % (yLowerBorder - yUpperBorder - 3*FUEL_HEIGHT) + yUpperBorder + FUEL_HEIGHT;
		// Check whether fuel is not at the same position as the ship
		if (!SpritesCollide(shipX,shipY,SHIP_WIDTH,SHIP_HEIGHT,fuelX,fuelY,FUEL_WIDTH,FUEL_HEIGHT)) ok=1;
	}
	putsprite (spr_xor, fuelX, fuelY, sprite_fuel);
}


void WaitForUserInputToAdvance()
{
	// This function waits for user input
	// Depending on the system capabilities, it waits for keyboard input and/or the Joystick Trigger button to be pressed	
	#if defined(__ZX80__)
		fgetc_cons();
	#else			
		int pressedAdvance = 0;
		char c; // for keyboard input
		do
		{
//			#if !defined(GAMES_H_NOT_AVAILABLE)
				// check Joystick input
				if (joystick(joystickNumber) & JOYSTICK_BUTTON_TRIGGER1) pressedAdvance=1;	//  || (joystick(JOYSTICK_2) & MOVE_FIRE1))
//			#endif					
			// #if !defined(JOYSTICK_ONLY)
			#if defined(__HAVE_KEYBOARD)
				// Check Keyboard input
				if(kbhit()) 
				{
					c = getch();	// we read this character only to remove it from the keyboard input buffer
					pressedAdvance=1;
				}
			#endif
		} while (pressedAdvance==0);						
	#endif
		
}


void ShowIntroScreen()
{
	myCls();

	if ((systemCapabilities & CAP_GENCON_BOLD)>0)
		printk(INTRO_LINE1_BOLD,27,27);
	// else if ((systemCapabilities & CAP_GENCON_INVERSE)>0)
	//	printk(INTRO_LINE1_INVERSE,27,27);	
	else
		printk(INTRO_LINE1);
	
	printk(INTRO_LINE2);
	printk(INTRO_LINE21);
	
	#if defined(__VZ200__) || defined(__GL__) || defined(__P2000__) // defined(__GAMEBOY__)
		WaitForUserInputToAdvance();
		myCls();
	#endif	
	
	printk(INTRO_LINE3_HEADER);
//	#if !defined(GAMES_H_NOT_AVAILABLE)
		#if defined(__PV1000__)
			// Workaround until I find out why this system has a first joystick index of 0 while all others start at 1
	// For development purposes, we can show the joystick option number
	//		printk(INTRO_LINE3_CONTROLS, joystickNumber, joystick_type[joystickNumber]);			
			printk(INTRO_LINE3_CONTROLS, joystick_type[joystickNumber]);				
	// Workaround for the wrong joystick display name on the Colecovision
	#elif defined(__COLECO__) && !defined(__BIT90__)
		printk(INTRO_LINE3_CONTROLS, "Joystick 1");				
	#else
	// For development purposes, we can show the joystick option number
	//		printk("(%d) %s", joystickNumber, joystick_type[joystickNumber-1]);			
			printk(INTRO_LINE3_CONTROLS, joystick_type[joystickNumber-1]);				
		#endif
//	#else
//		printk(INTRO_LINE3_CONTROLS);	
//	#endif

	#if defined(__MY_HAVE_ONEBITSOUND) || defined(__MY_HAVE_PSGSOUND)
		printk(INTRO_LINE3A);
		switch(soundIsOn)
		{
			case 0:   printk(SOUND_OFF); break;
			case 1:   printk(SOUND_ON_1BIT); break;
			case 2:   printk(SOUND_ON_PSG); break;
		}
		printk("\n");		
	#endif	

	printk(INTRO_LINE4);
	
	#if !defined(__INSTRUCTIONS_NOT_AVAILABLE__)
		printk(INTRO_LINE5);
	#endif
	
	// Bee: Workaround for the the "Arrows + Space (256 TC)" problem, we disable controls selection on that target
//	#if GAME_DEVICES>1 && !defined(JOYSTICK_ONLY) && !defined(GAMES_H_NOT_AVAILABLE) && !defined(__BEE__)
	#if GAME_DEVICES>1 && defined(__HAVE_KEYBOARD) && !defined(__BEE__)
		printk(INTRO_LINE6);
	#endif

	#if defined(__MY_HAVE_ONEBITSOUND) || defined(__MY_HAVE_PSGSOUND)
		printk(INTRO_LINE7);
	#endif	

	printk(INTRO_LINE8);
	
}


#if !defined(__INSTRUCTIONS_NOT_AVAILABLE__)
void ShowInstructionsScreen()
{
	myCls();
	printk(INSTRUCTIONS_LINE1);
	printk(INSTRUCTIONS_LINE2);
	printk(INSTRUCTIONS_LINE3);
	printk(INSTRUCTIONS_LINE4);
	printk(INSTRUCTIONS_LINE5);
}
#endif


void Crashed()
{
	putsprite (spr_xor, shipX, shipY, sprite_ship); 	  		/* remove the ship by XORing at its current position */
	putsprite (spr_xor, shipX, shipY, sprite_ship_crashed); 	/* draw the crashed ship sprite */
	numberOfShips--;	
	myGotoXY(LIVES_XPOS,0);
	if ((systemCapabilities & CAP_GENCON_BOLD)>0)
		printk(SCORE_TEXT_BOLD,27,numberOfShips,27);
	else
		printk(SCORE_TEXT,numberOfShips);		
	
	#if defined(__MY_HAVE_ONEBITSOUND)
		if (soundIsOn==1)
			bit_fx2(7);	// 	Explosion Sound: bit_fx(3) or bit_fx2(7)
	#endif
	#if defined(__MY_HAVE_PSGSOUND)
		if (soundIsOn==2)
			_explosion_sound(440);
	#endif	
	msleep(1000);
}


void GotFuel()
{
	int newRockX;
	int newRockY;
	int ok;
	int i;

	putsprite (spr_xor, shipX, shipY, sprite_ship); 	  /* remove the ship by XORing at its current position */
	putsprite (spr_xor, fuelX, fuelY, sprite_fuel);		  /* remove fuel by XORing at its current position */

	// 1. randomly create new x,y coordinates for fuel and one additional rock
	// but check for collision with other sprites, repeat until ok
	if (rockCount<ROCKCOUNT_MAX)
	{
		ok=0;
		while (ok<1)
		{
			// Randomly create new rock coordinates
			newRockX = rand() % (xRightBorder - xLeftBorder - 3*ROCK_WIDTH) + xLeftBorder + ROCK_WIDTH;
			newRockY = rand() % (yLowerBorder - yUpperBorder - 3*ROCK_HEIGHT) + yUpperBorder + ROCK_HEIGHT;
			
			ok=1;
			// Check whether new rock position is ok
			for (i=0; i<rockCount; i++)
			{
			  // Check whether new rock overlaps with any of the existing rocks
			  // if (SpritesCollide(newRockX,newRockY,ROCK_WIDTH,ROCK_HEIGHT,rockX[i]+2,rockY[i],ROCK_WIDTH,ROCK_HEIGHT))
			  if (SpritesCollide(newRockX,newRockY,ROCK_WIDTH,ROCK_HEIGHT,rockX[i],rockY[i],ROCK_WIDTH,ROCK_HEIGHT))
			  {
				  ok=0;
				  i=rockCount+1;	// to exit the for loop
			  }
			  // If no rock is in our way...
			  if (ok>0)
			  {
				// Check whether the new rock is not at the same position as the ship
				// if (SpritesCollide(shipXNew,shipYNew,SHIP_WIDTH,SHIP_HEIGHT,newRockX,newRockY,ROCK_WIDTH,ROCK_HEIGHT)) ok=0;
				// Check whether the new rock has a minimum distance to the ship
				if (MyDistance(shipXNew,shipYNew,newRockX,newRockY) < (xMax/5) ) ok=0;				
			  }
			}
		}
		rockCount++;
		rockX[rockCount-1]=newRockX;
		rockY[rockCount-1]=newRockY;
		
		putsprite (spr_xor, newRockX, newRockY, sprite_rock);  /* draw the new rock */
	}
	
	ok=0;
	while (ok<1)
	{
		// Randomly create new fuel coordinates
		fuelX = rand() % (xRightBorder - xLeftBorder - 3*FUEL_WIDTH) + xLeftBorder + FUEL_WIDTH;
		fuelY = rand() % (yLowerBorder - yUpperBorder - 3*FUEL_HEIGHT) + yUpperBorder + FUEL_HEIGHT;
		
		ok=1;
		// Check whether fuel position is ok
		for (i=0; i<rockCount; i++)
		{
		  // Check whether fuel overlaps with any of the existing rocks
		  if (SpritesCollide(fuelX,fuelY,FUEL_WIDTH,FUEL_HEIGHT,rockX[i],rockY[i],ROCK_WIDTH,ROCK_HEIGHT))
		  {
			  ok=0;
			  i=rockCount+1;	// to exit the for loop
		  }
		  // If no rock is in our way...
		  if (ok>0)
		  {
		    // Check whether the new fuel is not at the same position as the ship
		    if (SpritesCollide(shipXNew,shipYNew,SHIP_WIDTH,SHIP_HEIGHT,fuelX,fuelY,FUEL_WIDTH,FUEL_HEIGHT)) ok=0;
		  }
		}
	}
	
	// 2. draw both fuel and new rock
	putsprite (spr_xor, shipXNew, shipYNew, sprite_ship);  /* draw the ship again */
	putsprite (spr_xor, fuelX, fuelY, sprite_fuel); 	   /* draw fuel at its new position */

	fuel = xMax; // reset fuel counter to full
	#if defined(FUEL_BAR_VISIBLE)
		draw(0,yMax,xMax,yMax);	// draw full fuel bar
	#endif

	#if defined(__MY_HAVE_ONEBITSOUND)
		if (soundIsOn==1)
			bit_fx(7);		// Got Fuel Sound
	#endif
	#if defined(__MY_HAVE_PSGSOUND)
		if (soundIsOn==2)
			ZAP_SOUND();
	#endif	
	
	score = score + 10;
	myGotoXY(SCORE_XPOS,0);
	if ((systemCapabilities & CAP_GENCON_BOLD)>0)		
		printk(SCORE_TEXT_BOLD,27,score,27);
	else
		printk(SCORE_TEXT,score);
	
}


int main()
{
    int i,j,x,y;
	int joyStatus; // for joystick input
	char c; // for keyboard input

	int pressedLeft;
	int pressedRight;
	int pressedUp;
	int pressedDown;
	int pressedTrigger;

	int endGame;
	
	int randomSeed;

	int fuelDecreaseCounter; 
	// clock_t clock_start;
	// clock_t clock_per = (clock_t) 1 * CLOCKS_PER_SEC;

	int key;
	int pressedStart;
	int pressedControls;
	int pressedSound;
	int pressedInstructions;
	int pressedExit;

	int crashDetected;
	int gotFuelDetected;
	
	int fuelDecreaseValue; // 2 or more, on higher resolution systems fuel shall decrease faster

	#if defined(__MSX__) || defined(__SVI__)
		// Disable click sound on the MSX
		// Found here:
		// https://www.msx.org/forum/development/msx-development/keyboard-click-sound-msx1
		#asm
		#if defined(__MSX__)
			ADDR_CLIKSW:   equ 0xf3db	;Key Press Click Switch 0:Off 1:On (1B/RW)
		#elif defined(__SVI__)
			ADDR_CLIKSW:   equ 0xfa02
		#endif
		ld a, 0
		ld (ADDR_CLIKSW), a     ; Key Press Click Switch 0:Off 1:On (1B/RW)
		#endasm
	#endif
	
	// Shall we switch to a specific screen mode for gameplay?
	#if defined(SCREEN_MODE_GAME)
		int mode;
		mode=SCREEN_MODE_GAME;
		console_ioctl(IOCTL_GENCON_SET_MODE, &mode);
	#endif
	
	#if defined(__PC88__)
		pc88_clearkey();	// disables the fn line at the bottom which is visible when the program was loaded from BASIC via tape
	#endif
	
	#if !defined(DO_NOT_USE_CLG)
		clg();  // activate graphics mode
	#endif	

	#if defined(USE_FAT_PIX)
		gfx_set_fatpix(1);	// doubles the pixels horizontally, which turns 640x200 into 320x200
	#endif
	
	#if defined(__ALPHATRO__)
		// The Alphatronic PC has foreground and background colour setting swapped (a bug?)
		textcolor(BLACK);
		textbackground(WHITE);	
	#elif !defined(__VZ200__) && !defined(__EG2000__) && !defined(__P2000__) // defined(__HAVE_COLOUR)
		textcolor(WHITE);
		textbackground(BLACK);
		// mycls();
	#endif
	
	#if defined(USE_GENERIC_CONSOLE)
		console_ioctl(IOCTL_GENCON_GET_CAPS, &systemCapabilities);
	#elif defined(__VZ200__)
		systemCapabilities = 0; // CAP_GENCON_BOLD | CAP_GENCON_FG_COLOUR | CAP_GENCON_BG_COLOUR | CAP_GENCON_INVERSE; // CHECK what is really available
	#else
		// e.g. P2000: no BG, FG or bold
		systemCapabilities=0;
	#endif
	
	// We disable bold text on the Bit-90 because it doesn't look good
	#if defined(__BIT90__)
		systemCapabilities = systemCapabilities & (255 ^ CAP_GENCON_BOLD);
	#endif
	
	joystickNumber = JOYSTICK_1;
	randomSeed=0;
	highscore = 0;	
	crashDetected = 0;
	gotFuelDetected = 0;
	
	#if defined(__Z9001__) || defined(__GAL__)
		soundIsOn=0;	// sound is off by default
	#elif defined(__MY_HAVE_ONEBITSOUND)
		soundIsOn=1;	
	#elif defined(__MY_HAVE_PSGSOUND)
		soundIsOn=2;
	#endif
	
	// Query graphics screen dimensions
	xMax=getmaxx();
	yMax=getmaxy();	
	// printf("\nxmax=%d, ymax=%d\n",xMax,yMax);	
	// fgetc_cons();
	#if defined(__EG2000__)
		yMax=95;	// On the EG2000, we get the yMax value 102. To make the game work an older models too, we set it to 96.
	#endif
	
	xLeftBorder = 2;
	xRightBorder = xMax-2;
	#if defined(__SHARPMZ__) || defined(__AQUARIUS_80x48__) || ( defined(__Z1013__) && !defined(__Z1013_KRT__) ) || ( defined(__Z9001__) && !defined(__Z9001_KRT__) )
		yUpperBorder = 4;	
	#elif defined(__BONDWELL__) || defined(__ALPHATRO__) || defined(__ACE__) || defined(__AQUARIUS__) || defined(__VG5000__) || ( defined(__GAL__) && !defined(__GALPLUSHIRES__) )
		yUpperBorder = 5;
	#elif defined(__VZ200__) || defined(__EG2000__) || defined(__P2000__)
		yUpperBorder=8;
	#elif defined(__BIT90__)
		yUpperBorder = 11;	// to move the line from the bottom of the status line text
	#else
		yUpperBorder = 10;
	#endif
	
	#if defined(FUEL_BAR_VISIBLE)
		yLowerBorder = yMax-4;	
	#else
		yLowerBorder = yMax-2;
	#endif
	
	// the higher the resolution, the faster fuel shall decrease
	// 
	#if (defined(__AQUARIUS__) && !defined(__AQUARIUS_80x48__))
		fuelDecreaseValue = 3; // instead of 2
	#elif defined(__BONDWELL__) // || defined(__EG2000__)
		fuelDecreaseValue = 4; // instead of 3
	#elif defined(__BIT90__) || defined(__PENCIL2__) || defined(__PRIMO__) || ( defined(__GAL__) && !defined(__GALPLUSHIRES__) )
		fuelDecreaseValue = 5; // instead of 4; Galaksija low-res instead of 2
	#elif defined(__KC__) || defined(__SMC777__) || defined(__X1__) || defined(__HGMC__) || defined(__ONDRA__) || defined(__SPC1000__)
		fuelDecreaseValue = 6; // instead of 5; HGMC instead of 4; SPC1000: instead of 4
	#elif defined(__PC88__)
		fuelDecreaseValue = 7;
	#elif defined(__GL__) || defined(__MULTI8__) || defined(__LASER500__)
		fuelDecreaseValue = 8; // GL: instead of 4, Laser 500 and Multi8 instead of 5
	#elif defined(__PC6001__)
		fuelDecreaseValue = 10; // PC-6001: instead of 4
	#elif defined(__GALPLUSHIRES__)
		fuelDecreaseValue = 11;		// sprite movement on the Galaksija Plus is currently very slow
	#else
		// Default speed
		if (xMax<100)
			fuelDecreaseValue = 2;
		else
			fuelDecreaseValue = xMax/100 + 2;
	#endif

	//  printk("\nxMax %d, decr: %d\n",xMax, fuelDecreaseValue);
    //  WaitForUserInputToAdvance();
	
	#if defined(__SPECTRUM__)
		// On the ZX Spectrum, we switch to 32 column mode because the default 64 column mode is barely readable on a CRT TV
		printk("%c%c",1,32);
		// Set text colour to white on black
		textcolor(WHITE);
		textbackground(BLACK);
	#elif defined(__BIC__) || defined(__SMC777__) || (defined(__PMD85__) && defined(__COLORACE__))
		// on some systems, we need to set the colours to white on black
		textcolor(WHITE);
		textbackground(BLACK);
	#elif defined(__ZX80__)
		gen_tv_field_init(0);	// has to be called once for screen-refreshing on the ZX80
	#elif defined(__VZ200__)
	  // this makes the cursor invisible on the VZ200 / Laser 210
	  #asm
	  di
	  #endasm
	#endif
	
	#if defined(__MY_HAVE_ONEBITSOUND)
		bit_open();		// 	Initialize 1-Bit Sound
	#endif
	
	do
	{
		// Intro Screen
		ShowIntroScreen();

		pressedStart=0;
		pressedControls=0;
		pressedSound=0;
		pressedInstructions=0;
		pressedExit=0;
		// Wait for Intro Screen User Input
		do
		{	

			// Keyboard Input
			#if defined(__HAVE_KEYBOARD)
				#if defined(__ZX80__)
						c=fgetc_cons();
				#else
					// Check Keyboard input
					if(kbhit())
					{
						c = getch();
				#endif
						if (c=='x' || c=='X')
							pressedExit=1;
						else if (c=='c' || c=='C')
							pressedControls=1;
						else if (c=='s' || c=='S')
							pressedSound=1;
						else if (c=='i' || c=='I')
							pressedInstructions=1;
						else 
						{	// printk("\nPressed %d button",c);
							// msleep(1000);
							#if defined(__SPECTRUM__)
								if (c!=13) pressedStart=1;
							#else
								pressedStart=1;
							#endif
						}
				#if !defined(__ZX80__)
					}
				#endif
			#endif
			
			// Bee: Workaround for the the "Arrows + Space (256 TC)" problem, we disable controls selection on that target
			#if GAME_DEVICES>1 && defined(__HAVE_KEYBOARD) && !defined(__BEE__)
				if (pressedControls!=0)
				{
					joystickNumber++;
					if (joystickNumber>GAME_DEVICES) joystickNumber=1;
					#if defined(__ZX81__)
						if (joystickNumber==1 || joystickNumber==2) joystickNumber=3;	// Workaround for ZX81: skip the problematic Joysticks Kempston and ZXPand
					#elif defined(__SPECTRUM__)
						if (joystickNumber==5) joystickNumber=6;	// Disable the problematic Fuller Joystick on the Spectrum
					#elif defined(__Z1013__)
						if (joystickNumber==1) joystickNumber=3;	// Skip practic 1/1988 Joysticks 1 and 2 as long as they are not working
					#endif				
					myGotoXY(CONTROLS_XPOS,CONTROLS_YPOS);									
					printk(CONTROLS_BLANK);
					myGotoXY(CONTROLS_XPOS,CONTROLS_YPOS);		
//					printk("(%d) %s", joystickNumber, joystick_type[joystickNumber-1]);
					printk(INTRO_LINE3_CONTROLS, joystick_type[joystickNumber-1]);
					pressedControls=0;
					msleep(DELAY_AFTER_KEYPRESS);	// wait a little before awaiting the next keyboard input
				}
				
			#endif

			#if !defined(__INSTRUCTIONS_NOT_AVAILABLE__)
				if (pressedInstructions!=0)
				{
					// Instructions Screen
					ShowInstructionsScreen();
					
					pressedInstructions=0;
					
					WaitForUserInputToAdvance();
					
					msleep(250);
					ShowIntroScreen();	
				}
			#endif

			#if defined(__MY_HAVE_ONEBITSOUND) || defined(__MY_HAVE_PSGSOUND)
			if (pressedSound!=0)
			{
				// if (soundIsOn>0) soundIsOn=0; else soundIsOn=1;
				soundIsOn++;
				#if !defined(__MY_HAVE_ONEBITSOUND)
					if (soundIsOn==1) 
					{
						#if defined(__MY_HAVE_PSGSOUND)					
							soundIsOn=2;
						#else
							soundIsOn=0;
						#endif
					}
				#endif				
				#if !defined(__MY_HAVE_PSGSOUND)
					if (soundIsOn>1) soundIsOn=0;
				#endif				
				if (soundIsOn>2) soundIsOn=0;
				
				myGotoXY(SOUND_XPOS,SOUND_YPOS);									
				switch(soundIsOn)
				{
					case 0:   printk(SOUND_OFF); break;
					case 1:   printk(SOUND_ON_1BIT); break;
					case 2:   printk(SOUND_ON_PSG); break;
				}
				
				pressedSound=0;
				msleep(DELAY_AFTER_KEYPRESS);	// wait a little before awaiting the next keyboard input
			}
			#endif				
			
			// Joystick Input
			// #if !defined(GAMES_H_NOT_AVAILABLE)
				if (joystick(joystickNumber) & JOYSTICK_BUTTON_TRIGGER1) pressedStart=1;
		
				// On Joystick-only systems, the Instructions are chosen by moving the stick up
				#if !defined(__HAVE_KEYBOARD)
					//  printk("Test2 Joy %d has status %d\n",joystickNumber, joystick(joystickNumber));	
					if (joystick(joystickNumber) & MOVE_UP) pressedInstructions=1;
					if (joystick(joystickNumber) & MOVE_DOWN) pressedSound=1;
				#endif

			// #endif

			// we use this counter to every time get a different random seed value,
			// depending on how long it took until the user pressed a button
			randomSeed++;
			if (randomSeed>32766) randomSeed=0;	// reset counter to avoid overflow
			
	
		} while(pressedStart==0 && pressedExit==0);

					
		if (pressedExit!=0)
		{
			myCls();
			return 0;
		}
	
		srand(randomSeed);
		
		// Workaround for Philips P2000 - screensize() currently returns wrong values for this target (64x25 instead of 40x24)
		#if defined(__P2000__)
			XScreenSize=20;
			YScreenSize=11;
		// Workaround for Sam Coupe - screensize() currently returns wrong values for this target (64x22 instead of 32x22)
		#elif defined(__SAM__)
			XScreenSize=32;
			YScreenSize=22;
		#elif defined(__VZ200__)
			XScreenSize=32;
			YScreenSize=11; // or 10?
		#elif defined(__EG2000__)
			XScreenSize=40;
			YScreenSize=16; // ?		
		#elif defined(__MTX__)		// screensize() currently returns 80 columns
			XScreenSize=32;
			YScreenSize=24;
		#elif defined(__EINSTEIN__)
			XScreenSize=32;			// not 40
			YScreenSize=24;
		#else
			screensize(&XScreenSize, &YScreenSize);  // determine screen size
		#endif

 // printf("\nXScreenSize=%d, YScreenSize=%d\n",XScreenSize,YScreenSize);	
 // fgetc_cons();
 
		numberOfShips = 3;
		score = 0;
		endGame = 0;
		
		/* round restart loop */
		while(numberOfShips>0 && endGame==0)
		{

			fuel = xMax;
			fuelDecreaseCounter=0;
			// clock_start = clock();
			
			DrawPlayfield();
			
			while (endGame==0 && crashDetected==0)			// Main Game Loop
			{		
				pressedLeft=0;
				pressedRight=0;
				pressedUp=0;
				pressedDown=0;
				pressedTrigger=0;
				
				// #if !defined(GAMES_H_NOT_AVAILABLE)		
					// Check virtual joystick input
					joyStatus = joystick(joystickNumber);
					
					if (joyStatus & MOVE_DOWN)	//  || (joystick(JOYSTICK_2) & MOVE_DOWN)
						pressedDown=1;
					else if (joyStatus & MOVE_UP)	//  || (joystick(JOYSTICK_2) & MOVE_UP)
						pressedUp=1;
					else if (joyStatus & MOVE_RIGHT)	//  || (joystick(JOYSTICK_2) & MOVE_RIGHT)
						pressedRight=1;
					else if (joyStatus & MOVE_LEFT)	//  || (joystick(JOYSTICK_2) & MOVE_LEFT)
						pressedLeft=1;
				#if defined(JOYSTICK_BUTTON_TRIGGER2)
					// else if ((joyStatus & JOYSTICK_BUTTON_TRIGGER1) || (joystick(JOYSTICK_2) & JOYSTICK_BUTTON_TRIGGER1) || (joyStatus & JOYSTICK_BUTTON_TRIGGER2) || (joystick(JOYSTICK_2) & JOYSTICK_BUTTON_TRIGGER2))
					else if ((joyStatus & JOYSTICK_BUTTON_TRIGGER1) || (joyStatus & JOYSTICK_BUTTON_TRIGGER2))
				#else
					else if (joyStatus & JOYSTICK_BUTTON_TRIGGER1)	//  || (joystick(JOYSTICK_2) & JOYSTICK_BUTTON_TRIGGER1)
				#endif
						pressedTrigger=1;
					#if defined(JOYSTICK_BUTTON_SELECT)
					// trigger 2 (select button on consoles)
					else if (joyStatus & JOYSTICK_BUTTON_SELECT)	// || (joystick(JOYSTICK_2) & JOYSTICK_BUTTON_SELECT)
						endGame=1;
					#endif
				// #endif

				#if defined(__HAVE_KEYBOARD)
//				#if defined(__ZX80__)
//						c=fgetc_cons();
//				#else
					// Check Keyboard input
					if(kbhit())
					{
						c = getch();
//				#endif
						if (c=='x' || c=='X')		// Exit to Menu screen
							endGame=1;
						else if(c=='u' || c=='U')	// Pause
						{
							msleep(300);
							WaitForUserInputToAdvance();
						}
		/*
						#if defined(GAMES_H_NOT_AVAILABLE)
						// on targets without games.h joystick support, we have to check the remaining input also directly via keyboard
						else if (c=='q' || c=='Q')
							pressedUp=1;
						else if (c=='a' || c=='A')
							pressedDown=1;
						else if (c=='o' || c=='O')
							pressedLeft=1;
						else if (c=='p' || c=='P')
							pressedRight=1;
						else if (c=='m' || c=='M' || c=='n' || c=='N')
							pressedTrigger=1;
						#endif
		*/
//				#if !defined(__ZX80__)
					}
//				#endif
				#endif

				if (shipMovementX!=0 || shipMovementY!=0) fuelDecreaseCounter++;
				if (fuelDecreaseCounter>FUEL_DECREASE_COUNTMAX)	
				// if ((clock() - clock_start) > clock_per)
				{
					fuelDecreaseCounter=0;
					// clock_start = clock();
					fuel=fuel-fuelDecreaseValue;
					if (fuel<-1)
					{
						// crash
						crashDetected=1;
					}
					else
					{
						#if defined(FUEL_BAR_VISIBLE)
							undraw(fuel+1,yMax,fuel+fuelDecreaseValue,yMax);
						#endif
					}			
				}
				
				// TESTING
				/*
				myGotoXY(0,0);
				if (pressedLeft>0) printk("left ");
				if (pressedRight>0) printk("right ");
				if (pressedUp>0) printk("up ");
				if (pressedDown>0) printk("down ");
				if (pressedLeft==0 && pressedRight==0 && pressedUp==0 && pressedDown==0) printk("     ");
				*/
				// TESTING 2
				/*
				myGotoXY(0,0);
				printk("movx=%d , movy=%d ",shipMovementX,shipMovementY);					
				*/
				
				#if !defined(NO_SHIP_STOPPING)
					if (pressedLeft>0 && shipMovementX>(MOVEMENT_MAX*-1)) shipMovementX--;		
					if (pressedRight>0 && shipMovementX<MOVEMENT_MAX) shipMovementX++;
					if (pressedUp>0 && shipMovementY>(MOVEMENT_MAX*-1)) shipMovementY--;
					if (pressedDown>0 && shipMovementY<MOVEMENT_MAX) shipMovementY++;
				#else
					// This is for systems without keyboard auto-repeat
					// We disable stopping the ship completely to make
					// the game more difficult
					if (pressedLeft>0 && shipMovementX>(MOVEMENT_MAX*-1))
					{
						if (shipMovementY==0 && shipMovementX==1)
							shipMovementX=-1;
						else	
							shipMovementX--;		
					}
					if (pressedRight>0 && shipMovementX<MOVEMENT_MAX)
					{
						if (shipMovementY==0 && shipMovementX==-1)
							shipMovementX=1;
						else	
							shipMovementX++;		
					}
					if (pressedUp>0 && shipMovementY>(MOVEMENT_MAX*-1))
					{
						if (shipMovementX==0 && shipMovementY==1)
							shipMovementY=-1;
						else	
							shipMovementY--;		
					}
					if (pressedDown>0 && shipMovementY<MOVEMENT_MAX)
					{
						if (shipMovementX==0 && shipMovementY==-1)
							shipMovementY=1;
						else	
							shipMovementY++;		
					}
				#endif
				
				if (shipMovementX!=0 || shipMovementY!=0)	// Move ship?
				{
					
					if ((shipMovementX<0 && shipX<=(xLeftBorder+1)) || (shipMovementX>0 && shipX>=(xRightBorder-(SHIP_WIDTH+1))))
					{
						shipMovementX=shipMovementX*-1;
						#if defined(__MY_HAVE_ONEBITSOUND)							
							if (soundIsOn==1) 
								bit_fx4(2);	// Hit Border Sound
						#endif
						#if defined(__MY_HAVE_PSGSOUND)
							if (soundIsOn==2)
								_ping_sound(440);
						#endif	
					}				
					if ((shipMovementY<0 && shipY<=(yUpperBorder+1)) || (shipMovementY>0 && shipY>=(yLowerBorder-(SHIP_HEIGHT+1))))
					{
						shipMovementY=shipMovementY*-1;
						#if defined(__MY_HAVE_ONEBITSOUND)							
							if (soundIsOn==1)
								bit_fx4(2);	// Hit Border Sound
						#endif
						#if defined(__MY_HAVE_PSGSOUND)
							if (soundIsOn==2)
								_ping_sound(440);
						#endif							
					}
					
					// Calculate new ship coordinates
					shipXNew = shipX + shipMovementX;
					shipYNew = shipY + shipMovementY;			
					
					// Check for crash
					if (crashDetected<1)
					{
						for (i=0; i<rockCount; i++)
						{
						  if (SpritesCollide(shipXNew,shipYNew,SHIP_WIDTH,SHIP_HEIGHT,rockX[i],rockY[i],ROCK_WIDTH,ROCK_HEIGHT))
						  {
							  crashDetected=1;
							  i=rockCount+1;
						  }
						}
						gotFuelDetected=0;
						if (SpritesCollide(shipXNew,shipYNew,SHIP_WIDTH,SHIP_HEIGHT,fuelX,fuelY,FUEL_WIDTH,FUEL_HEIGHT))
						{
							gotFuelDetected=1;
						}
					}
					
					if (crashDetected>0)
					{
						Crashed();
					}
					else
					{						
						if (gotFuelDetected>0)
						{
							GotFuel();
						}
						else
						{
							putsprite (spr_xor, shipXNew, shipYNew, sprite_ship); /* xor the sprite at the new position */
							putsprite (spr_xor, shipX, shipY, sprite_ship); 	  /* remove the remains of the sprite at the old position*/
						}
						
						// Set new ship coordinates
						shipX=shipXNew;
						shipY=shipYNew;
						msleep(30);
					}
				}

			#if defined(DELAY_GAME)
				msleep(DELAY_GAME);  // slow down gameplay
			#endif
			
			}
	
			if (crashDetected>0)
			{				
				crashDetected=0;
				if (numberOfShips<1)
				{
					x=(XScreenSize/2)-6;
					y=YScreenSize/2;
					myGotoXY(x,y-1);
					printk(GAMEOVER_TEXT_BLANK);
					myGotoXY(x,y);
					if ((systemCapabilities & CAP_GENCON_BOLD)>0)	
						printk(GAMEOVER_TEXT_BOLD,27,27);
					else
						printk(GAMEOVER_TEXT);						
					myGotoXY(x,y+1);
					printk(GAMEOVER_TEXT_BLANK);
					if (score>highscore) highscore=score;
					WaitForUserInputToAdvance();
				}								
			}
	

		}	// End of Round Restart loop
			
	} while(pressedExit==0);

	#if defined(__MY_HAVE_ONEBITSOUND)
		bit_close();	// Terminate 1-Bit Sound
	#endif
		
	
	// Switch back to the default text mode
	#if defined(SCREEN_MODE_STANDARD)
		mode = SCREEN_MODE_STANDARD;
		console_ioctl(IOCTL_GENCON_SET_MODE, &mode);		
	#endif
	
	myCls();
    return 0;

}
