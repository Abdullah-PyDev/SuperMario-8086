# Super Mario 8086 – Testing Report

**Project:** Super Mario 8086  
**Branch:** tests  
**Testing Date:** 12 December 2026

## Test Results

| Test No. | Test Name | Result | Observations |
|---|---|---|---|
| 1 | Title Menu | PASS almost| Menu navigation, selection wrapping, Controls screen, and Esc navigation worked correctly. F1 isnt working|
| 2 | Walk, Run and Jump | Fail |SHIFt +right key not causing it to move fast|
| 3 | Scrolling and Edges | PASS | Camera followed Mario smoothly during movement. Backward scrolling was prevented, and Mario stopped correctly at both world boundaries.|
| 4 | Coins | PASS |Mario successfully collected floating coins and coins from question-mark blocks. The coin counter increased by 1 and the score increased by 200 for each coin. |
| 5 | Mushroom | PASS |Mario successfully collected the mushroom and transformed from Small Mario into Super Mario. The score increased by 1000, and his position remained correctly aligned with the ground. |
| 6 | Bricks | PASS |Small Mario was unable to break bricks, while Super Mario successfully broke them into debris. The score increased by 50 after breaking a brick. |
| 7 | Stomp Chain | Not Tested | |
| 8 | Hurt as Super Mario | Not Tested | |
| 9 | Hurt as Small Mario | Not Tested | |
| 10 | Pit | Not Tested | |
| 11 | Clock Reaches Zero | Not Tested | |
| 12 | Koopa Shell | Not Tested | |
| 13 | 100 Coins | Not Tested | |
| 14 | Flagpole | Not Tested | |
| 15 | Pause | Not Tested | |
| 16 | Game Over | Not Tested | |
| 17 | Exit to DOS | Not Tested | |

## Issues Found

| Test No. | Issue | Status |
|Test no 2|SHIFT + RIGHT |NOT CAUSING TO WALK FAST|
| | | |

## Conclusion

Testing is pending. Results will be updated after executing all 17 test cases.