"""Makes the browser version's sound cheaper, right after Godot has exported it. tools/build_web.sh runs it.
    python3 tools/calm_audio.py builds/web
As exported, Godot 4.8 without threads tells the page about sound 375 times a second, and again for every sound
effect. Each answer copies the whole sound buffer, not just the new part. That runs where the sound itself is made,
so phones crackle. This copies only what is new, and talks an eighth as often."""
import sys

web = sys.argv[1]
CHANGES = {
    "index.js": (
        # A view is sent with everything behind it. A slice is only itself.
        ('port.postMessage({cmd:"chunk",data:wbuf.subarray(0,tot_sent)})', 'port.postMessage({cmd:"chunk",data:wbuf.slice(0,tot_sent)})'),
        # On phones the shortest buffer is too short to be safe.
        ("(window.AudioContext||window.webkitAudioContext)(opts);GodotAudio.ctx=ctx;",
         '(window.AudioContext||window.webkitAudioContext)(matchMedia("(pointer: coarse)").matches?{latencyHint:"balanced",...opts}:opts);GodotAudio.ctx=ctx;'),
    ),
    "index.audio.worklet.js": (
        ("""				if (!this.threads) {
					this.port.postMessage({ 'cmd': 'read', 'data': chunk });
				}
			} else {
""", """				if (!this.threads) {
					this.unsaid = (this.unsaid || 0) + chunk;
					if (this.unsaid >= chunk * 8) {
						this.port.postMessage({ 'cmd': 'read', 'data': this.unsaid });
						this.unsaid = 0;
					}
				}
			} else {
				if (!this.threads && this.unsaid) {
					this.port.postMessage({ 'cmd': 'read', 'data': this.unsaid });
					this.unsaid = 0;
				}
"""),
    ),
    "index.audio.position.worklet.js": (
        ("""				const size = input[0].length * parameters['scale'][0];
				this.port.postMessage([parameters['id'][0], size]);
""", """				const id = parameters['id'][0];
				if (id !== this.id) {
					this.id = id;
					this.size = 0;
					this.count = 0;
				}
				this.size += input[0].length * parameters['scale'][0];
				if (++this.count === 8) {
					this.port.postMessage([id, this.size]);
					this.size = 0;
					this.count = 0;
				}
"""),
    ),
}
for name, changes in CHANGES.items():
    text = open(f"{web}/{name}").read()
    for old, new in changes:
        if text.count(old) != 1:
            sys.exit(f"Godot's {name} has changed: {old[:70]!r}")
        text = text.replace(old, new)
    open(f"{web}/{name}", "w").write(text)
print("The browser's sound is calmer")
