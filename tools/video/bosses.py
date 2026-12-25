"""Shorts about the redrawn bosses and charged shots, in story.py's style.
    python3 tools/video/bosses.py <out folder> [name ...]     add "pairs" first to rebuild the old-to-new wipes
The bot plays a level the same way every time, so an old and a new film of one fight match frame for frame."""
import json, os, sys
from concurrent.futures import ThreadPoolExecutor
import story
from story import OPEN, S, TITLE, OUT, run, song_at
LOW = 1370  # Under the fight and above the boss's name.
R = "rec_now/"
# name: (old film, new film, start, seconds, when the wipe starts, how long it takes)
WIPES = {"knight": ("rec_old/astral_knight_0", R + "astral_knight_flow_v3", 15.6, 4.8, 1.3, .6),
         "bellows": ("rec_old/ember_bellows_0", R + "ember_bellows_flow_v3", 14.2, 4.6, 1.3, .6),
         "imbalance": ("rec_old/fortress_imbalance_0", R + "fortress_imbalance_flow_v3", 39.4, 5.4, 1.5, .6)}
def wipe(item):
    name, (a, b, at, secs, w, d) = item; clean = "setpts=PTS-STARTPTS,scale=1080:1920,setsar=1,format=yuv420p"
    run("-ss", str(at), "-t", str(secs), "-i", f"{S}{a}.mp4", "-ss", str(at + w), "-t", str(secs - w), "-i", f"{S}{b}.mp4", "-f", "lavfi", "-t", str(secs), "-i", "color=white:s=10x1920:r=60",
        "-filter_complex", f"[0:v]{clean},trim=0:{w + d:.3f},fps=60,settb=1/60[a];[1:v]{clean},fps=60,settb=1/60[b];[a][b]xfade=transition=wiperight:duration={d}:offset={w}[x];[x][2:v]overlay=x='(t-{w})/{d}*1080-5':enable='between(t,{w},{w + d})'[v];"
        f"[0:a]atrim=0:{w + d}[p];[1:a]asetpts=PTS-STARTPTS[q];[p][q]acrossfade=d={d}[s]", "-map", "[v]", "-map", "[s]", *OUT, f"{S}story/wipe_{name}.mp4")
    json.dump({"song_at": song_at(b) - at}, open(f"{S}story/wipe_{name}.json", "w"))
def then(name, secs): w, d = WIPES[name][4:]; return [f"story/wipe_{name}", .3, secs, [[0, "*Before*"], [w + d / 2 - .3, "*After*"]]]
SHORTS = {
 "redrawn": dict(song="Vid03FlowV3", at=8.634, end_from=2.4, text_y=LOW, shots=OPEN + [
   TITLE[:3] + [[[0, "Then the bosses got\n*new art*", "cap", 1500]]], then("knight", 4.2), then("bellows", 4.2), then("imbalance", 4.8)]),
 "mirror_knight": dict(song="Vid03FlowV3", at=42.583, end_from=21.6, text_y=LOW, shots=OPEN + [TITLE,
   [R + "astral_knight", 16.1, 2.7, [[0, "His shield always\nfaces *you*"]]],
   [R + "astral_knight", 21.4, 3.2, [[0, "So shoot\n*the other way*"], [1.5, "The *portal* brings it\nround behind him"]]],
   [R + "astral_knight", 26.0, 2.2, [[0, "Can you\n*beat him?*"]]]]),
 "imbalance": dict(song="Vid03FlowV3", at=93.506, text_y=LOW, shots=OPEN + [TITLE,
   [R + "fortress_imbalance", 32.0, 3.0, [[0, "Half *ice*\nHalf *fire*"]]],
   [R + "fortress_imbalance", 42.2, 3.0, [[0, "Only *fire* hurts\nthe ice half"]]],
   [R + "fortress_imbalance", 46.7, 2.8, [[0, "Then it\n*splits in two*"]]],
   [R + "fortress_imbalance", 62.0, 2.8, [[0, "Can you\n*beat both?*"]]]]),
 "bellows": dict(song="Vid03FlowV3", at=63.801, text_y=LOW, shots=OPEN + [TITLE,
   [R + "ember_bellows", 12.6, 2.0, [[0, "His body\nis *iron*"]]],
   [R + "ember_bellows", 14.9, 2.6, [[0, "Only his *head*\nis weak"]]],
   [R + "ember_bellows", 17.7, 2.6, [[0, "So ride\nthe *steam*"]]],
   [R + "ember_bellows", 21.6, 2.8, [[0, "Can you\n*beat him?*"]]]]),
 "rootmother": dict(song="Vid03FlowV4", at=64.354, text_y=LOW, shots=OPEN + [TITLE,
   [R + "wilds_rootmother", 9.6, 2.6, [[0, "Living *bark*\ncovers her heart"]]],
   [R + "wilds_rootmother", 14.6, 2.4, [[0, "*Burn* it off"]]],
   [R + "wilds_rootmother", 28.4, 2.8, [[0, "Now hit\nher *heart*"]]],
   [R + "wilds_rootmother", 51.6, 2.4, [[0, "Can you\n*beat her?*"]]]]),
 "wyrm": dict(song="Vid03FlowV3", at=101.993, text_y=LOW, shots=OPEN + [TITLE,
   [R + "ember_wyrm", 15.0, 2.6, [[0, "He dives under\nthe *floor*"]]],
   [R + "ember_wyrm", 17.7, 2.0, [[0, "Only *ice*\nhurts him"]]],
   [R + "ember_wyrm", 20.0, 2.2, [[0, "But his fire\nmakes you *hot*"]]],
   [R + "ember_wyrm", 66.8, 2.6, [[0, "Can you\n*beat him?*"]]]]),
 "charged": dict(song="Vid03FlowV4", at=90.064, shots=OPEN + [TITLE,
   [R + "charged", 2.9, 2.6, [[0, "Hold it"], [1.0, "Now *let go*"]]],
   [R + "charged", 8.9, 2.6, [[0, "Get hot\nand it *burns*"]]],
   [R + "charged", 13.6, 3.0, [[0, "Get cold\nand it *freezes*"]]]]),
 "bosses": dict(song="Vid03FlowV3", at=110.48, text_y=LOW, shots=OPEN + [
   TITLE[:3] + [[[0, "It has *9 bosses*\nHere are 6", "cap", 1500]]],
   [R + "ember_bellows", 21.9, 1.6, [[0, "*The Bellows*"]]],
   [R + "astral_knight", 20.0, 1.6, [[0, "*The Mirror Knight*"]]],
   [R + "frost_minotaur", 18.0, 1.6, [[0, "*The Minotaur*"]]],
   [R + "ember_wyrm", 29.9, 1.6, [[0, "*The Magma Wyrm*"]]],
   [R + "astral_astronomer", 5.6, 1.6, [[0, "*The Astronomer*"]]],
   [R + "fortress_imbalance", 34.6, 2.6, [[0, "*The Imbalance*"], [1.3, "Can you\n*beat them all?*"]]]]),
}
if __name__ == "__main__":
    names = [n for n in sys.argv[2:] if n != "pairs"] or list(SHORTS)
    if "pairs" in sys.argv: list(ThreadPoolExecutor(3).map(wipe, WIPES.items()))
    story.SHORTS = SHORTS
    list(ThreadPoolExecutor(2).map(lambda n: story.make(n, sys.argv[1]), names))
