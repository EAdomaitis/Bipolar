# Bipolar — Release plan
Draft 0.1 | 2026-12-23 | Proposed by Claude. SpankyMcCracken decides.

## Where it goes
| Place | When | Why |
|---|---|---|
| **spankylabs.com/play** | First | Our own home: free, in the browser, no download. The website brief already plans for it. |
| **itch.io** | Same week | Free to list. Players find games there, and it can take optional payments. It asks us to say AI was used. |
| **Steam** | Later, once the level editor works | The biggest audience, but it has a listing fee and one real first impression. |

**AI is allowed on Steam.** Valve asks developers to declare AI-made art, music and other content that players see
or hear. The store page then shows it. AI help with writing code does not need declaring. So the website is a
choice, not the only option.

## Money
- The game is always free. Tips and the site's $1 votes are optional.
- A card payment costs about 30 cents plus 2.9%, so roughly a third of a single $1 is lost. The website plan's
  answer is to load $5 and spend it as five votes.

## The finish line: version 0.1, "Tutorial Island"
Small, finished and public beats big and unfinished. This version is what already exists, made solid:
the six Tutorial Island levels, time trials with ghosts, the music page and the Experimental Arena.
**No new features until it is out.**

1. **Playtest.** SpankyMcCracken plays all six levels and says what feels wrong. Then publish SpankyMcCracken's times.
2. **Web version.** `tools/build_web.sh` builds it into `builds/web`. It works (2026-12-23): it waits for a click,
   has no Quit button, hears the music, and runs at 120 frames a second in a Chrome-type browser on an M3 Pro Mac.
   Still to test: Safari, Firefox, an ordinary laptop, and a controller.
3. **Music rights.** Done (2026-12-24). MinkyBoodle said yes to using "Rebalance 2", and SpankyMcCracken is on a paid
   Suno plan, which covers the Flow songs and the covers.
4. **Three to five people who have never seen it** play while someone watches and says nothing. Fix what stops them.
5. **Open the code.** The website requires it. Both brothers agree to LICENSE-ASSETS.md, then we check the
   repository for anything private before making it public.
6. **Release.** Website, itch.io, the trailer and one post, all on the same day.

## After that
- **0.2 to 0.4:** Ember Sanctum as one finished level, then pickups, lava and more enemies.
- **0.5: the level editor.** "Make something I can't beat" becomes real. This is the moment for Steam.
- **1.0:** all four worlds, bosses, and a home for players' levels.

## Hosting
- **The game is at spankylabs.com/play**, on GitHub Pages, from the SpankyLabs/spankylabs.com repository (`play/game`).
  GitHub refuses any file over 100 MB. On phones the page opens the game by itself, so it fills the screen.
- **The first download is about 56 MB** (2026-12-25): the game with its art and Rebalance 2, and Godot itself. The other
  songs are 3 to 6 MB each and load one at a time, each before its turn. They are the same files, with no loss in quality.
- **Leaderboards and shared levels** are in the website's own database (Supabase). The game only calls the functions in the
  website's `supabase/010_game_online.sql`. After adding levels, their floors for impossible times go in that file's list.
- **The AI guide** is `docs/level-guide.md`, filled in by `tools/level_guide.gd` and copied to `play/make/` on the website.
- Cloudflare Pages refuses any single file over 25 MB, so it cannot host the build as it is. Options: another host,
  showing the itch.io version inside our page, or building a smaller Godot.
- Use the single-threaded web export, which needs no special server settings.
- itch.io's browser limits are 500 MB in total, 200 MB for one file and 1,000 files. We are far below them.

## Sources (checked 2026-12-23)
- Steam and AI: https://partner.steamgames.com/doc/gettingstarted/contentsurvey
- itch.io payments: https://itch.io/docs/creators/payments and browser games: https://itch.io/docs/creators/html5
- Suno rights: https://help.suno.com/en/categories/550145
- Cloudflare limits: https://developers.cloudflare.com/pages/platform/limits
- Godot audio on the web: https://docs.godotengine.org/en/4.8/tutorials/audio/audio_buses.html
