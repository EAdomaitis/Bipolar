#!/bin/sh
# make_lesson_copy.sh: makes builds/video_library/les, the copy of the game the lessons are filmed in: upright, without signs, and today's code.
R="$(cd "$(dirname "$0")/../../.." && pwd)"; G="$R/builds/video_library/les"; mkdir -p "$G"
rsync -a --delete --exclude builds --exclude .git --exclude .claude --exclude .godot "$R/" "$G/"
[ -d "$G/.godot" ] || cp -Rc "$R/.godot" "$G/.godot"
cd "$G" && python3 - <<'P'
import re
p="project.godot"; s=open(p).read()
for k,v in dict(viewport_width=540,viewport_height=960,window_width_override=1080,window_height_override=1920).items(): s=re.sub(rf"window/size/{k}=\d+",f"window/size/{k}={v}",s)
s=s.replace('window/stretch/aspect="expand"','window/stretch/aspect="keep"'); open(p,"w").write(s)
p="scripts/level/level_view.gd"; s=open(p).read(); assert "\t_draw_signs()\n" in s; open(p,"w").write(s.replace("\t_draw_signs()\n","\tpass\n",1))
p="scripts/level/scenery_backdrop.gd"; s=open(p).read()
s=s.replace("const SKY_DEPTH := 0.05",'var Z := float(OS.get_environment("SKY")) if OS.get_environment("SKY") != "" else 2.0\nconst SKY_DEPTH := 0.05',1).replace("func _ready() -> void:\n","func _ready() -> void:\n\tscale = Vector2(Z, Z)\n",1).replace("get_viewport_rect().size","(get_viewport_rect().size / Z)")
s=s.replace("-minf(scroll.x * SKY_DEPTH, size.x - view.x)","-clampf(scroll.x * SKY_DEPTH, 0.0, maxf(size.x - view.x, 0.0))"); open(p,"w").write(s)
P
/Applications/Godot.app/Contents/MacOS/Godot --headless --path "$G" --import > /dev/null 2>&1; echo "copy ready"
