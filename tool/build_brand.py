"""Generates every logo asset from one set of path data. Needs: fonttools, pillow, rsvg-convert."""
import os, subprocess
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
EMERALD,DEEP,IVORY,GOLD,CHAR='#174B3B','#102F27','#F5F1E7','#C7AE78','#202522'
# Symbol, 512 grid: two facing pages close into the bowl of a Q; a bookmark ribbon is its tail.
LEFT="M248 122C224 90 178 74 140 96C104 122 84 176 84 240C84 336 156 408 248 416L248 362C186 354 140 304 140 240C140 200 150 168 170 150C194 136 224 146 248 178Z"
RIGHT="M264 122C288 90 334 74 372 96C408 122 428 176 428 240C428 336 356 408 264 416L264 362C326 354 372 304 372 240C372 200 362 168 342 150C318 136 288 146 264 178Z"
DOT="M256 216L288 248L256 280L224 248Z"
GAP="M262 300L322 292L446 416L438 484L402 462L364 488Z"
TAIL="M281 309L314 307L430 423L425 459L401 444L375 462Z"
def symbol(page,accent,bg,mask_id='g'):
    cut=f'<mask id="{mask_id}" maskUnits="userSpaceOnUse" x="0" y="0" width="512" height="512"><rect width="512" height="512" fill="#fff"/><path d="{GAP}" fill="#000"/></mask>'
    return f'<defs>{cut}</defs><g mask="url(#{mask_id})" fill="{page}"><path d="{LEFT}"/><path d="{RIGHT}"/></g><path d="{DOT}" fill="{accent}"/><path d="{TAIL}" fill="{accent}"/>'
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
for suf,page,ink,acc,bg in [('light',EMERALD,DEEP,'#A8894C',None),('dark',IVORY,IVORY,GOLD,None),('mono',CHAR,CHAR,CHAR,None)]:
    wm,_=text('QURANLY',700,120,14,430,212,ink)
    tag,_=text('ONE JUZ. ONE DAY. ONE COMPLETE QURAN.',600,27,1.6,434,272,acc)
    svg(f'logo_horizontal_{suf}',1330,400,place(symbol(page,acc,bg),10,0,0.78)+wm+tag)
    wm2,_=text('QURANLY',700,104,12,400,610,ink,True); tag2,_=text('ONE JUZ. ONE DAY. ONE COMPLETE QURAN.',600,25,1.4,400,668,acc,True)
    svg(f'logo_stacked_{suf}',800,720,place(symbol(page,acc,bg),144,20,1.0)+wm2+tag2)
    svg(f'symbol_{suf}',512,512,symbol(page,acc,bg))
    for n,px in [(f'logo_horizontal_{suf}',1330),(f'logo_stacked_{suf}',800),(f'symbol_{suf}',512)]: png(n,px)
svg('splash_logo',512,512,symbol(IVORY,GOLD,None)); png('splash_logo',512)
svg('icon_background',512,512,'',DEEP); png('icon_background',432)
svg('icon_foreground',512,512,place(symbol(IVORY,GOLD,None),108,100,0.578)); png('icon_foreground',432)
svg('launcher_icon',512,512,f'<rect width="512" height="512" rx="112" fill="{DEEP}"/>'+place(symbol(IVORY,GOLD,None),51,46,0.8)); png('launcher_icon',512)
svg('notification',512,512,symbol('#FFFFFF','#FFFFFF',None)); png('notification',96)
# Android resources
res='android_overlay/app/src/main/res'
def w(p,s):
    os.makedirs(os.path.dirname(f'{res}/{p}'),exist_ok=True); open(f'{res}/{p}','w').write(s)
def vector(size,vp,scale,tx,ty,page,acc):
    # pages are pre-cut (no masks in VectorDrawable): the ribbon gets an outline in the icon background colour
    paths=''.join(f'<path android:pathData="{d}" android:fillColor="{c}"/>' for d,c in [(LEFT,page),(RIGHT,page),(DOT,acc)])
    paths+=(f'<path android:pathData="{GAP}" android:fillColor="{DEEP}"/>' if vp==108 else '')+f'<path android:pathData="{TAIL}" android:fillColor="{acc}"/>'
    return f'<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="{size}dp" android:height="{size}dp" android:viewportWidth="{vp}" android:viewportHeight="{vp}"><group android:scaleX="{scale}" android:scaleY="{scale}" android:translateX="{tx}" android:translateY="{ty}">{paths}</group></vector>\n'
w('drawable/ic_launcher_foreground.xml',vector(108,108,0.122,22.8,21.0,IVORY,GOLD))
w('drawable/ic_launcher_monochrome.xml',vector(108,108,0.122,22.8,21.0,'#FFFFFF','#FFFFFF').replace(f'<path android:pathData="{GAP}" android:fillColor="{DEEP}"/>',''))
w('drawable/ic_stat_quranly.xml',vector(24,512,1.15,-38.4,-38.4,'#FFFFFF','#FFFFFF'))
w('drawable/splash_symbol.xml',vector(108,108,0.13,20.7,19,IVORY,GOLD))
w('mipmap-anydpi-v26/ic_launcher.xml',f'<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android"><background android:drawable="@color/brand_deep"/><foreground android:drawable="@drawable/ic_launcher_foreground"/><monochrome android:drawable="@drawable/ic_launcher_monochrome"/></adaptive-icon>\n')
for d,px in [('mdpi',48),('hdpi',72),('xhdpi',96),('xxhdpi',144),('xxxhdpi',192)]:
    os.makedirs(f'{res}/mipmap-{d}',exist_ok=True); png('launcher_icon',px,f'{res}/mipmap-{d}/ic_launcher.png')
