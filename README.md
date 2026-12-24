# Word Chains
Current version: v0.8b

Word Chains is a word puzzle game made in Godot 4.8. In it you try to reach the target word by changing only one letter at a time. [Play it now on itch.io](https://chicken502.itch.io/word-chains)

![Game level example, static](ExampleImgs/wideshot.png)


## Credits
- Chicken502: Lead, Design, Programming, Music and Sound

- Splash screen made by Guhnahdahb, and you can check it out [here](https://guhnahdahb.itch.io/godot-splash-screen-gnd-pop)!

- Fonts used were [Zain](https://fonts.google.com/specimen/Zain) and [Font Awesome](https://fontawesome.com/)

- Flag Images from [kenny.nl](https://kenney.nl/assets/flag-pack)

- Dictionaries for spanish, german and french are from [xajkep's repo](https://github.com/xajkep/wordlists) while the dictionary for english is from [12dicts](https://wordlist.aspell.net/12dicts/)

## More about this project
This project was first started back in May of 2025, but once first published, it didn't receive any updates, although it was meant to. The old code can be viewed at https://github.com/Chiken502/Word-Chains. 
Then in late July of 2026, I decided to come back to this project and I completely reworked most of the code. Since then I've been slowly updating it when I can and hopefully I will finish it this time around. (I'm almost there!) 

So far the code base has been completely reworked, with completely new UI, effects, and music. Then I added more 400 new levels, a level select system, save files, daily puzzles, personal stat pages, a dynamic color swapping system, localization for 4 languages, and much more! Go check out the change log below to see everything!

<img src="ExampleImgs/example.gif" height="400" /> <img src="ExampleImgs/levelselect.png" height="400" /> <img src="ExampleImgs/settings.png" height="400"/>

#### The game can currently be played at https://chicken502.itch.io/word-chains

## License
- This project is under 'MIT' License

## Updates
### v0.8b, 12/24/26
- High Contrast Color Mode
- Click Mode; Click rather than drag letters
- Tons of new sound effects!
- Lots of Bug Fixes!

### v0.7b, 12/20/26
- Full language support (all the UI is translated)
- Fixed Daily and Timed Mode bugs
- Definitions Panel was reworked
- Changed Definitions API
- Added a proper loading screen before Daily Puzzle, with no wifi symbol 

### v0.6b, 11/12/26
- Added in language support for German, French, and Spanish (and of course English is still there) each with 400 puzzles, and daily puzzle modes as well
- Updated file save system
- Fixed some bugs regarding leaderboard submitting and loading
- Updated total puzzles completed stat format

### v0.51b, 11/1/26
- Fixed bug: file Loading causing level to not progress without going back to main menu
- Increased selection size of falling letters
- Added a highlight over letter that will be dragged

### v0.5b, 10/24/26
- Level Reset Button
- Timed Mode
- Dictionary look up feature
- GUI Scaling fix
- Revamped Credits Screen
- Rearranged main menu
- Stats Page
- Puzzle Generation Overhaul
- Complete Game Reset
- 200 New levels (bringing us to 400 not including daily puzzles)
- And lots of small bug fixes

### v0.4b, 9/24/26
- +200 New levels
- Daily puzzles
- Daily leaderboard
- Added difficulty system
- Added a Tutorial
- Added 2 new colors Teal and Green
- Added hint when a word isn't found in the dictionary
- Updated the boot splash art

### v0.3b, 9/6/26
- Linux and Windows builds
- 5 new levels
- Level select screen
- Game save changes

### v0.21b, 8/29/26
- Added fullscreen support
- Fixed settings icon color changing
- Fixed Phantom letter bug
- Added sound effects for the Godot splash screen

### v0.2b, 8/23/26
Complete overhaul of game including:
- Complete UI reworked
- Hints!
- All new sound effects and music

### v0.1b, 6/8/26
Initial beta release of Word Chains
- 15 Levels across three difficulties
- Basic functionality for changing letters and checking words
- Undo button implemented

## File Structure
Here is a little about how my organization system for this project works.
  ##### Audio
  Holds all audio files for SFX and music. Also has the Audio Bus Layout resource file.
  
  ##### Classes
  This folder contains code for custom Godot classes. Currently the only class is the ColorAgent which handles color changing scenes on load.

  ##### ExampleImgs
  This folder is purely for this README file and is not used by Godot in any way. In it you will find the game play photos above.

  ##### Flags
  This folder holds images for flags corresponding to languages that can be played in the game

  ##### Fonts
  Holds all font files for this game. This game uses Zain for all the text that you see, and it uses Font Awesome 7 for the icons.

  ##### Globals
  This folder holds all the important scripts that are auto loaded at the start of the game. These scripts can then be accessed through out the rest of the code base. This folder also holds the dictionaries that are used for determining if a word is valid, and all the puzzle files.

  ##### LetterImages
  This folder contains images for letters that was generated by a function in [this script](https://github.com/Chiken502/WordChains/blob/main/_Components/Scripts/falling_letter.gd). These images are then used to create the collision polys for each letter, so that they interact correctly.

  ##### Resources 
  This folder contains resource files, like svg icons (they are .txt for color changing reasons), theme resources, and label settings.

  ##### _Components
  This folder contains reused nodes, that aren't frames. These include falling letters, and level buttons. Stuff that needs to be instantiated during the game.

  ##### _Frames
  Frames are screens that are used in game. These include frames like settings, credits, main menu, ect.

  ##### _GameFrame
  The main game frame, holds extra scripts for the game frame.

  ##### Addons
  Contains addons used in the project.

  ##### Godot Splash PNGs
  This holds all the frames for the Godot splash screen at the start. This splash screen can be downloaded [here](https://guhnahdahb.itch.io/godot-splash-screen-gnd-pop) and was made by Guhnahdahb.

Notes: some files like `.import`, and `.uid` aren't really needed as they are generated by godot.

## Coming Soon(ish):
- Accessability Features
- All new sound effects and music!