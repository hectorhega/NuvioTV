sub init()
    m.top.functionName = "execute"
end sub

sub execute()
    if m.top.tmdbProvider <> "" or m.top.tmdbGenres <> "" or m.top.tmdbKeywords <> ""
        Disc_Tmdb()
        return
    end if
    kind = m.top.kind
    extras = []
    name = m.top.filter
    if name = "" then name = "genre"
    if m.top.genre <> "" then extras.Push(name + "=" + m.top.genre.EncodeUriComponent())
    if m.top.skip > 0 then extras.Push("skip=" + m.top.skip.ToStr())
    path = "/catalog/" + kind.EncodeUriComponent() + "/" + m.top.catalogId.EncodeUriComponent()
    if extras.Count() > 0 then path = path + "/" + extras.Join("&")
    res = Http_Fetch([Addon_Url(m.top.base, path + ".json")], 20000, 0)
    data = res.data[0]
    if type(data) <> "roAssociativeArray" or type(data.metas) <> "roArray"
        m.top.result = { items: [], count: 0, error: res.diag[0] }
        return
    end if
    screen = m.top.screen
    if screen = "" then screen = "search"
    pattern = Poster_Pattern(screen)
    items = []
    foreign = []
    for each meta in data.metas
        if type(meta) = "roAssociativeArray" and IsStr(meta.id) and Disc_CoverOk(meta, m.top.coverOnly) and Disc_TagsOk(meta, m.top.accept, m.top.reject)
            it = Catalog_ItemData(meta, kind, pattern)
            if Str_HasForeign(it.title)
                foreign.Push({ id: Str_Of(it.metaId), kind: Str_Of(it.kind), title: it.title, original: it.title, ref: it })
            else
                it.title = Str_Glyphs(it.title)
            end if
            items.Push(it)
        end if
    end for
    if foreign.Count() > 0
        Names_Translate(foreign)
        for each f in foreign
            f.ref.title = f.title
        end for
    end if
    m.top.result = { items: items, count: data.metas.Count(), error: "" }
end sub

' Paginación por plataforma (TMDB discover). Misma consulta que los carriles de inicio
' (watch_region=MX + with_watch_providers + popularidad), pero con page=N para seguir cargando.
sub Disc_Tmdb()
    integ = St_Integrations()
    key = Key_Tmdb(integ)
    if key = "" then key = Config_TmdbKey()
    if key = "" then
        m.top.result = { items: [], count: 0, error: "tmdb-key", done: true }
        return
    end if
    media = m.top.tmdbMedia
    if media <> "tv" then media = "movie"
    kind = "movie"
    if media = "tv" then kind = "series"
    page = m.top.page
    if page < 1 then page = 1
    url = "https://api.themoviedb.org/3/discover/" + media + "?api_key=" + key + "&language=" + Tmdb_Lang()
    if m.top.tmdbProvider <> ""
        url = url + "&watch_region=MX&with_watch_providers=" + m.top.tmdbProvider + "&with_watch_monetization_types=flatrate%7Cfree%7Cads"
    end if
    ' Modo ambiente: genero / palabras clave (super heroes) y, para el primer carril, solo estrenos recientes.
    if m.top.tmdbGenres <> "" then url = url + "&with_genres=" + Disc_Pipe(m.top.tmdbGenres)
    if m.top.tmdbKeywords <> "" then url = url + "&with_keywords=" + Disc_Pipe(m.top.tmdbKeywords)
    if m.top.tmdbExclude <> "" then url = url + "&without_genres=" + Disc_Pipe(m.top.tmdbExclude)
    if m.top.tmdbLang <> "" then url = url + "&with_original_language=" + m.top.tmdbLang
    if m.top.coverOnly
        url = url + "&include_adult=false&vote_count.gte=20"
        ' No limitar por fecha: el modo ambiente debe mostrar el genero completo,
        ' no solo estrenos recientes ni una ventana de lanzamiento.
    end if
    url = url + "&sort_by=popularity.desc&page=" + page.ToStr()
    res = Http_Fetch([url], 20000, 0)
    data = res.data[0]
    if type(data) <> "roAssociativeArray" or type(data.results) <> "roArray"
        m.top.result = { items: [], count: 0, error: res.diag[0], done: true }
        return
    end if
    items = []
    for each r in data.results
        skip = false
        ' Sin portada propia no se muestra (nunca se sustituye por la imagen de fondo).
        if m.top.coverOnly and (type(r) <> "roAssociativeArray" or Str_Of(r.poster_path) = "") then skip = true
        if not skip
            meta = Disc_TmdbMeta(r, media)
            if meta <> invalid
                entry = Catalog_ItemData(meta, kind, "")
                entry.orig = LCase(Str_Of(r.original_title))
                items.Push(entry)
            end if
        end if
    end for
    total = 1
    if data.total_pages <> invalid then total = data.total_pages
    if total > 500 then total = 500
    m.top.result = { items: items, count: data.results.Count(), error: "", done: page >= total }
end sub

function Disc_TmdbMeta(item as dynamic, media as string) as dynamic
    if type(item) <> "roAssociativeArray" or item.id = invalid then return invalid
    name = Str_Of(item.title)
    if name = "" then name = Str_Of(item.name)
    if name = "" then return invalid
    kind = "movie"
    if media = "tv" then kind = "series"
    poster = ""
    if Str_Of(item.poster_path) <> "" then poster = "https://image.tmdb.org/t/p/w342" + item.poster_path
    back = ""
    if Str_Of(item.backdrop_path) <> "" then back = "https://image.tmdb.org/t/p/w1280" + item.backdrop_path
    if poster = "" then poster = back
    date = Str_Of(item.release_date)
    if date = "" then date = Str_Of(item.first_air_date)
    rating = ""
    if item.vote_average <> invalid and item.vote_average > 0 then rating = Str(Int(item.vote_average * 10) / 10).Trim()
    return { id: "tmdb:" + Str_Any(item.id), type: kind, name: name, poster: poster, background: back, description: Str_Of(item.overview), releaseInfo: Left(date, 4), released: date, imdbRating: rating }
end function

' Filtro por etiquetas de cada titulo (modo ambiente): descarta lo que no es del genero aunque el catalogo lo mezcle.
' Si el titulo no trae etiquetas se acepta (ya viene filtrado por el genero del catalogo).
function Disc_TagsOk(meta as object, accept as dynamic, reject as dynamic) as boolean
    if type(accept) <> "roArray" or accept.Count() = 0 then return true
    tags = []
    for each key in ["genres", "genre"]
        v = meta[key]
        if type(v) = "roArray"
            for each g in v
                if IsStr(g) then tags.Push(LCase(g))
            end for
        else if IsStr(v)
            for each part in v.Split(",")
                if part.Trim() <> "" then tags.Push(LCase(part.Trim()))
            end for
        end if
    end for
    if tags.Count() = 0 then return true
    if type(reject) = "roArray"
        for each t in tags
            for each r in reject
                if t = r or Instr(1, t, r) > 0 then return false
            end for
        end for
    end if
    for each t in tags
        for each a in accept
            if t = a or Instr(1, t, a) > 0 then return true
        end for
    end for
    return false
end function

' Convierte "a|b" en el formato de URL de TMDB (o = %7C, y = coma).
function Disc_Pipe(v as string) as string
    return v.Replace("|", "%7C")
end function

' Con modo de ambiente activo se descartan los titulos sin portada o con portada de relleno.
function Disc_CoverOk(meta as object, strict as boolean) as boolean
    if not strict then return true
    p = LCase(Str_Of(meta.poster))
    if Left(p, 4) <> "http" then return false
    for each bad in ["placeholder", "noimage", "no-image", "no_image", "nopicture", "notfound", "not-found", "/missing", "default_poster", "/original/missing"]
        if Instr(1, p, bad) > 0 then return false
    end for
    return true
end function
