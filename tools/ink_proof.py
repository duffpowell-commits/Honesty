"""Combine synchronized 1280 × 1120 Godot renders. No time remapping."""
from pathlib import Path
import sys
import subprocess
from PIL import Image, ImageDraw, ImageFont

src = Path(sys.argv[1])
dest = Path('ink')
frames = {30: 'Blank', 63: 'Contact', 100: 'Lifted'}
proof = Image.new('RGB', (1456, 916), '#151d26')
font = ImageFont.truetype('DejaVuSans-Bold.ttf', 25)
draw = ImageDraw.Draw(proof)
cmd = ['ffmpeg', '-y', '-v', 'error', '-f', 'rawvideo', '-s', '720x1280',
       '-pix_fmt', 'rgb24', '-framerate', '30', '-i', '-', '-c:v', 'libx264',
       '-threads', '3', '-crf', '17', '-pix_fmt', 'yuv420p', '-movflags', '+faststart',
       str(dest / 'stamp.mp4')]
with subprocess.Popen(cmd, stdin=subprocess.PIPE) as proc:
    for n in range(133):
        frame = Image.new('RGB', (720, 1280), '#151d26')
        with Image.open(src / f'side{n:03}.png') as side:
            frame.paste(side.crop((40, 240, 1000, 1088)).resize((720, 636), Image.Resampling.LANCZOS))
        with Image.open(src / f'top{n:03}.png') as top:
            frame.paste(top.crop((260, 456, 980, 1092)), (0, 644))
        proc.stdin.write(frame.tobytes())
        if n in frames:
            x = list(frames).index(n) * 488
            draw.text((x+16, 13), f'{n:03}    /    {frames[n]}', font=font, fill='white')
            proof.paste(frame.resize((480, 854), Image.Resampling.LANCZOS), (x, 56))
    proc.stdin.close()
    assert proc.wait() == 0
proof.save(dest / 'contact.jpg', quality=96)
