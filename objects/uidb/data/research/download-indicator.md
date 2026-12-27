# Research: a download in progress, with the sidebar closed (LibreWolf).

## Round 1 (2026-12-27): where it shows

With the sidebar closed and the address bar hidden at rest, nothing said that a file was coming down. Candidates, simulated over a page in dark and light: A, a ring button in the address bar (seen only when the bar is revealed); B, a 6 high `progress-bar` in the gap under the page; C, a card at the page's bottom right with the file, the percentage and the bar.

Decision (2026-12-27): C. Built in `rail.js` (`#lomo-download`): only while something downloads, a click opens the downloads panel. 
## Round 2 (2026-12-27): the end of a download

Candidates, simulated on the card in dark and light: A, "Completed" for 6 seconds, "Failed" until clicked; B, both stay until closed, with two icon buttons (open the folder or retry, and close); C, only failures show.

Decision (2026-12-27): B. One card per ended download (the last 3), above the progress card. A cancelled or paused download just leaves.
