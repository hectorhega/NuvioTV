sub init()
    m.top.functionName = "execute"
end sub

sub execute()
    if m.top.folder <> invalid and type(m.top.folder.sources) = "roArray"
        Folder_Execute()
        return
    end if
    addons = St_Addons()
    prefs = St_Prefs()
    ' Respetar el tamaño de carril elegido; no forzar descargas grandes.
    if ToInt(prefs.rowSize, 0) <= 0 then prefs.rowSize = 40
    m.prefs = prefs
    railLimit = ToInt(prefs.rowSize, 30)
    ' Todos los carriles de películas y series se limitan a 30 resultados.
    if m.top.kindFilter = "" or m.top.kindFilter = "movie" or m.top.kindFilter = "series"
        railLimit = 30
    end if
    m.cachePath = "cachefs:/novahome_" + St_ActiveProfile().id + ".json"
    if m.top.kindFilter <> "" then m.cachePath = "cachefs:/novahome_" + St_ActiveProfile().id + "_" + m.top.kindFilter + ".json"
    ' Catálogos y portadas de addons son compartidos: usar una copia común
    ' como respaldo permite mostrar contenido al cambiar a otro perfil.
    m.cacheSharedPath = "cachefs:/novahome_shared.json"
    if m.top.kindFilter <> "" then m.cacheSharedPath = "cachefs:/novahome_shared_" + m.top.kindFilter + ".json"
    cache = Home_ReadCache(addons)
    cachedManifests = {}
    if cache <> invalid
        for each entry in cache.manifests
            if type(entry) = "roAssociativeArray" then cachedManifests[Str_Of(entry.base)] = entry
        end for
        m.top.addonCount = addons.Count()
        m.top.failed = 0
        m.top.manifests = cache.manifests
        m.top.catalogs = cache.catalogs
        m.top.early = Home_Build(cache.rows, prefs, true)
    end if

    manifestUrls = []
    for each base in addons
        manifestUrls.Push(Addon_Url(base, "/manifest.json"))
    end for
    raw = Http_FetchHook(manifestUrls, 12000, 0, 10, invalid).data

    manifests = []
    failed = 0
    for i = 0 to addons.Count() - 1
        man = raw[i]
        if type(man) = "roAssociativeArray"
            manifests.Push({
                base: addons[i]
                name: Addon_Name(man, addons[i])
                manifest: {
                    id: Str_Of(man.id)
                    name: Str_Of(man.name)
                    resources: man.resources
                    types: man.types
                    idPrefixes: man.idPrefixes
                }
                catalogs: Home_SlimCatalogs(man.catalogs)
                search: Addon_SearchCatalogs(man)
            })
        else if cachedManifests.DoesExist(addons[i])
            manifests.Push(cachedManifests[addons[i]])
        else
            failed = failed + 1
        end if
    end for

    all = []
    seen = {}
    for each entry in manifests
        if type(entry.catalogs) = "roArray"
            for each cat in entry.catalogs
                if type(cat) = "roAssociativeArray" and IsStr(cat["type"]) and IsStr(cat.id) and Disc_Usable(cat)
                    key = St_CatalogKey(entry.manifest, entry.base, cat)
                    if seen.DoesExist(key) then key = key + "|" + all.Count().ToStr()
                    seen[key] = true
                    name = Str_Of(cat.name).Trim()
                    if name = "" then name = cat.id
                    normalizedKind = Home_NormalizeKind(cat["type"])
                    ' Addons de deportes = "Eventos en vivo" (se conserva el tipo original para pedir el catálogo).
                    baseLow = LCase(Str_Of(entry.base))
                    isEvents = Instr(1, baseLow, "nuviosports") > 0 or Instr(1, baseLow, "maxsport") > 0 or Instr(1, baseLow, "highfly") > 0
                    if isEvents then normalizedKind = LCase(Str_Of(cat["type"]).Trim())
                    ' TorrentClaw: el catálogo NO se elimina (sigue en Ajustes, búsqueda y enlaces);
                    ' solo se oculta del carrusel todo lo que no sea Trending/Popular.
                    lowName = LCase(name)
                    railHidden = false
                    if Instr(1, LCase(Str_Of(entry.name)), "torrentclaw") > 0 or Instr(1, LCase(Str_Of(entry.base)), "torrentclaw") > 0
                        if Instr(1, lowName, "trending") = 0 and Instr(1, lowName, "popular") = 0 then railHidden = true
                    end if
                    if normalizedKind <> ""
                        all.Push({
                        key: key
                        name: name
                        kind: normalizedKind
                        id: cat.id
                        addon: entry.name
                        base: entry.base
                        hidden: prefs.hidden.DoesExist(key)
                        status: ""
                        count: 0
                        events: isEvents
                        railHidden: railHidden
                        genres: Disc_Genres(cat)
                        skip: Disc_Skip(cat)
                        filter: Disc_Filter(cat)
                        needsExtra: Addon_RequiresExtra(cat)
                        })
                    end if
                end if
            end for
        end if
    end for

    ordered = St_ApplyOrder(all, prefs.order)
    visible = []
    urls = []
    inicioCount = {}
    for each c in ordered
        allowedKind = (m.top.kindFilter = "" or c.kind = m.top.kindFilter)
        if m.top.kindFilter = "series"
            sourceName = LCase(Str_Of(c.addon))
            catalogName = LCase(Str_Of(c.name))
            specialSource = Instr(1, sourceName, "lumire") > 0 or Instr(1, sourceName, "torrentclaw") > 0
            specialRail = Instr(1, catalogName, "trending") > 0 or Instr(1, catalogName, "popular") > 0
            platformRail = Home_ProviderKey(c.name) <> "" or Home_ProviderKey(c.addon) <> ""
            generalTrending = not specialSource and (Instr(1, catalogName, "trending") > 0 or Instr(1, catalogName, "treiding") > 0) and Instr(1, catalogName, "tmdb") = 0
            ' Series admite los mismos catálogos de plataformas que Películas,
            ' además de Trending general y los carriles especiales de addons.
            allowedKind = allowedKind and (platformRail or (specialSource and specialRail) or generalTrending)
        end if
        ' Películas: sin el carril TMDB Trending.
        if m.top.kindFilter = "movie" and Instr(1, LCase(Str_Of(c.name)), "tmdb") > 0 and Instr(1, LCase(Str_Of(c.name)), "trending") > 0 then allowedKind = false
        ' Películas: carriles ocultos (solo se ocultan del carrusel; los catálogos y addons siguen intactos).
        if m.top.kindFilter = "movie" and Home_MovieRailHidden(c) then allowedKind = false
        ' Películas: solo se cargan los 14 carriles definidos (Trending, Netflix x2, Disney x2, HBO x2,
        ' Prime x2, Paramount, Apple TV, Hulu, Crunchyroll, Family Movies). Los catálogos no se borran.
        if m.top.kindFilter = "movie" and Home_MovieSlot(c.name, c.addon, c.key, "") < 0 then allowedKind = false
        ' Deportes: solo catálogos de los addons de deportes; nunca carriles de películas/series.
        if m.top.kindFilter = "sports" then allowedKind = Bool_Of(c.events, false) and c.kind <> "movie" and c.kind <> "series"
        ' Inicio: solo los 15 carriles definidos (máx. 2 catálogos por carril, para no cargar de más).
        if m.top.kindFilter = ""
            slot = Home_InicioSlot({ name: c.name, addon: c.addon, kind: c.kind, key: c.key, source: "", events: Bool_Of(c.events, false) })
            if slot < 0 or Bool_Of(c.needsExtra, false)
                allowedKind = false
            else
                slotKey = slot.ToStr()
                n = ToInt(inicioCount[slotKey], 0)
                if n >= 2 then allowedKind = false else inicioCount[slotKey] = n + 1
            end if
        end if
        if Bool_Of(c.railHidden, false) then allowedKind = false
        if not c.hidden and not Bool_Of(c.needsExtra, false) and allowedKind
            visible.Push(c)
            urls.Push(Addon_ResourceUrl(c.base, "catalog", c.kind, c.id))
        end if
    end for
    slim = []
    for each entry in manifests
        copy = {}
        copy.Append(entry)
        copy.Delete("catalogs")
        slim.Push(copy)
    end for
    m.top.addonCount = addons.Count()
    m.top.failed = failed
    m.top.catalogs = ordered
    m.top.manifests = slim
    m.visible = visible
    m.rowData = []
    m.shownPrefix = 0
    m.progressive = cache = invalid
    m.skip = {}
    m.namesLater = []
    m.clock = CreateObject("roTimespan")
    m.lastShown = 0
    m.pattern = Poster_Pattern("home")
    for i = 0 to visible.Count() - 1
        m.rowData.Push(invalid)
    end for
    hook = Home_OnResult
    fetched = Http_FetchHook(urls, 18000, railLimit, 12, hook)
    for i = 0 to visible.Count() - 1
        if m.rowData[i] = invalid then Home_OnResult(i, fetched.data, fetched.diag)
    end for
    if m.namesLater.Count() > 0
        Names_Translate(m.namesLater, true)
        for each f in m.namesLater
            f.ref.title = f.title
        end for
    end if

    Progress_Enrich(manifests)
    saved = {}
    if cache <> invalid
        for each r in cache.rows
            if type(r) = "roAssociativeArray" and type(r.items) = "roArray" and r.items.Count() > 0 then saved[Str_Of(r.key)] = r
        end for
    end if
    rows = []
    for i = 0 to visible.Count() - 1
        r = m.rowData[i]
        if type(r) = "roAssociativeArray" and r.items.Count() > 0
            rows.Push(r)
        else if saved.DoesExist(visible[i].key)
            rows.Push(saved[visible[i].key])
        end if
    end for
    srv = []
    srv = Srv_HomeRows(railLimit, m.top.kindFilter)
    if m.top.kindFilter = "movie"
        keep = []
        for each sr in srv
            if Str_Of(sr.key) <> "tmdb-trending:movie" then keep.Push(sr)
        end for
        srv = keep
    end if
    if srv.Count() > 0
        srv.Append(rows)
        rows = srv
    end if
    if m.top.kindFilter = "movie"
        allowedRows = []
        for each fr in rows
            if type(fr) = "roAssociativeArray"
                if not Home_MovieNameBlocked(fr.name, fr.addon) and Str_Of(fr.key) <> "tmdb-popular:movie" then allowedRows.Push(fr)
            end if
        end for
        rows = allowedRows
    end if
    Home_MergeSameLabelRows(rows)
    Home_SortProviderRows(rows)
    root = Home_Build(rows, prefs, true)

    Home_WriteCache(addons, manifests, ordered, rows)
    for each entry in manifests
        if type(entry) = "roAssociativeArray" then entry.Delete("catalogs")
    end for
    m.top.addonCount = addons.Count()
    m.top.failed = failed
    m.top.manifests = manifests
    m.top.catalogs = ordered
    m.top.content = root
end sub

sub Home_MergeSameLabelRows(rows as object)
    merged = []
    indexByKey = {}
    for each row in rows
        if type(row) = "roAssociativeArray" and type(row.items) = "roArray"
            key = LCase(Str_Of(row.name).Trim()) + "|" + LCase(Str_Of(row.kind))
            ' Trending/Popular de TMDB se mantienen separados; los carriles
            ' de plataformas TMDB sí se fusionan con addons de la misma etiqueta.
            if Left(Str_Of(row.key), 5) = "tmdb-" and Left(Str_Of(row.key), 13) <> "tmdb-provider" then key = key + "|" + Str_Of(row.key)
            if indexByKey.DoesExist(key)
                target = merged[indexByKey[key]]
                seen = {}
                for each existingItem in target.items
                    identity = LCase(Str_Of(existingItem.metaId).Trim())
                    if identity = "" then identity = LCase(Str_Of(existingItem.title).Trim()) + "|" + LCase(Str_Of(existingItem.releaseInfo).Trim())
                    seen[identity] = true
                end for
                for each incomingItem in row.items
                    identity = LCase(Str_Of(incomingItem.metaId).Trim())
                    if identity = "" then identity = LCase(Str_Of(incomingItem.title).Trim()) + "|" + LCase(Str_Of(incomingItem.releaseInfo).Trim())
                    if not seen.DoesExist(identity)
                        target.items.Push(incomingItem)
                        seen[identity] = true
                    end if
                end for
            else
                indexByKey[key] = merged.Count()
                merged.Push(row)
            end if
        end if
    end for
    rows.Clear()
    rows.Append(merged)
end sub

sub Home_SortProviderRows(rows as object)
    ranked = []
    netflixMovieCount = 0
    for i = 0 to rows.Count() - 1
        r = rows[i]
        if type(r) = "roAssociativeArray"
            name = LCase(Str_Of(r.name))
            addon = LCase(Str_Of(r.addon))
            source = LCase(Str_Of(r.source))
            key = LCase(Str_Of(r.key))
            rank = 1000 + i

            ' Un solo carril Trending general del tipo activo ocupa el primer lugar.
            if (Str_Of(r.kind) = "movie" or Str_Of(r.kind) = "series") and source <> "tmdb" and Left(key, 13) <> "tmdb-trending" and Instr(1, addon, "lumire") = 0 and Instr(1, addon, "torrentclaw") = 0 and (Instr(1, name, "trending") > 0 or Instr(1, name, "treiding") > 0)
                rank = 0
            else if Instr(1, name, "netflix") > 0
                rank = 10
                ' En Películas, colocar el segundo carril Netflix antes del primero.
                ' En Series se conserva el orden original.
                if Str_Of(r.kind) = "movie"
                    netflixMovieCount = netflixMovieCount + 1
                    if netflixMovieCount = 1 then rank = 11
                end if
            else if Instr(1, name, "disney") > 0
                rank = 20
            else if Instr(1, name, "hbo") > 0 or name = "max" or Instr(1, name, "max / hbo") > 0
                rank = 30
            else if Instr(1, name, "prime") > 0 or Instr(1, name, "amazon video") > 0
                rank = 40
            else if Instr(1, name, "paramount") > 0
                rank = 50
            else if Instr(1, name, "apple tv") > 0 or Instr(1, name, "appletv") > 0
                rank = 60
            else if Instr(1, name, "hulu") > 0
                rank = 62
            else if Instr(1, name, "starz") > 0
                rank = 64
            else if Instr(1, name, "crunchyroll") > 0
                rank = 66
            else if key = "tmdb-trending:movie" or key = "tmdb-trending:series"
                rank = 200
            else if Instr(1, addon, "lumire") > 0 and Instr(1, name, "trending") > 0
                rank = 205
            else if Instr(1, addon, "torrentclaw") > 0 and Instr(1, name, "trending") > 0
                rank = 900000
            else if key = "tmdb-popular:movie" or key = "tmdb-popular:series"
                rank = 230
            else if Instr(1, addon, "lumire") > 0 and Instr(1, name, "popular") > 0
                rank = 235
            else if Instr(1, addon, "torrentclaw") > 0 and Instr(1, name, "popular") > 0
                rank = 900010
            else if Str_Of(r.kind) = "movie" or Str_Of(r.kind) = "series"
                rank = 100
            end if
            ranked.Push({ row: r, rank: rank, original: i })
        end if
    end for

    sorted = []
    while ranked.Count() > 0
        best = 0
        for j = 1 to ranked.Count() - 1
            if ranked[j].rank < ranked[best].rank then best = j
        end for
        sorted.Push(ranked[best].row)
        ranked.Delete(best)
    end while
    rows.Clear()
    rows.Append(sorted)
end sub

function Home_NormalizeKind(rawKind as dynamic) as string
    k = LCase(Str_Of(rawKind).Trim())
    if k = "movie" or k = "movies" or k = "film" or k = "films" then return "movie"
    if k = "series" or k = "tv" or k = "show" or k = "shows" or k = "anime" then return "series"
    return ""
end function

function Home_ProviderLabel(name as string) as string
    key = Home_ProviderKey(name)
    if key = "netflix" then return "Netflix"
    if key = "disney" then return "Disney+"
    if key = "max" then return "HBO / Max"
    if key = "prime" then return "Prime Video"
    if key = "paramount" then return "Paramount+"
    if key = "apple" then return "Apple TV"
    if key = "hulu" then return "Hulu"
    if key = "crunchyroll" then return "Crunchyroll"
    if key = "starz" then return "Starz"
    return ""
end function

function Home_ProviderKey(name as string) as string
    n = LCase(name)
    if Instr(1, n, "netflix") > 0 then return "netflix"
    if Instr(1, n, "disney") > 0 then return "disney"
    if Instr(1, n, "hbo") > 0 or Instr(1, n, "max") > 0 then return "max"
    if Instr(1, n, "apple tv") > 0 or Instr(1, n, "appletv") > 0 then return "apple"
    if Instr(1, n, "paramount") > 0 then return "paramount"
    if Instr(1, n, "prime") > 0 or Instr(1, n, "amazon video") > 0 then return "prime"
    if Instr(1, n, "hulu") > 0 then return "hulu"
    if Instr(1, n, "crunchyroll") > 0 then return "crunchyroll"
    if Instr(1, n, "starz") > 0 then return "starz"
    return ""
end function

function Home_SlimCatalogs(list as dynamic) as dynamic
    if type(list) <> "roArray" then return list
    out = []
    for each cat in list
        if type(cat) = "roAssociativeArray"
            slim = { "type": cat["type"], id: cat.id, name: cat.name }
            if cat.DoesExist("extra") then slim.extra = cat.extra
            if cat.DoesExist("extraRequired") then slim.extraRequired = cat.extraRequired
            if cat.DoesExist("extraSupported") then slim.extraSupported = cat.extraSupported
            if cat.DoesExist("genres") then slim.genres = cat.genres
            out.Push(slim)
        end if
    end for
    return out
end function

sub Names_Items(list as object, net = true as boolean)
    foreign = []
    for each it in list
        if Str_HasForeign(it.title)
            foreign.Push({ id: Str_Of(it.metaId), kind: Str_Of(it.kind), title: it.title, original: it.title, ref: it })
        else
            it.title = Str_Glyphs(it.title)
        end if
    end for
    if foreign.Count() = 0 then return
    Names_Translate(foreign, net)
    cache = Names_Cache()
    for each f in foreign
        f.ref.title = f.title
        if not net and not cache.DoesExist(f.id) then m.namesLater.Push(f)
    end for
end sub

sub Home_OnResult(index as integer, data as object, diag as object)
    if index < 0
        Home_Stall()
        return
    end if
    if m.rowData[index] <> invalid then return
    c = m.visible[index]
    status = diag[index]
    if status = "ok" then status = L("Sin títulos")
    rowName = Str_Of(c.name)
    addonName = LCase(Str_Of(c.addon))
    if Str_Of(c.kind) = "series"
        providerLabel = Home_ProviderLabel(c.name)
        if providerLabel = "" then providerLabel = Home_ProviderLabel(c.addon)
        if providerLabel <> "" then rowName = "Series " + providerLabel
    end if
    catalogName = LCase(Str_Of(c.name))
    if Instr(1, addonName, "lumire") > 0
        if Instr(1, catalogName, "trending") > 0 then rowName = "Lumire Trending"
        if Instr(1, catalogName, "popular") > 0 then rowName = "Lumire Popular"
    else if Instr(1, addonName, "torrentclaw") > 0
        if Instr(1, catalogName, "trending") > 0 then rowName = "TorrentClaw Trending"
        if Instr(1, catalogName, "popular") > 0 then rowName = "TorrentClaw Popular"
    else if (Str_Of(c.kind) = "movie" or Str_Of(c.kind) = "series") and (Instr(1, catalogName, "trending") > 0 or Instr(1, catalogName, "treiding") > 0) and Instr(1, catalogName, "tmdb") = 0
        if Str_Of(c.kind) = "series" then rowName = "Trending Series" else rowName = "Trending Movies"
    end if
    isEvents = Bool_Of(c.events, false)
    if isEvents and m.top.kindFilter = "" then rowName = "Eventos en vivo"
    row = { key: c.key, name: rowName, kind: c.kind, addon: c.addon, shape: "poster", items: [], events: isEvents }
    parsed = data[index]
    if type(parsed) = "roAssociativeArray" and type(parsed.metas) = "roArray" and parsed.metas.Count() > 0
        row.shape = Catalog_Shape(parsed.metas)
        rowPattern = m.pattern
        if row.shape <> "poster" then rowPattern = ""
        for each meta in parsed.metas
            if row.items.Count() >= 30 and (Str_Of(c.kind) = "movie" or Str_Of(c.kind) = "series") then exit for
            if row.items.Count() >= m.prefs.rowSize then exit for
            if type(meta) = "roAssociativeArray" and IsStr(meta.id) then row.items.Push(Catalog_ItemData(meta, c.kind, rowPattern))
        end for
        if row.items.Count() > 0 then status = "ok"
        Names_Items(row.items, false)
    end if
    c.status = status
    c.count = row.items.Count()
    m.rowData[index] = row
    data[index] = invalid
    Home_Early(false)
end sub

sub Home_Stall()
    if not m.progressive then return
    if m.clock.TotalMilliseconds() < 4000 then return
    if m.clock.TotalMilliseconds() - m.lastShown < 2500 then return
    Home_Early(true)
end sub

sub Home_Early(stalled as boolean)
    if not m.progressive then return
    prefix = m.shownPrefix
    while prefix < m.rowData.Count() and (m.rowData[prefix] <> invalid or m.skip.DoesExist(prefix.ToStr()))
        prefix = prefix + 1
    end while
    if stalled and prefix < m.rowData.Count()
        ready = 0
        for i = prefix to m.rowData.Count() - 1
            if m.rowData[i] <> invalid then ready = ready + 1
        end for
        if ready = 0 then return
        while prefix < m.rowData.Count()
            if m.rowData[prefix] = invalid then m.skip[prefix.ToStr()] = true
            prefix = prefix + 1
        end while
    end if
    if prefix = m.shownPrefix then return
    rows = []
    for i = 0 to prefix - 1
        r = m.rowData[i]
        if r <> invalid and r.items.Count() > 0 then rows.Push(r)
    end for
    if not stalled and rows.Count() < 2 and prefix < m.rowData.Count() and m.clock.TotalMilliseconds() < 4000 then return
    if rows.Count() = 0 then return
    m.shownPrefix = prefix
    m.lastShown = m.clock.TotalMilliseconds()
    m.top.early = Home_Build(rows, m.prefs, false)
end sub

function Home_Build(rows as object, prefs as object, withCollections as boolean) as object
    root = CreateObject("roSGNode", "ContentNode")
    inicio = m.top.kindFilter = "" and m.top.folder = invalid
    sports = m.top.kindFilter = "sports" and m.top.folder = invalid
    ' Películas: un solo carril "Trending Movies" (se conserva el segundo, se oculta el primero).
    if m.top.kindFilter = "movie"
        rows = Home_KeepSecondTrendingMovies(rows)
        rows = Home_MovieSlots(rows)
    end if
    if inicio
        rows = Home_InicioRows(rows)
    else if sports
        rows = Home_SportsRows(rows)
    end if
    if not sports
        for each cw in Content_ContinueRows()
            root.appendChild(cw)
        end for
    end if
    hidden = prefs.hidden
    if type(hidden) <> "roAssociativeArray" then hidden = {}
    today = ""
    if Bool_Of(St_Pref("hideUnreleased"), false) then today = Left(CreateObject("roDateTime").ToISOString(), 10)
    for each r in rows
        if type(r) = "roAssociativeArray" and type(r.items) = "roArray" and r.items.Count() > 0 and not hidden.DoesExist(Str_Of(r.key))
            row = root.createChild("ContentNode")
            row.title = Str_Glyphs(Str_Of(r.name)).Trim() + "  ·  " + TypePlural(Str_Of(r.kind))
            if inicio and Bool_Of(r.events, false) then row.title = "Eventos en vivo"
            if sports then row.title = Str_Glyphs(Str_Of(r.name)).Trim()
            if type(prefs.titles) = "roAssociativeArray" and IsStr(prefs.titles[r.key]) then row.title = Str_Glyphs(prefs.titles[r.key]).Trim()
            row.addFields({ key: Str_Of(r.key), shape: Str_Of(r.shape) })
            added = 0
            mediaRow = Str_Of(r.kind) = "movie" or Str_Of(r.kind) = "series"
            for each item in r.items
                if mediaRow and added >= 30 then exit for
                if today = "" or not Item_Unreleased(item, today)
                    Content_Item(row, item)
                    added = added + 1
                end if
            end for
            if row.getChildCount() = 0 then root.removeChild(row)
        end if
    end for
    if inicio or sports
        ' Inicio / Deportes: orden fijo de 15 carriles, sin colecciones ni reordenamiento.
    else if withCollections
        Collections_Rows(root, prefs)
    else
        Rows_Sort(root, prefs.order)
    end if
    return root
end function

function Home_Signature(addons as object) as string
    return addons.Join("|") + "#alexnuvio-movies-v9-row35#" + ToInt(St_Prefs().rowSize, 0).ToStr() + "#" + Str_Of(St_Pref("customPoster"))
end function

function Home_ReadCache(addons as object) as dynamic
    if addons.Count() = 0 then return invalid
    text = ReadAsciiFile(m.cachePath)
    cache = invalid
    if text <> "" then cache = ParseJson(text)
    validCache = type(cache) = "roAssociativeArray"
    if validCache then validCache = Str_Of(cache.sig) = Home_Signature(addons)
    if not validCache
        text = ReadAsciiFile(m.cacheSharedPath)
        cache = invalid
        if text <> "" then cache = ParseJson(text)
    end if
    if type(cache) <> "roAssociativeArray" then return invalid
    if Str_Of(cache.sig) <> Home_Signature(addons) then return invalid
    if type(cache.rows) <> "roArray" or cache.rows.Count() = 0 then return invalid
    if type(cache.manifests) <> "roArray" then return invalid
    if type(cache.catalogs) <> "roArray" then cache.catalogs = []
    return cache
end function

sub Home_WriteCache(addons as object, manifests as object, catalogs as object, rows as object)
    if rows.Count() = 0 then return
    full = []
    for each entry in manifests
        copy = {}
        copy.Append(entry)
        full.Push(copy)
    end for
    payload = FormatJson({ sig: Home_Signature(addons), manifests: full, catalogs: catalogs, rows: rows })
    WriteAsciiFile(m.cachePath, payload)
    WriteAsciiFile(m.cacheSharedPath, payload)
end sub

sub Progress_Enrich(manifests as object)
    list = St_Progress()
    jobs = []
    urls = []
    for i = 0 to list.Count() - 1
        e = list[i]
        if Str_Of(e.poster) = "" or Str_Of(e.title) = ""
            kind = Str_Of(e.kind)
            if kind = "" then kind = "movie"
            url = ""
            for each entry in manifests
                if url = "" and Addon_Supports(entry.manifest, "meta", kind, e.metaId) then url = Addon_ResourceUrl(entry.base, "meta", kind, e.metaId)
            end for
            if url = "" and Left(e.metaId, 2) = "tt" then url = Addon_ResourceUrl("https://v3-cinemeta.strem.io", "meta", kind, e.metaId)
            if url <> ""
                jobs.Push(i)
                urls.Push(url)
            end if
        end if
    end for
    if urls.Count() = 0 then return
    results = Http_FetchJsonAll(urls, 12000)
    changed = false
    for j = 0 to jobs.Count() - 1
        data = results[j]
        if type(data) = "roAssociativeArray" and type(data.meta) = "roAssociativeArray"
            e = list[jobs[j]]
            meta = data.meta
            if Str_Of(e.title) = "" then e.title = Str_Of(meta.name)
            if Str_Of(e.poster) = "" then e.poster = Str_Of(meta.poster)
            if Str_Of(e.background) = "" then e.background = Str_Of(meta.background)
            changed = true
        end if
    end for
    if changed then St_Set(St_ProgressKey(), list)
end sub

function Catalog_Shape(metas as object) as string
    counts = { poster: 0, landscape: 0, square: 0 }
    checked = 0
    for each meta in metas
        if checked >= 10 then exit for
        if type(meta) = "roAssociativeArray"
            shape = LCase(Str_Of(meta.posterShape))
            if shape = "regular" or shape = "" then shape = "poster"
            if counts.DoesExist(shape) then counts[shape] = counts[shape] + 1
            checked = checked + 1
        end if
    end for
    best = "poster"
    if counts.landscape > counts[best] then best = "landscape"
    if counts.square > counts[best] then best = "square"
    return best
end function

sub Collections_Rows(root as object, prefs as object)
    cols = St_ReadFile("collections_" + St_ActiveProfile().id)
    if type(cols) <> "roArray" or cols.Count() = 0 then return
    hidden = prefs.hidden
    if type(hidden) <> "roAssociativeArray" then hidden = {}
    for each col in cols
        if type(col) = "roAssociativeArray" and type(col.folders) = "roArray" and col.folders.Count() > 0
            key = "col:" + Str_Of(col.id)
            if not hidden.DoesExist(key)
                row = root.createChild("ContentNode")
                row.title = Str_Glyphs(Str_Of(col.title)).Trim()
                shape = "square"
                first = col.folders[0]
                if type(first) = "roAssociativeArray" and Str_Of(first.shape) <> "" then shape = first.shape
                row.addFields({ key: key, shape: shape, pinned: Bool_Of(col.pin, false) })
                for each folder in col.folders
                    if type(folder) = "roAssociativeArray"
                        cover = Img_Fix(Str_Of(folder.cover))
                        if cover = "" then cover = Img_Fix(Str_Of(col.backdrop))
                        item = Content_Item(row, {
                            title: Str_Glyphs(Str_Of(folder.title)).Trim()
                            poster: cover
                            logo: Img_Fix(Str_Of(folder.logo))
                            description: ""
                            kind: "folder"
                            metaId: "folder:" + Str_Of(col.id) + ":" + Str_Of(folder.id)
                            videoId: ""
                            background: Img_Fix(Folder_Back(folder))
                            metaLine: Str_Of(col.title)
                            episodeLabel: ""
                            progress: 0.0
                        })
                        item.addFields({ gif: Img_Fix(Str_Of(folder.gif)), heroVideo: Str_Of(folder.video), colTitle: Str_Glyphs(Str_Of(col.title)).Trim(), hideTitle: Bool_Of(folder.hideTitle, false), folder: { title: Str_Of(folder.title), sources: folder.sources, backdrop: Str_Of(folder.backdrop) } })
                    end if
                end for
            end if
        end if
    end for
    Rows_Sort(root, prefs.order)
end sub

function Rows_FixedRailRank(row as object) as integer
    key = LCase(Str_Of(row.key))
    name = LCase(Str_Of(row.title))
    if key = "tmdb-trending:movie" or key = "tmdb-trending:series" then return 200
    if key = "tmdb-popular:movie" or key = "tmdb-popular:series" then return 230
    if Instr(1, name, "torrentclaw trending") > 0 then return 900000
    if Instr(1, name, "lumire trending") > 0 then return 205
    if Instr(1, name, "torrentclaw popular") > 0 then return 900010
    if Instr(1, name, "lumire popular") > 0 then return 235
    if (Instr(1, name, "trending movies") > 0 or Instr(1, name, "trending series") > 0) and Instr(1, name, "tmdb") = 0 then return 0
    if Instr(1, name, "netflix") > 0 then return 10
    if Instr(1, name, "disney") > 0 then return 20
    if Instr(1, name, "hbo") > 0 or name = "max" or Left(name, 5) = "max  " then return 30
    if Instr(1, name, "prime") > 0 then return 40
    if Instr(1, name, "paramount") > 0 then return 50
    if Instr(1, name, "apple tv") > 0 or Instr(1, name, "appletv") > 0 then return 60
    if Instr(1, name, "hulu") > 0 then return 62
    if Instr(1, name, "starz") > 0 then return 64
    if Instr(1, name, "crunchyroll") > 0 then return 66
    if Left(key, 4) = "col:" then return -1
    return 100
end function

sub Rows_Sort(root as object, order as dynamic)
    rank = {}
    if type(order) = "roArray"
        for i = 0 to order.Count() - 1
            if IsStr(order[i]) then rank[order[i]] = i
        end for
    end if
    entries = []
    for i = 0 to root.getChildCount() - 1
        row = root.getChild(i)
        r = 100000 + i
        fixedRank = Rows_FixedRailRank(row)
        if row.id = "cw"
            r = -2
        else if row.hasField("pinned") and row.pinned
            r = -1
        else if fixedRank >= 0
            r = fixedRank
        else if row.hasField("key") and rank.DoesExist(row.key)
            r = 1000 + rank[row.key]
        end if
        entries.Push({ row: row, r: r })
    end for
    sorted = []
    while entries.Count() > 0
        best = 0
        for j = 1 to entries.Count() - 1
            if entries[j].r < entries[best].r then best = j
        end for
        sorted.Push(entries[best].row)
        entries.Delete(best)
    end while
    root.removeChildrenIndex(root.getChildCount(), 0)
    root.appendChildren(sorted)
end sub

function Folder_GridCols(shape as string) as integer
    if shape = "landscape" then return 4
    if shape = "square" then return 6
    return 7
end function

sub Folder_Execute()
    f = m.top.folder
    grid = Bool_Of(f.grid, false)
    manifests = m.top.baseManifests
    if manifests = invalid then manifests = []
    prefs = St_Prefs()
    urls = []
    infos = []
    integ = St_Integrations()
    tmdbKey = Key_Tmdb(integ)
    lang = Tmdb_Lang()
    for each src in f.sources
        if type(src) = "roAssociativeArray"
            provider = LCase(Str_Of(src.provider))
            if provider = "" or provider = "addon"
                base = St_NormalizeUrl(Str_Of(src.base))
                if base = ""
                    for each entry in manifests
                        if base = "" and entry.manifest <> invalid and entry.manifest.id = Str_Of(src.addonId) then base = entry.base
                    end for
                end if
                if base = "" then Folder_Fail(L("Addon no instalado: ") + Str_Of(src.addonId), -1)
                if base <> "" and Str_Of(src["type"]) <> "" and Str_Of(src.catalogId) <> ""
                    url = Addon_ResourceUrl(base, "catalog", src["type"], src.catalogId)
                    genre = Str_Of(src.genre)
                    if genre <> "" then url = Left(url, Len(url) - 5) + "/genre=" + genre.EncodeUriComponent() + ".json"
                    urls.Push(url)
                    title = Str_Of(src.title)
                    if title = "" then title = TypePlural(src["type"])
                    infos.Push({ title: title, kind: src["type"], provider: "addon" })
                end if
            else if provider = "tmdb" and tmdbKey <> ""
                if UCase(Str_Of(src.tmdbSourceType)) = "PERSON" and Str_Any(src.tmdbId) = "" and Str_Of(src.personName) <> ""
                    found = Http_Request("GET", "https://api.themoviedb.org/3/search/person?api_key=" + tmdbKey + "&language=" + lang + "&query=" + Str_Of(src.personName).EncodeUriComponent(), {}, invalid, 10000).json
                    if type(found) = "roAssociativeArray" and type(found.results) = "roArray" and found.results.Count() > 0 then src.tmdbId = Str_Any(found.results[0].id)
                end if
                job = Folder_TmdbUrl(src, tmdbKey, lang)
                if job <> invalid
                    urls.Push(job.url)
                    infos.Push(job)
                end if
            else if provider = "trakt"
                req = Folder_TraktRequest(src, "")
                if req = invalid
                    Folder_Fail("Trakt", 0)
                else
                    infos.Push({ title: Str_Of(src.title), provider: "trakt", src: src })
                    urls.Push(req)
                end if
            else if provider = "mdblist" and Mdb_Ready(integ)
                infos.Push({ title: Str_Of(src.title), provider: "mdblist", src: src })
                urls.Push("")
            end if
        end if
    end for
    root = CreateObject("roSGNode", "ContentNode")
    if urls.Count() > 0
        direct = []
        index = []
        for i = 0 to urls.Count() - 1
            if type(urls[i]) = "roAssociativeArray" or urls[i] <> ""
                direct.Push(urls[i])
                index.Push(i)
            end if
        end for
        results = []
        codes = []
        for i = 0 to urls.Count() - 1
            results.Push(invalid)
            codes.Push(0)
        end for
        if direct.Count() > 0
            fetched = Http_FetchHook(direct, 30000, 0, 8, invalid)
            for j = 0 to index.Count() - 1
                results[index[j]] = fetched.data[j]
                codes[index[j]] = fetched.codes[j]
            end for
        end if
        for i = 0 to infos.Count() - 1
            info = infos[i]
            metas = invalid
            if info.provider = "addon"
                data = results[i]
                if type(data) = "roAssociativeArray" and type(data.metas) = "roArray" then metas = data.metas
            else if info.provider = "tmdb"
                metas = Folder_TmdbMetas(results[i], info)
                if type(results[i]) <> "roAssociativeArray" then Folder_Fail("TMDB", 0)
            else if info.provider = "trakt"
                metas = Folder_TraktMetas(info.src, results[i], codes[i])
            else if info.provider = "mdblist"
                metas = Folder_MdbMetas(info.src, integ)
            end if
            groups = [{ title: Str_Of(info.title), metas: metas }]
            if (Str_Of(info.mode) = "person" or Str_Of(info.mode) = "director") and type(metas) = "roArray"
                movies = []
                shows = []
                for each mt in metas
                    if mt["type"] = "series" then shows.Push(mt) else movies.Push(mt)
                end for
                groups = [{ title: L("Películas"), metas: movies }, { title: L("Series"), metas: shows }]
            end if
            for each grp in groups
                metas = grp.metas
                info.title = grp.title
                if type(metas) = "roArray" and metas.Count() > 0
                    title = Str_Glyphs(Str_Of(info.title)).Trim()
                    shape = Catalog_Shape(metas)
                    limit = prefs.rowSize
                    if grid then limit = 200
                    batch = []
                    for each meta in metas
                        if batch.Count() >= limit then exit for
                        if type(meta) = "roAssociativeArray" and IsStr(meta.id)
                            kind = Str_Of(info.kind)
                            if kind = "" then kind = Str_Of(meta["type"])
                            batch.Push(Catalog_ItemData(meta, kind, ""))
                        end if
                    end for
                    Names_Items(batch)
                    cols = batch.Count()
                    if grid then cols = Folder_GridCols(shape)
                    row = invalid
                    part = 0
                    for k = 0 to batch.Count() - 1
                        if k mod cols = 0
                            row = root.createChild("ContentNode")
                            if part = 0 then row.title = title
                            row.addFields({ shape: shape, key: "all:" + title + "#" + part.ToStr(), gridPart: part })
                            part = part + 1
                        end if
                        Content_Item(row, batch[k])
                    end for
                end if
            end for
        end for
    end if
    if m.folderFails <> invalid then m.top.folderFails = m.folderFails
    m.top.content = root
end sub


function Folder_TmdbUrl(src as object, key as string, lang as string) as dynamic
    api = "https://api.themoviedb.org/3"
    kind = UCase(Str_Of(src.tmdbSourceType))
    id = Str_Any(src.tmdbId)
    media = "movie"
    if UCase(Str_Of(src.mediaType)) = "TV" or kind = "NETWORK" then media = "tv"
    title = Str_Of(src.title)
    q = "api_key=" + key + "&language=" + lang
    if kind = "COLLECTION" and id <> "" then return { url: api + "/collection/" + id + "?" + q, provider: "tmdb", kind: "movie", mode: "parts", title: title }
    if kind = "LIST" and id <> "" then return { url: api + "/list/" + id + "?" + q, provider: "tmdb", kind: "", mode: "items", media: media, title: title }
    if (kind = "PERSON" or kind = "DIRECTOR") and id <> "" then return { url: api + "/person/" + id + "/combined_credits?" + q, provider: "tmdb", kind: "", mode: LCase(kind), media: media, title: title }
    sortBy = Str_Of(src.sortBy)
    if sortBy = "" or sortBy = "original"
        sortBy = "popularity.desc"
    end if
    params = [q, "page=1", "sort_by=" + sortBy]
    filters = src.filters
    if type(filters) <> "roAssociativeArray" then filters = {}
    tv = media = "tv"
    pairs = [["withGenres", "with_genres"], ["withoutGenres", "without_genres"], ["voteAverageGte", "vote_average.gte"], ["voteAverageLte", "vote_average.lte"], ["voteCountGte", "vote_count.gte"], ["withOriginalLanguage", "with_original_language"], ["withOriginCountry", "with_origin_country"], ["withKeywords", "with_keywords"], ["withoutKeywords", "without_keywords"], ["withCompanies", "with_companies"], ["withoutCompanies", "without_companies"], ["withoutWatchProviders", "without_watch_providers"]]
    for each pr in pairs
        v = Str_Any(filters[pr[0]])
        if pr[0] = "voteAverageLte" and (v = "0" or v = "0.0") then v = ""
        if v <> "" then params.Push(pr[1] + "=" + v.EncodeUriComponent())
    end for
    gte = Str_Any(filters.releaseDateGte)
    lte = Str_Any(filters.releaseDateLte)
    if tv
        if gte <> "" then params.Push("first_air_date.gte=" + gte)
        if lte <> "" then params.Push("first_air_date.lte=" + lte)
        if Str_Any(filters.withNetworks) <> "" then params.Push("with_networks=" + Str_Any(filters.withNetworks).EncodeUriComponent())
    else
        if gte <> "" then params.Push("primary_release_date.gte=" + gte)
        if lte <> "" then params.Push("primary_release_date.lte=" + lte)
    end if
    year = ToInt(filters.year, 0)
    if year > 0
        if tv then params.Push("first_air_date_year=" + year.ToStr()) else params.Push("year=" + year.ToStr())
    end if
    if Str_Any(filters.withWatchProviders) <> ""
        region = Str_Any(filters.watchRegion)
        if region = "" then region = "US"
        params.Push("watch_region=" + region)
        params.Push("with_watch_providers=" + Str_Any(filters.withWatchProviders).EncodeUriComponent())
        params.Push("with_watch_monetization_types=" + "flatrate|free|ads|rent|buy".EncodeUriComponent())
    end if
    if kind = "COMPANY" and id <> "" then params.Push("with_companies=" + id)
    if kind = "NETWORK" and id <> ""
        params.Push("with_networks=" + id)
        params.Push("with_status=" + "0|3|4".EncodeUriComponent())
    end if
    return { url: api + "/discover/" + media + "?" + params.Join("&"), provider: "tmdb", kind: "", mode: "results", media: media, title: title }
end function

function Folder_TmdbMeta(item as dynamic, media as string) as dynamic
    if type(item) <> "roAssociativeArray" or item.id = invalid then return invalid
    m2 = Str_Of(item.media_type)
    if m2 = "" then m2 = media
    if m2 <> "movie" and m2 <> "tv" then return invalid
    name = Str_Of(item.title)
    if name = "" then name = Str_Of(item.name)
    if name = "" then return invalid
    kind = "movie"
    if m2 = "tv" then kind = "series"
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

function Folder_TmdbMetas(data as dynamic, info as object) as object
    out = []
    if type(data) <> "roAssociativeArray" then return out
    list = invalid
    media = Str_Of(info.media)
    if info.mode = "parts"
        list = data.parts
        media = "movie"
    else if info.mode = "items"
        list = data.items
    else if info.mode = "person"
        list = data.cast
    else if info.mode = "director"
        crew = []
        if type(data.crew) = "roArray"
            for each c in data.crew
                if type(c) = "roAssociativeArray" and LCase(Str_Of(c.job)) = "director" then crew.Push(c)
            end for
        end if
        list = crew
    else
        list = data.results
    end if
    if type(list) <> "roArray" then return out
    if Str_Of(info.mode) = "person" or Str_Of(info.mode) = "director" then list = Folder_ByVotes(list)
    seen = {}
    for each item in list
        meta = Folder_TmdbMeta(item, media)
        if meta <> invalid and not seen.DoesExist(meta.id)
            seen[meta.id] = true
            out.Push(meta)
        end if
    end for
    return out
end function

function Folder_ByVotes(list as object) as object
    pool = []
    for each item in list
        if type(item) = "roAssociativeArray" then pool.Push(item)
    end for
    out = []
    while pool.Count() > 0 and out.Count() < 60
        best = 0
        for i = 1 to pool.Count() - 1
            if ToInt(pool[i].vote_count, 0) > ToInt(pool[best].vote_count, 0) then best = i
        end for
        out.Push(pool[best])
        pool.Delete(best)
    end while
    return out
end function

function Folder_TraktMedia(src as object) as string
    mt = UCase(Str_Of(src.mediaType))
    if mt = "TV" or mt = "SHOW" or mt = "SERIES" then return "show"
    return "movie"
end function

function Folder_TraktRequest(src as object, media as string) as dynamic
    client = Key_TraktId(St_Integrations())
    listId = Str_Any(src.traktListId).Trim()
    if client = "" or listId = "" then return invalid
    if media = "" then media = Folder_TraktMedia(src)
    sortBy = LCase(Str_Of(src.sortBy).Trim())
    allowed = { rank: true, added: true, title: true, released: true, runtime: true, popularity: true, percentage: true, votes: true }
    if not allowed.DoesExist(sortBy) then sortBy = "rank"
    sortHow = LCase(Str_Of(src.sortHow).Trim())
    if sortHow <> "desc" then sortHow = "asc"
    headers = { "Content-Type": "application/json", "trakt-api-version": "2", "trakt-api-key": client }
    url = "https://api.trakt.tv/lists/" + listId.EncodeUriComponent() + "/items/" + media + "?extended=full,images&page=1&limit=60&sort_by=" + sortBy + "&sort_how=" + sortHow
    return { url: url, headers: headers }
end function

function Folder_TraktGet(req as object, auth as boolean) as object
    headers = {}
    for each k in req.headers
        headers[k] = req.headers[k]
    end for
    if auth then headers["Authorization"] = "Bearer " + St_Integrations().traktToken
    return Http_Request("GET", req.url, headers, invalid, 20000)
end function

function Folder_TraktMetas(src as object, first as dynamic, firstCode as integer) as object
    out = []
    media = Folder_TraktMedia(src)
    req = Folder_TraktRequest(src, media)
    if req = invalid
        Folder_Fail("Trakt", 0)
        return out
    end if
    r = { code: firstCode, json: first }
    token = St_Integrations().traktToken <> ""
    if r.code = 0 or r.code = 429 or r.code >= 500
        r = Folder_TraktGet(req, false)
    end if
    if r.code = 403 or r.code = 0
        for each ua in ["Nuvio/" + CreateObject("roAppInfo").GetVersion(), "okhttp/4.12.0", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/137.0.0.0 Safari/537.36"]
            r2 = Folder_TraktRaw(req, ua)
            if r2.code >= 200 and r2.code < 300
                r = r2
                exit for
            end if
            if r2.code <> 0 then r = r2
        end for
    end if
    if (r.code = 401 or r.code = 403 or r.code = 404) and token
        r2 = Folder_TraktGet(req, true)
        if r2.code >= 200 and r2.code < 300 or r.code = 0 then r = r2
    end if
    if (type(r.json) <> "roArray" or r.json.Count() = 0) and r.code >= 200 and r.code < 300
        r = Folder_TraktGet(Folder_TraktRequest(src, "movie,show"), token)
    end if
    if r.code = 403
        alt = Folder_TraktOwnerRequest(req, Str_Any(src.traktListId).Trim(), media, token)
        if alt <> invalid
            r2 = Folder_TraktGet(alt, token)
            if r2.code >= 200 and r2.code < 300 then r = r2
        end if
    end if
    if type(r.json) <> "roArray"
        if r.code = 404
            Folder_Fail(L("Trakt: lista privada o eliminada"), r.code)
        else
            Folder_Fail("Trakt" + Folder_TraktWhy(r) + " · " + L("lista") + " " + Str_Any(src.traktListId), r.code)
        end if
        return out
    end if
    for each entry in r.json
        if type(entry) = "roAssociativeArray"
            kindKey = media
            e = entry[kindKey]
            if type(e) <> "roAssociativeArray"
                kindKey = Str_Of(entry["type"])
                if kindKey = "movie" or kindKey = "show" then e = entry[kindKey]
            end if
            if type(e) = "roAssociativeArray"
                ids = e.ids
                if type(ids) <> "roAssociativeArray" then ids = {}
                id = Str_Of(ids.imdb)
                if id = "" and ids.tmdb <> invalid then id = "tmdb:" + Str_Any(ids.tmdb)
                if id <> "" and Str_Of(e.title) <> ""
                    kind = "movie"
                    if kindKey = "show" then kind = "series"
                    poster = ""
                    if Left(id, 2) = "tt" then poster = "https://images.metahub.space/poster/medium/" + id + "/img"
                    if poster = "" then poster = Folder_TraktImage(e.images, ["poster"])
                    back = Folder_TraktImage(e.images, ["fanart", "banner", "thumb"])
                    if back = "" and Left(id, 2) = "tt" then back = "https://images.metahub.space/background/medium/" + id + "/img"
                    out.Push({ id: id, type: kind, name: Str_Of(e.title), poster: poster, background: back, description: Str_Of(e.overview), releaseInfo: Str_Any(e.year), logo: Folder_TraktImage(e.images, ["logo", "clearart"]) })
                end if
            end if
        end if
    end for
    return out
end function

sub Folder_Fail(name as string, code as integer)
    if m.folderFails = invalid then m.folderFails = []
    text = name
    if code > 0
        text = text + " (" + code.ToStr() + ")"
    else if code = 0
        text = text + " (" + L("sin respuesta") + ")"
    end if
    for each f in m.folderFails
        if f = text then return
    end for
    m.folderFails.Push(text)
end sub

function Folder_TraktImage(images as dynamic, keys as object) as string
    if type(images) <> "roAssociativeArray" then return ""
    for each k in keys
        list = images[k]
        if type(list) = "roArray" and list.Count() > 0 and IsStr(list[0]) and list[0] <> ""
            path = list[0]
            if Left(path, 4) <> "http" then path = "https://" + path
            return path
        end if
    end for
    return ""
end function

function Folder_MdbMetas(src as object, integ as object) as object
    out = []
    r = Mdb_Get("/lists/" + Str_Any(src.listId) + "/items?limit=40", integ, 20000)
    data = r.json
    lists = []
    if type(data) = "roArray" then lists.Push(data)
    if type(data) = "roAssociativeArray"
        if type(data.movies) = "roArray" then lists.Push(data.movies)
        if type(data.shows) = "roArray" then lists.Push(data.shows)
    end if
    for each list in lists
        for each it in list
            if type(it) = "roAssociativeArray"
                id = Str_Of(it.imdb_id)
                if id = "" and it.id <> invalid then id = "tmdb:" + Str_Any(it.id)
                kind = "movie"
                if LCase(Str_Of(it.mediatype)) = "show" then kind = "series"
                if id <> "" and Str_Of(it.title) <> "" then out.Push({ id: id, type: kind, name: Str_Of(it.title), poster: Str_Of(it.poster), background: "", description: "", releaseInfo: Str_Any(it.release_year) })
            end if
        end for
    end for
    return out
end function

function Folder_Back(folder as object) as string
    if Str_Of(folder.backdrop) <> "" then return folder.backdrop
    return Str_Of(folder.cover)
end function

function Disc_Filter(cat as object) as string
    if type(cat.extra) = "roArray"
        for each e in cat.extra
            if type(e) = "roAssociativeArray" and Bool_Of(e.isRequired, false) and type(e.options) = "roArray" and e.options.Count() > 0 then return LCase(Str_Of(e.name))
        end for
    end if
    return "genre"
end function

function Disc_Usable(cat as object) as boolean
    if not Addon_RequiresExtra(cat) then return true
    if type(cat.extra) <> "roArray" then return false
    for each e in cat.extra
        if type(e) = "roAssociativeArray" and Bool_Of(e.isRequired, false)
            if type(e.options) <> "roArray" or e.options.Count() = 0 then return false
        end if
    end for
    return true
end function

function Disc_Genres(cat as object) as object
    out = []
    want = Disc_Filter(cat)
    if type(cat.extra) = "roArray"
        for each e in cat.extra
            if type(e) = "roAssociativeArray" and LCase(Str_Of(e.name)) = want and type(e.options) = "roArray"
                for each o in e.options
                    if IsStr(o) and o.Trim() <> "" then out.Push(o.Trim())
                end for
            end if
        end for
    end if
    if out.Count() = 0 and type(cat.genres) = "roArray"
        for each o in cat.genres
            if IsStr(o) and o.Trim() <> "" then out.Push(o.Trim())
        end for
    end if
    return out
end function

function Disc_Skip(cat as object) as boolean
    if type(cat.extra) = "roArray"
        for each e in cat.extra
            if type(e) = "roAssociativeArray" and LCase(Str_Of(e.name)) = "skip" then return true
        end for
    end if
    if type(cat.extraSupported) = "roArray"
        for each e in cat.extraSupported
            if IsStr(e) and LCase(e) = "skip" then return true
        end for
    end if
    return false
end function

function Folder_TraktRaw(req as object, ua as string) as object
    port = CreateObject("roMessagePort")
    t = CreateObject("roUrlTransfer")
    t.SetUrl(req.url)
    t.SetPort(port)
    t.EnableEncodings(true)
    t.RetainBodyOnError(true)
    t.SetCertificatesFile("common:/certs/ca-bundle.crt")
    t.AddHeader("Accept", "application/json")
    t.AddHeader("User-Agent", ua)
    for each k in req.headers
        t.AddHeader(k, req.headers[k])
    end for
    out = { code: 0, body: "", json: invalid }
    if not t.AsyncGetToString() then return out
    msg = wait(20000, port)
    if type(msg) = "roUrlEvent"
        out.code = msg.GetResponseCode()
        out.body = msg.GetString()
        if out.body <> "" then out.json = ParseJson(out.body)
    else
        t.AsyncCancel()
    end if
    return out
end function

function Folder_TraktWhy(r as object) as string
    body = LCase(Str_Of(r.body))
    if body = "" then return ""
    if Instr(1, body, "cloudflare") > 0 or Instr(1, body, "<html") > 0 then return " · Cloudflare"
    if type(r.json) = "roAssociativeArray"
        why = Str_Of(r.json.error_description)
        if why = "" then why = Str_Of(r.json.error)
        if why = "" then why = Str_Of(r.json.message)
        if why <> "" then return " · " + Left(why, 60)
    end if
    return ""
end function

function Folder_TraktOwnerRequest(req as object, listId as string, media as string, token as boolean) as dynamic
    info = Folder_TraktGet({ url: "https://api.trakt.tv/lists/" + listId.EncodeUriComponent(), headers: req.headers }, token)
    if type(info.json) <> "roAssociativeArray" then return invalid
    user = info.json.user
    if type(user) <> "roAssociativeArray" then return invalid
    slug = ""
    if type(user.ids) = "roAssociativeArray" then slug = Str_Of(user.ids.slug)
    if slug = "" then slug = Str_Of(user.username)
    listSlug = ""
    if type(info.json.ids) = "roAssociativeArray" then listSlug = Str_Of(info.json.ids.slug)
    if listSlug = "" then listSlug = listId
    if slug = "" then return invalid
    q = Mid(req.url, Instr(1, req.url, "?"))
    return { url: "https://api.trakt.tv/users/" + slug.EncodeUriComponent() + "/lists/" + listSlug.EncodeUriComponent() + "/items/" + media + q, headers: req.headers }
end function

' ---- INICIO: 15 carriles fijos --------------------------------------------
' Slots: 0 Trending movies, 1 Trending series, 10..21 plataformas (película, serie)
' Netflix, Disney, HBO, Prime, Apple TV, Paramount; 100 Eventos en vivo.
function Home_InicioSlot(r as object) as integer
    if Bool_Of(r.events, false) then return 100
    kind = Str_Of(r.kind)
    if kind <> "movie" and kind <> "series" then return -1
    name = LCase(Str_Of(r.name))
    addon = LCase(Str_Of(r.addon))
    source = LCase(Str_Of(r.source))
    key = LCase(Str_Of(r.key))
    if Instr(1, addon, "lumire") > 0 or Instr(1, addon, "torrentclaw") > 0 then return -1
    if Left(key, 13) = "tmdb-trending" or Left(key, 12) = "tmdb-popular" then return -1
    off = 0
    if kind = "series" then off = 1
    if source <> "tmdb" and Instr(1, name, "tmdb") = 0 and (Instr(1, name, "trending") > 0 or Instr(1, name, "treiding") > 0) then return off
    pk = Home_ProviderKey(Str_Of(r.name))
    if pk = "" then pk = Home_ProviderKey(Str_Of(r.addon))
    idx = -1
    if pk = "netflix" then idx = 0
    if pk = "disney" then idx = 1
    if pk = "max" then idx = 2
    if pk = "prime" then idx = 3
    if pk = "apple" then idx = 4
    if pk = "paramount" then idx = 5
    if idx < 0 then return -1
    return 10 + idx * 2 + off
end function

function Home_InicioRows(rows as object) as object
    bySlot = {}
    for each r in rows
        if type(r) = "roAssociativeArray" and type(r.items) = "roArray" and r.items.Count() > 0
            slot = Home_InicioSlot(r)
            if slot >= 0 and not bySlot.DoesExist(slot.ToStr()) then bySlot[slot.ToStr()] = r
        end if
    end for
    out = []
    order = [0, 1, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 100]
    for each slot in order
        if bySlot.DoesExist(slot.ToStr()) then out.Push(bySlot[slot.ToStr()])
    end for
    return out
end function

' ---- DEPORTES ----------------------------------------------------------------
' 0 eventos de fútbol en vivo, 10 otros eventos/deportes en vivo,
' 20 canales de fútbol en vivo, 30 canales de fútbol, 40 otros canales.
function Home_SportsRank(r as object) as integer
    text = LCase(Str_Of(r.name) + " " + Str_Of(r.key))
    kind = LCase(Str_Of(r.kind))
    isChannel = kind = "channel" or kind = "channels" or Instr(1, text, "canal") > 0 or Instr(1, text, "channel") > 0
    isFootball = false
    for each w in ["futbol", "fútbol", "football", "soccer", "liga", "premier", "champions", "libertadores", "copa", "mls", "uefa", "fifa", "mundial", "concacaf", "bundesliga", "serie a", "ligue", "goles"]
        if Instr(1, text, w) > 0 then isFootball = true
    end for
    isLive = false
    for each w in ["vivo", "live", "directo", "ahora", "hoy", "today", "evento", "event", "partido", "match"]
        if Instr(1, text, w) > 0 then isLive = true
    end for
    if not isChannel
        if isFootball then return 0
        return 10
    end if
    if isFootball and isLive then return 20
    if isFootball then return 30
    return 40
end function

function Home_SportsRows(rows as object) as object
    ranked = []
    for i = 0 to rows.Count() - 1
        r = rows[i]
        if type(r) = "roAssociativeArray" and type(r.items) = "roArray" and r.items.Count() > 0
            kind = LCase(Str_Of(r.kind))
            if kind <> "movie" and kind <> "series" then ranked.Push({ row: r, rank: Home_SportsRank(r) * 1000 + i })
        end if
    end for
    out = []
    while ranked.Count() > 0
        best = 0
        for j = 1 to ranked.Count() - 1
            if ranked[j].rank < ranked[best].rank then best = j
        end for
        out.Push(ranked[best].row)
        ranked.Delete(best)
    end while
    return out
end function

' Películas: carriles que NO deben aparecer en la pantalla principal.
' Solo se ocultan del carrusel; los addons y catálogos permanecen intactos.
function Home_MovieNameBlocked(name as dynamic, addon as dynamic) as boolean
    n = LCase(Str_Of(name))
    a = LCase(Str_Of(addon))
    both = a + " " + n
    isTmdb = Instr(1, both, "tmdb") > 0
    if isTmdb and (Instr(1, n, "popular") > 0 or Instr(1, n, "top rated") > 0 or Instr(1, n, "top-rated") > 0 or Instr(1, n, "toprated") > 0) then return true
    ' Películas: sin ningún carril de Lumiere (Trending ni Popular).
    if Instr(1, both, "lumire") > 0 or Instr(1, both, "lumiere") > 0 or Instr(1, both, "lumiri") > 0 then return true
    if Instr(1, both, "aledx") > 0 then return true
    if Instr(1, n, "alex") > 0 and (Instr(1, n, "pel") > 0 or Instr(1, n, "movie") > 0) then return true
    if Instr(1, n, "nuevos estrenos") > 0 then return true
    if Instr(1, both, "latinobrid") > 0 then return true
    if Instr(1, n, "popular movies") > 0 or Instr(1, n, "popular pel") > 0 or (Instr(1, n, "pel") > 0 and Instr(1, n, "populares") > 0) then return true
    if Instr(1, n, "movies by year") > 0 or Instr(1, n, "movies bu year") > 0 or Instr(1, n, "by year") > 0 or Instr(1, n, "bu yeard") > 0 or Instr(1, n, "by yeard") > 0 then return true
    if Instr(1, n, "featured") > 0 then return true
    return false
end function

function Home_MovieRailHidden(c as object) as boolean
    n = LCase(Str_Of(c.name))
    a = LCase(Str_Of(c.addon))
    if Home_MovieNameBlocked(c.name, c.addon) then return true
    for each w in ["independent", "festival", "documentar", "by language", "by lenguaje", "international", "upcoming", "urcoming", "acclaimed", "aclamaimed"]
        if Instr(1, n, w) > 0 then return true
    end for
    if Instr(1, n, "popular") > 0 and (Instr(1, a, "lumire") > 0 or Instr(1, n, "lumire") > 0) then return true
    return false
end function

' Películas: si hay dos carriles "Trending Movies", se elimina el primero y se deja el segundo.
function Home_KeepSecondTrendingMovies(rows as object) as object
    lastIdx = -1
    total = 0
    for i = 0 to rows.Count() - 1
        if Home_IsTrendingMoviesRow(rows[i])
            lastIdx = i
            total = total + 1
        end if
    end for
    if total < 2 then return rows
    out = []
    for i = 0 to rows.Count() - 1
        if not Home_IsTrendingMoviesRow(rows[i]) or i = lastIdx then out.Push(rows[i])
    end for
    return out
end function

function Home_IsTrendingMoviesRow(r as dynamic) as boolean
    if type(r) <> "roAssociativeArray" then return false
    if LCase(Str_Of(r.kind)) <> "movie" then return false
    if Left(LCase(Str_Of(r.key)), 13) = "tmdb-trending" then return false
    return LCase(Str_Of(r.name).Trim()) = "trending movies"
end function


' ---- PELÍCULAS: 14 carriles exclusivos -----------------------------------------
' Slots: 0 Trending (1), 1 Netflix (2), 2 Disney (2), 3 HBO/Max (2), 4 Prime Video (2),
' 5 Paramount (1), 6 Apple TV (1), 7 Hulu (1), 8 Crunchyroll (1), 9 Family Movies (1).
' Solo oculta carriles del carrusel; addons y catálogos permanecen intactos.
function Home_MovieSlot(name as dynamic, addon as dynamic, key as dynamic, source as dynamic) as integer
    n = LCase(Str_Of(name)).Trim()
    a = LCase(Str_Of(addon))
    k = LCase(Str_Of(key))
    s = LCase(Str_Of(source))
    if Instr(1, a, "lumire") > 0 or Instr(1, a, "torrentclaw") > 0 then return -1
    if Left(k, 13) = "tmdb-trending" or Left(k, 12) = "tmdb-popular" then return -1
    if (Instr(1, n, "trending") > 0 or Instr(1, n, "treiding") > 0) and Instr(1, n, "tmdb") = 0 and s <> "tmdb" then return 0
    if Instr(1, n, "netflix") > 0 then return 1
    if Instr(1, n, "disney") > 0 then return 2
    if Instr(1, n, "hbo") > 0 or n = "max" or Instr(1, n, "max / hbo") > 0 then return 3
    if Instr(1, n, "prime") > 0 or Instr(1, n, "amazon video") > 0 then return 4
    if Instr(1, n, "paramount") > 0 then return 5
    if Instr(1, n, "apple tv") > 0 or Instr(1, n, "appletv") > 0 then return 6
    if Instr(1, n, "hulu") > 0 then return 7
    if Instr(1, n, "crunchyroll") > 0 then return 8
    if Instr(1, n, "family") > 0 then return 9
    return -1
end function

function Home_MovieSlotCap(slot as integer) as integer
    if slot >= 1 and slot <= 4 then return 2
    return 1
end function

function Home_MovieSlots(rows as object) as object
    buckets = []
    for i = 0 to 9
        buckets.Push([])
    end for
    for each r in rows
        if type(r) = "roAssociativeArray" and LCase(Str_Of(r.kind)) = "movie" and type(r.items) = "roArray" and r.items.Count() > 0
            slot = Home_MovieSlot(r.name, r.addon, r.key, r.source)
            if slot >= 0 then buckets[slot].Push(r)
        end if
    end for
    out = []
    for slot = 0 to 9
        b = buckets[slot]
        if slot = 0
            ' Un solo Trending Movies: se conserva el último (el segundo).
            if b.Count() > 0 then out.Push(b[b.Count() - 1])
        else
            cap = Home_MovieSlotCap(slot)
            for j = 0 to b.Count() - 1
                if j < cap then out.Push(b[j])
            end for
        end if
    end for
    return out
end function
