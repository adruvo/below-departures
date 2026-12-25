# Licences of the recordings

The instruments of the game are played from free recordings. They are not in this repository: `fetch.py` downloads
exactly the files that `samples.json` names, at the commits below, and checks the checksum of every one. What is in the
repository are the scripts and the finished sounds in `assets/audio`.

Checked on 2026-12-24 at the licence file of each library, at these commits.

| Library | Used for | Files | Licence | Commit |
| --- | --- | --- | --- | --- |
| [VCSL](https://github.com/sgossner/VCSL) | mallets, bells, harp, glass, harmonica, recorder, psaltery, strumstick, thumb piano, balafon, electric piano, slit drum, percussion, wood | 438 | CC0 1.0 | c1ea7bcc |
| [Karoryfer Meatbass](https://github.com/sfzinstruments/karoryfer.meatbass) | double bass | 44 | CC0 1.0 | ac9e8595 |
| [Karoryfer Swirly Drums](https://github.com/sfzinstruments/karoryfer.swirly-drums) | drum set, brushes | 40 | CC0 1.0 | c40dafe0 |
| [FreePats Spanish Classical Guitar](https://github.com/freepats/spanish-classical-guitar) | guitar | 39 | CC0 1.0 | 6f4eb1b0 |
| [FreePats Upright Piano KW](https://github.com/freepats/upright-piano-KW) | piano | 30 | CC0 1.0 | 570f6c60 |
| [FreePats Button Accordion HN](https://github.com/freepats/button-accordion-HN) | accordion | 17 | CC0 1.0 | d70d1645 |

CC0 asks for no credit; the credits of the game name the libraries all the same.

Every sound of a machine, of the interface and of the airport is cut and mixed from these strokes by `machine.py`,
`interface.py`, `signals.py` and `tones.py`. The motors, the air, the planes, the beds (`beds.py`), the pads (`pads.py`) and
the voice of the announcements (`voice.py`) are computed: the voice is a formant synthesiser, no person was recorded and none
is imitated, and it speaks no language. No sound or melody of another game or record was used. All compositions are written
in `pieces/`, `night_songs.py`, `goal.py` and `film.py`.

The Python packages in `requirements.txt` make the files and are not part of the game.
