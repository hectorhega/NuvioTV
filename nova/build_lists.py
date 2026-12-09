import re, os, json, glob
FT='/home/claude/free-tv/iptv/playlists'
R='/home/claude/novaroku/lists'
BAD=re.compile(r'^https?://(www\.)?(youtube\.com|youtu\.be|dailymotion\.com)', re.I)
def read(path):
    out=[]; pend=None
    for ln in open(path,encoding='utf-8',errors='replace').read().splitlines():
        ln=ln.strip()
        if ln.startswith('#EXTINF'): pend=ln
        elif ln.startswith('http') and pend:
            if not BAD.match(ln): out.append((pend,ln))
            pend=None
    return out
def write(path, items):
    seen=set(); lines=['#EXTM3U']
    for inf,url in items:
        if url in seen: continue
        seen.add(url); lines+= [inf,url]
    open(path,'w',encoding='utf-8').write('\n'.join(lines)+'\n'); return len(seen)
ft=lambda *names: sum((read(f'{FT}/playlist_{n}.m3u8') for n in names),[])
r=lambda n: read(f'{R}/{n}')
counts={}
counts['1_mexico_premium.m3u']=write(f'{R}/1_mexico_premium.m3u', r('1_mexico_premium.m3u')+ft('mexico'))
counts['8_latinoamerica.m3u']=write(f'{R}/8_latinoamerica.m3u', ft('argentina','chile','peru','venezuela','costa_rica','dominican_republic','paraguay'))
counts['9_espana.m3u']=write(f'{R}/9_espana.m3u', ft('spain'))
counts['10_noticias.m3u']=write(f'{R}/10_noticias.m3u', ft('zz_news_es'))
counts['11_peliculas_gratis_ingles.m3u']=write(f'{R}/11_peliculas_gratis_ingles.m3u', ft('zz_movies'))
counts['12_en_ingles.m3u']=write(f'{R}/12_en_ingles.m3u', ft('usa','zz_documentaries_en','zz_music_en'))
print(counts)
tot=0
for f in sorted(glob.glob(f'{R}/*.m3u')): n=len(read(f)); tot+=n; print(os.path.basename(f), n)
print('TOTAL', tot)
