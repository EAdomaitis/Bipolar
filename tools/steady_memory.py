"""Stops the browser version filling the browser's memory, right after Godot has exported it. tools/build_web.sh runs it.
    python3 tools/steady_memory.py builds/web
As exported, everything sent to the graphics card gets a new number, and a number is never used twice. The page keeps a
list for each kind of thing, as long as the highest number so far. Every shape the game draws takes a few numbers each
frame, so after a long session those lists alone were gigabytes, and the browser stopped with "out of memory".
This gives a number back when its thing is deleted, as graphics drivers do."""
import re
import sys

path = f"{sys.argv[1]}/index.js"
text = open(path).read()
TABLES = {"buffers", "vaos", "textures", "framebuffers", "renderbuffers", "programs", "shaders", "queries", "syncs"}
OLD = "getNewId:table=>{var ret=GL.counter++;"
NEW = ("giveBack:(table,id)=>{if(id&&table[id]){table[id]=null;(table.spare=table.spare||[]).push(id)}},"
       "getNewId:table=>{if(table.spare&&table.spare.length)return table.spare.pop();var ret=GL.counter++;")
if text.count(OLD) != 1:
    sys.exit("Godot's index.js has changed: it numbers graphics in another way")
text = text.replace(OLD, NEW)
DELETED = re.compile(r"GL\.(\w+)\[id\]=null")
found = DELETED.findall(text)
if sorted(found) != sorted(TABLES):
    sys.exit(f"Godot's index.js has changed: it deletes {sorted(found)}")
text = DELETED.sub(r"GL.giveBack(GL.\1,id)", text)
open(path, "w").write(text)
print("The browser's graphics lists stay short")
