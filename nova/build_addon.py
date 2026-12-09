import re, os, json, hashlib, shutil
R='/home/claude/novaroku/lists'
OUT='/home/claude/nuviotv/nova/panel/addon'
CATS=[('1_mexico_premium.m3u','mexico','México'),('7_pluto_tv.m3u','pluto','Pluto TV'),('4_caricaturas.m3u','caricaturas','Caricaturas'),
 ('3_peliculas_series.m3u','peliculas','Películas y Series'),('2_deportes.m3u','deportes','Deportes'),('10_noticias.m3u','noticias','Noticias'),
 ('8_latinoamerica.m3u','latam','Latinoamérica'),('9_espana.m3u','espana','España'),('5_musica.m3u','musica','Música'),
 ('6_cocina_hogar.m3u','hogar','Cocina y Hogar'),('11_peliculas_gratis_ingles.m3u','movies_en','Películas gratis (inglés)'),('12_en_ingles.m3u','tv_en','TV en inglés')]
shutil.rmtree(OUT, ignore_errors=True)
for d in ['catalog/tv','meta/tv','stream/tv']: os.makedirs(f'{OUT}/{d}')
def attr(inf,k):
    m=re.search(k+r'="([^"]*)"',inf); return m.group(1) if m else ''
catalogs=[]; total=0
for fn,cid,cname in CATS:
    metas=[]; pend=None
    for ln in open(f'{R}/{fn}',encoding='utf-8').read().splitlines():
        if ln.startswith('#EXTINF'): pend=ln
        elif ln.startswith('http') and pend:
            name=pend.rsplit(',',1)[-1].strip() or 'Canal'
            logo=attr(pend,'tvg-logo')
            mid='novatv_'+hashlib.sha1(ln.encode()).hexdigest()[:12]
            meta={'id':mid,'type':'tv','name':name,'poster':logo or None,'posterShape':'square','logo':logo or None,'background':logo or None,'description':f'{cname} · Canal en vivo gratuito'}
            meta={k:v for k,v in meta.items() if v}
            metas.append({k:meta[k] for k in ('id','type','name','poster','posterShape') if k in meta})
            json.dump({'meta':meta}, open(f'{OUT}/meta/tv/{mid}.json','w'), ensure_ascii=False)
            json.dump({'streams':[{'url':ln,'name':'Nova TV','title':f'{name} · En vivo'}]}, open(f'{OUT}/stream/tv/{mid}.json','w'), ensure_ascii=False)
            pend=None
    if metas:
        json.dump({'metas':metas}, open(f'{OUT}/catalog/tv/nova_{cid}.json','w'), ensure_ascii=False)
        catalogs.append({'type':'tv','id':f'nova_{cid}','name':cname}); total+=len(metas)
manifest={'id':'com.novatv.premium.tv','version':'1.0.0','name':'Nova TV en vivo','description':'Canales gratuitos y legales en vivo para Nova TV Premium','logo':'https://novatv-premium.netlify.app/icon-512.png',
 'resources':['catalog','meta','stream'],'types':['tv'],'idPrefixes':['novatv_'],'catalogs':catalogs,'behaviorHints':{'configurable':False,'adult':False}}
json.dump(manifest, open(f'{OUT}/manifest.json','w'), ensure_ascii=False, indent=1)
open('/home/claude/nuviotv/nova/panel/_headers','w').write('/addon/*\n  Access-Control-Allow-Origin: *\n  Content-Type: application/json; charset=utf-8\n  Cache-Control: public, max-age=600\n')
print('catalogs',len(catalogs),'channels',total, 'files', sum(len(f) for _,_,f in os.walk(OUT)))
