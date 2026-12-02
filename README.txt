Sony RSV Recovery for Windows x64

1. Copy the event RSV to a computer drive. Keep the card and original footage.
2. Double-click Recover.exe. Paste the path to the copy and press Enter.
3. If prompted, supply an original, playable MP4 from the same Sony camera,
   ideally another take from the event. Match the recording format, frame
   rate, resolution and audio settings. If you need to shoot a reference,
   use a spare card.
4. The recovered MP4 appears beside the copy. Allow extra free space for
   that output. For a 25 GB input, aim for 30 GB free after copying.
5. Review picture, end time and audio sync in your editor. A first-frame
   check cannot establish that every frame and audio sample survived.

PowerShell example, from the extracted tool folder:
.\Recover.exe "D:\Event\C0001.RSV" "D:\Event\C0002.MP4" "E:\Recovered\Event.mp4"

The optional third argument is a new MP4 path in an existing directory.
Existing outputs are protected. The tool reads the RSV and reference and
writes a temporary file on the output drive before publishing the result.
All footage stays on your computer.

Requires Windows PowerShell and ffmpeg.exe / ffprobe.exe on PATH.
If the program reports they are missing, run:
winget install --id Gyan.FFmpeg -e
Then reopen the terminal.

Includes the upstream 64-bit Windows Untrunc engine, build 87a5d92.
License: engine/COPYING.txt
Source: https://github.com/anthwlock/untrunc/tree/87a5d92
Windows builds: https://github.com/anthwlock/untrunc/releases

