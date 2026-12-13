"""Procedural two-ring die and lettering for the existing 10-sided stamp."""
from PIL import Image,ImageDraw,ImageFont
import math,numpy as np
ink=Image.new('L',(768,768))
pen=ImageDraw.Draw(ink)
for radius,width in [(362,22),(318,6)]:
 points=[]
 for i in range(11):
  a=math.radians(31+36*i)
  points.append((384+radius*math.sin(a),384+radius*math.cos(a)))
 pen.line(points,fill=255,width=width,joint='curve')
for y in (286,482):
 pen.line([(156,y),(612,y)],fill=255,width=12)
for y in (204,564):
 for x,r in [(300,13),(384,25),(468,13)]:
  pen.polygon([(x-r,y),(x,y-r),(x+r,y),(x,y+r)],fill=255)
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',125)
pen.text((384,380),'PASSED',anchor='mm',font=font,fill=255)
rng=np.random.default_rng(438)
pigment=rng.uniform(.78,1.0,(768,768))
for n in (60,180):
 pigment*=np.asarray(Image.fromarray(np.uint8(rng.random((n,n))>0.045)*255).resize(ink.size,Image.Resampling.BILINEAR))/255
Image.fromarray(np.uint8(np.asarray(ink)*(.46+.54*pigment))).save('PASSED.png')
