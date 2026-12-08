sub init()
    m.top.functionName = "execute"
end sub

sub execute()
    query = m.top.query.Trim()
    jobs = []
    ' Buscar en todos los addons y catalogos que declaran soporte de busqueda.
    for each entry in m.top.manifests
        if type(entry.search) = "roArray"
            for each c in entry.search
              kind = LCase(Str_Of(c.kind))
              allowed = true
              if m.top.movieOnly then allowed = kind = "movie"
              if m.top.animeOnly then allowed = kind = "series" or kind = "anime"
              if allowed
                url = Addon_Url(entry.base, "/catalog/" + c.kind.EncodeUriComponent() + "/" + c.id.EncodeUriComponent() + "/search=" + query.EncodeUriComponent() + ".json")
                jobs.Push({ kind: c.kind, addon: entry.name, url: url })
              end if
            end for
        end if
    end for
    m.top.searchable = jobs.Count()
    limit = m.top.limit
    if limit <= 0 then limit = 40
    m.pattern = Poster_Pattern("search")
    m.genreFilter = m.top.genres

    ' Un solo nodo plano: resultados de todos los catalogos en una cuadrícula.
    ' Se conservan duplicados porque pueden aportar portadas/fuentes distintas.
    allItems = []

    port = CreateObject("roMessagePort")
    active = {}
    nextIndex = 0
    total = 0
    clock = CreateObject("roTimespan")
    while true
        while active.Count() < 6 and nextIndex < jobs.Count()
            t = Http_Transfer(jobs[nextIndex].url, port)
            if t.AsyncGetToString()
                active[t.GetIdentity().ToStr()] = { transfer: t, index: nextIndex, started: clock.TotalMilliseconds() }
            end if
            nextIndex = nextIndex + 1
        end while
        if active.Count() = 0 then exit while
        msg = wait(350, port)
        if type(msg) = "roUrlEvent" and msg.GetInt() = 1
            key = msg.GetSourceIdentity().ToStr()
            job = active[key]
            if job <> invalid
                active.Delete(key)
                if msg.GetResponseCode() = 200
                    parsed = ParseJson(msg.GetString())
                    if parsed <> invalid
                        parsed = Http_TrimMetas(parsed, limit)
                        added = Search_Collect(parsed, jobs[job.index], allItems)
                        if added > 0
                            total = total + added
                            ' Publicar una instantanea nueva: nunca mutar un nodo ya entregado a la escena.
                            m.top.row = Search_Build(allItems)
                        end if
                    end if
                end if
            end if
        end if
        now = clock.TotalMilliseconds()
        for each key in active.Keys()
            if now - active[key].started > 60000
                active[key].transfer.AsyncCancel()
                active.Delete(key)
            end if
        end for
    end while
    m.top.total = total
    m.top.done = true
end sub

function Search_Collect(parsed as object, job as object, out as object) as Integer
    if type(parsed.metas) <> "roArray" or parsed.metas.Count() = 0 then return 0
    added = 0
    for each meta in parsed.metas
        if type(meta) = "roAssociativeArray" and IsStr(meta.id) and Search_CoverOk(meta) and Search_GenreOk(meta)
            out.Push({ meta: meta, kind: job.kind })
            added = added + 1
        end if
    end for
    return added
end function

function Search_Build(items as object) as Object
    row = CreateObject("roSGNode", "ContentNode")
    row.title = "Resultados"
    row.AddFields({ labels: true })
    for each entry in items
        Content_Item(row, Catalog_ItemData(entry.meta, entry.kind, m.pattern))
    end for
    return row
end function

' Con modo de ambiente activo solo pasan titulos cuyo genero coincide con el tema.
function Search_GenreOk(meta as object) as boolean
    want = m.genreFilter
    if type(want) <> "roArray" or want.Count() = 0 then return true
    have = []
    if type(meta.genres) = "roArray"
        for each g in meta.genres
            have.Push(LCase(Str_Of(g)))
        end for
    else if IsStr(meta.genres)
        have.Push(LCase(meta.genres))
    end if
    if type(meta.genre) = "roArray"
        for each g in meta.genre
            have.Push(LCase(Str_Of(g)))
        end for
    else if IsStr(meta.genre)
        have.Push(LCase(meta.genre))
    end if
    rej = m.top.reject
    if type(rej) = "roArray"
        for each h in have
            for each r in rej
                if h = r or Instr(1, h, r) > 0 then return false
            end for
        end for
    end if
    for each h in have
        for each a in want
            if h = a or Instr(1, h, a) > 0 then return true
        end for
    end for
    ' Anime: el tipo "anime" (Kitsu) ya es del genero aunque no traiga etiquetas.
    if LCase(Str_Of(meta["type"])) = "anime" then
        for each a in want
            if a = "anime" then return true
        end for
    end if
    return false
end function

' Clave simple para comparar titulos (minusculas, solo letras y numeros).
function Search_TitleKey(t as string) as string
    return CreateObject("roRegex", "[^a-z0-9]", "i").ReplaceAll(LCase(t), "")
end function

' Con modo de ambiente activo se descartan los titulos sin portada.
function Search_CoverOk(meta as object) as boolean
    want = m.genreFilter
    if type(want) <> "roArray" or want.Count() = 0 then return true
    p = LCase(Str_Of(meta.poster))
    if Left(p, 4) <> "http" then return false
    for each bad in ["placeholder", "noimage", "no-image", "no_image", "nopicture", "notfound", "not-found", "/missing", "default_poster"]
        if Instr(1, p, bad) > 0 then return false
    end for
    return true
end function
