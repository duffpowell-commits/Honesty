"""python tone.py <in.npy> <out.png> [exposure] [denoise]: the bake's light, brought to screen range."""
import sys, numpy as np, cv2
a = np.load(sys.argv[1]).astype(np.float32); e = float(sys.argv[3]) if len(sys.argv) > 3 else 2.1; dn = float(sys.argv[4]) if len(sys.argv) > 4 else 3
x = np.clip(a, 0, None)*e; hi = x > .55; x[hi] = .55+.45*(1-np.exp(-(x[hi]-.55)/.45))
s = np.where(x <= .0031308, x*12.92, 1.055*np.power(np.maximum(x, 1e-6), 1/2.4)-.055)
g = s.mean(-1, keepdims=True); s = np.clip(g+(s-g)*float(__import__('os').environ.get('SAT', '.94')), 0, 1); im = (s*255+.5).astype(np.uint8)[..., ::-1].copy()
if dn: im = cv2.fastNlMeansDenoisingColored(im, None, dn, dn, 5, 11)
cv2.imwrite(sys.argv[2], im)
