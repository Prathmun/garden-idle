# Garden Idle

A cozy browser idle game. Grow a daisy garden, harvest its pollen, fend off the AFIDs (Artificial Flower Inevitable Destroyers), and hire a homesick snail who is very, very brave about wandering away from his box.

Plain JavaScript and canvas, with no build step and no dependencies.

## Play

The game uses ES modules, so it needs to be served over HTTP rather than opened as a file. From this folder, run:

```
python -m http.server 8765
```

Then open <http://localhost:8765>.

**Controls**
- Click grass, flowers and pollen to grow and harvest. Click the sky to plant a seed.
- Hover the shop tab on the right to buy upgrades.
- **D** toggles the debug panel. **Ctrl+R** resets your save.

## Develop

- `npm test` runs the headless test suite (Node 22 or later, no installs needed).
- Tuning dials live in `js/config.js`. Upgrade costs live in `UPGRADES` in `js/economy.js`.
- See [CLAUDE.md](CLAUDE.md) for how the code and notes are organised, and [CHANGELOG.md](CHANGELOG.md) for patch notes.

## Notes

Design docs, playtest notes and session records live alongside the code: per-version docs in the root, and playtests and sessions in `Sessions/`.

## License

[PolyForm Noncommercial 1.0.0](LICENSE.md). You're free to play, study, modify and share this game for any noncommercial purpose. Commercial rights are reserved by the author.
