# Test assets

Files here are for tests and tools only. The game's export presets leave this folder
out.

## speech_owl.mp3

- What: the first 8.9 seconds of "The Owl" by Edward Thomas, from LibriVox's Short
  Poetry Collection 222, section 26. It is the LibriVox intro, spoken by the reader.
- Source: https://archive.org/download/spc222_2112_librivox/spc222_owl_wt_64kb.mp3,
  item https://archive.org/details/spc222_2112_librivox
- License: public domain. Every LibriVox recording is in the public domain.
- Cut on 29 Nov 2026 at MP3 frame boundaries: bytes 2319 to 73999 of the source file,
  which leaves out the ID3 tag and the first two frames. One of those frames is the
  info frame that gives the length of the whole poem. MPEG-2 layer III, 22 050 Hz,
  64 kbit/s, mono.
- Used by: `tools/voice_speed/` (issue #115).
