"""Generates every logo asset from one set of path data. Needs: fonttools, pillow, rsvg-convert."""
import os, subprocess
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
EMERALD,DEEP,IVORY,GOLD,CHAR='#174B3B','#102F27','#F5F1E7','#C7AE78','#202522'
# Symbol, 512 grid: an open mushaf, its pages lifting, under an eight-point juz star (rub el hizb).
LEFT="M248 236C204 196 146 188 92 204C81 207 76 215 76 226L76 368C76 380 84 385 94 382C146 370 204 380 248 414Z"
RIGHT="M264 236C308 196 366 188 420 204C431 207 436 215 436 226L436 368C436 380 428 385 418 382C366 370 308 380 264 414Z"
BACK_LEFT="M248 204C214 160 164 140 112 142C103 142 98 148 98 157L98 180C152 172 206 184 248 212Z"
BACK_RIGHT="M264 204C298 160 348 140 400 142C409 142 414 148 414 157L414 180C360 172 306 184 264 212Z"
STAR="M256.0 66.0L270.1 80.1L289.9 80.1L289.9 99.9L304.0 114.0L289.9 128.1L289.9 147.9L270.1 147.9L256.0 162.0L241.9 147.9L222.1 147.9L222.1 128.1L208.0 114.0L222.1 99.9L222.1 80.1L241.9 80.1Z"
BACK_ALPHA=0.55
def symbol(page,accent):
    front=f'<path d="{LEFT}"/><path d="{RIGHT}"/>'
    back=f'<path d="{BACK_LEFT}"/><path d="{BACK_RIGHT}"/>'
    return f'<g fill="{page}" fill-opacity="{BACK_ALPHA}">{back}</g><g fill="{page}">{front}</g><path d="{STAR}" fill="{accent}"/>'
def text(s,weight,size,track,x,y,fill,center=False):
    f=TTFont(f'assets/fonts/PlusJakartaSans-{weight}.ttf'); gs=f.getGlyphSet(); cm=f.getBestCmap(); k=size/f['head'].unitsPerEm
    w=sum(gs[cm[ord(c)]].width*k+track for c in s)-track
    if center: x-=w/2
    out=[]
    for c in s:
        g=gs[cm[ord(c)]]; p=SVGPathPen(gs); g.draw(TransformPen(p,(k,0,0,-k,x,y))); out.append(p.getCommands()); x+=g.width*k+track
    return f'<path d="{"".join(out)}" fill="{fill}"/>', w
def svg(name,w,h,body,bg=None):
    b=f'<rect width="{w}" height="{h}" fill="{bg}"/>' if bg else ''
    open(f'assets/brand/{name}.svg','w').write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{b}{body}</svg>')
def png(name,px,out=None):
    out=out or f'assets/brand/{name}.png'
    subprocess.run(['rsvg-convert','-w',str(px),f'assets/brand/{name}.svg','-o',out],check=True)
def place(s,x,y,k): return f'<g transform="translate({x} {y}) scale({k})">{s}</g>'
TOP,BOTTOM='#22705A','#0B2A21'
def backdrop(w,rx=0):
    return f'<defs><linearGradient id="bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{TOP}"/><stop offset="1" stop-color="{BOTTOM}"/></linearGradient></defs><rect width="{w}" height="{w}" rx="{rx}" fill="url(#bg)"/>'
for suf,page,ink,acc in [('light',EMERALD,DEEP,'#A8894C'),('dark',IVORY,IVORY,GOLD),('mono',CHAR,CHAR,CHAR)]:
    wm,_=text('QURANLY',700,120,14,430,212,ink)
    tag,_=text('ONE JUZ. ONE DAY. ONE COMPLETE QURAN.',600,27,1.6,434,272,acc)
    svg(f'logo_horizontal_{suf}',1330,400,place(symbol(page,acc),10,14,0.78)+wm+tag)
    wm2,_=text('QURANLY',700,104,12,400,610,ink,True); tag2,_=text('ONE JUZ. ONE DAY. ONE COMPLETE QURAN.',600,25,1.4,400,668,acc,True)
    svg(f'logo_stacked_{suf}',800,720,place(symbol(page,acc),144,30,1.0)+wm2+tag2)
    svg(f'symbol_{suf}',512,512,place(symbol(page,acc),0,16,1.0))
    for n,px in [(f'logo_horizontal_{suf}',1330),(f'logo_stacked_{suf}',800),(f'symbol_{suf}',512)]: png(n,px)
def centred(s,k): return place(s,256-256*k,256-240*k,k)
white=symbol(IVORY,GOLD)
svg('splash_logo',512,512,centred(white,1.2)); png('splash_logo',512)
svg('icon_background',512,512,backdrop(512)); png('icon_background',432)
svg('icon_foreground',512,512,centred(white,0.66)); png('icon_foreground',432)
svg('launcher_icon',512,512,backdrop(512,112)+centred(white,0.95)); png('launcher_icon',512)
svg('notification',512,512,centred(symbol('#FFFFFF','#FFFFFF'),1.35)); png('notification',96)
# Android resources
res='android_overlay/app/src/main/res'
def w(p,s):
    os.makedirs(os.path.dirname(f'{res}/{p}'),exist_ok=True); open(f'{res}/{p}','w').write(s)
def vector(size,vp,scale,tx,ty,page,acc):
    paths=''.join(f'<path android:pathData="{d}" android:fillColor="{c}" android:fillAlpha="{al}"/>' for d,c,al in
        [(BACK_LEFT,page,BACK_ALPHA),(BACK_RIGHT,page,BACK_ALPHA),(LEFT,page,1),(RIGHT,page,1),(STAR,acc,1)])
    return f'<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="{size}dp" android:height="{size}dp" android:viewportWidth="{vp}" android:viewportHeight="{vp}"><group android:scaleX="{scale}" android:scaleY="{scale}" android:translateX="{tx}" android:translateY="{ty}">{paths}</group></vector>\n'
adaptive=(108,108,0.14,18.16,20.4)
w('drawable/ic_launcher_foreground.xml',vector(*adaptive,IVORY,GOLD))
w('drawable/ic_launcher_monochrome.xml',vector(*adaptive,'#FFFFFF','#FFFFFF'))
w('drawable/ic_launcher_background.xml',f'<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle"><gradient android:angle="315" android:startColor="{TOP}" android:endColor="{BOTTOM}"/></shape>\n')
w('drawable/ic_stat_quranly.xml',vector(24,512,1.35,-89.6,-68,'#FFFFFF','#FFFFFF'))
# The launch window stays a plain field; the animated mark is drawn by Flutter (lib/app/splash.dart).
w('drawable/splash_symbol.xml','<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle"><solid android:color="#00000000"/></shape>\n')
w('mipmap-anydpi-v26/ic_launcher.xml','<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android"><background android:drawable="@drawable/ic_launcher_background"/><foreground android:drawable="@drawable/ic_launcher_foreground"/><monochrome android:drawable="@drawable/ic_launcher_monochrome"/></adaptive-icon>\n')
for d,px in [('mdpi',48),('hdpi',72),('xhdpi',96),('xxhdpi',144),('xxxhdpi',192)]:
    os.makedirs(f'{res}/mipmap-{d}',exist_ok=True); png('launcher_icon',px,f'{res}/mipmap-{d}/ic_launcher.png')
