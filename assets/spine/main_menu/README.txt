TitleGame_parallax.json = TitleGame.json + 4 bone nhóm (không animate):
  layer_far     : sky, bird_1..6
  layer_midback : tentacle_right, tentacle_small, tentacle_big_left
  layer_mid     : ship (+ sail, logo, pennant là con của ship)
  layer_front   : wave_4_back, wave_3, wave_2, wave_1
Animation idle/intro giữ nguyên.
File vẫn là Spine 3.8.75: mở bằng Spine 4.x (File > Import Data) rồi Export lại
.json + atlas để import vào Godot 4 (spine-godot).
title_parallax.gd: ví dụ parallax theo chuột.

[Sửa lỗi import Spine 3.8.75] "Value cannot be converted to float: array" ở animation intro:
file gốc ghi curve dạng mảng "curve":[a,b,c,d]; Spine 3.8 cần "curve":a,"c2":b,"c3":c,"c4":d.
TitleGame_parallax.json và TitleGame_fixed.json (bản gốc đã sửa, không có bone nhóm) đã được sửa.
