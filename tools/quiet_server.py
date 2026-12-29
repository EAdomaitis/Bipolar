"""Shows the browser version for testing, without any sound.
    python3 tools/quiet_server.py builds/web 8060
The files stay as they are. Only the page it sends has the sound turned off."""
import http.server, os, sys

HUSH = b"""<script>
(() => {
	const connect = AudioNode.prototype.connect;
	AudioNode.prototype.connect = function (to, ...rest) {
		if (!(to instanceof AudioDestinationNode)) return connect.call(this, to, ...rest);
		if (!to.context.hush) {
			to.context.hush = to.context.createGain();
			to.context.hush.gain.value = 0;
			connect.call(to.context.hush, to);
		}
		connect.call(this, to.context.hush, ...rest);
		return to;
	};
	const play = HTMLMediaElement.prototype.play;
	HTMLMediaElement.prototype.play = function () { this.muted = true; return play.call(this); };
	window.isHushed = true;
})();
</script>"""


class Quiet(http.server.SimpleHTTPRequestHandler):
	def do_GET(self):
		path = self.translate_path(self.path)
		if os.path.isdir(path):
			path = os.path.join(path, "index.html")
		if not path.endswith(".html") or not os.path.exists(path):
			return super().do_GET()
		page = open(path, "rb").read().replace(b"<head>", b"<head>" + HUSH, 1)
		self.send_response(200)
		self.send_header("Content-Type", "text/html; charset=utf-8")
		self.send_header("Content-Length", str(len(page)))
		self.send_header("Cache-Control", "no-store")
		self.end_headers()
		self.wfile.write(page)

	def log_message(self, *_):
		pass


if __name__ == "__main__":
	os.chdir(sys.argv[1])
	http.server.ThreadingHTTPServer(("127.0.0.1", int(sys.argv[2])), Quiet).serve_forever()
