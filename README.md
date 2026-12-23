# MIDI Synthesizer, Looper, and VGA Keyboard Display
### Group: ShortCircuits
A MIDI synthesizer, looper, and VGA visualizer built in SystemVerilog for the UPduino 3.1. This is our ES4 final project.


## Description
 
A MIDI keyboard sends notes to the FPGA, which plays the matching tone on a speaker for as long as each key is held. When the record button is held down it loops the keys pressed, and releasing it replays the take as a continuous loop. A VGA monitor shows an on-screen 25-key keyboard. Keys light up as they are played, and each note leaves a bar that waterfalls down the screen, with its length showing how long the key was held. Live and looped notes are both displayed.

Various branches were utilized to work on different sections of this project. Reference table below to switch to branch with correct code.


## Branches
 
| Branch | What is in it |
|---|---|
| `main` | The original working prototype, where we had the looper and a single button working. Saved in main for reference when working on expansion. |
| `5-buttons` | Working five-button prototype. Buttons replace the MIDI keyboard, with a tone generator and looper. Used to as placeholder for demo when sharing the MIDI keyboard with another group. |
| `looper` | Development of the record and loop feature. |
| `keyboard-vga` | Working MIDI-VGA prototype. VGA output and on-screen keyboard with the falling-note waterfall. |
| `multiple-inputs-to-speaker` | Working branch when we all coded together. This had our initial ideas for connecting multiple inputs to a speaker. All other branches built off this. |
 
 
## Team
 
- Hande Naz Kavas
- Natalie Arai
- Cameron Griswold
- Bezawit Gessesse


## Hardware
 
- UPduino 3.1
- MIDI keyboard and MIDI shield, powered at 3.3 V
- Speaker
- Pushbutton for recording and for the 5-buttons version of our project
- VGA monitor
