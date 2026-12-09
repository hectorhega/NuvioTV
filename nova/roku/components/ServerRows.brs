function Srv_HomeRows(limit as integer, kindFilter = "" as string) as object
    ' Nova TV Premium: sin filas de estrenos de plataformas (no tienen fuentes legales).
    return []
    rows = []
    ' Inicio solo usa carriles de plataformas: no se cargan bibliotecas de servidor.
    srvList = Srv_List()
    if kindFilter = "" then srvList = []
    for each sv in srvList
        if sv.on <> false and type(sv.libs) = "roArray"
            for each lib in sv.libs
                ' Mantener bibliotecas de servidor en ambas secciones, filtradas
                ' estrictamente por tipo para no mezclar películas y series.
                if kindFilter = "" or LCase(Str_Of(lib.kind)) = LCase(kindFilter)
                    if lib.on <> false
                        row = Srv_LibraryRow(sv, lib, limit)
                        if row <> invalid then rows.Push(row)
                    end if
                end if
            end for
        end if
    end for

    if kindFilter = ""
        rows.Append(Srv_TmdbProviderRowsAll(limit))
    else
        rows.Append(Srv_TmdbHomeRows(kindFilter, limit))
    end if
    return rows
end function

function Srv_TmdbProviderList() as object
    return [
        { id: "8", name: "Netflix", key: "netflix" },
        { id: "337", name: "Disney+", key: "disney" },
        { id: "1899", name: "HBO / Max", key: "max" },
        { id: "119", name: "Prime Video", key: "prime" },
        { id: "531", name: "Paramount+", key: "paramount" },
        { id: "350", name: "Apple TV", key: "apple" },
        { id: "15", name: "Hulu", key: "hulu", region: "US" },
        { id: "283", name: "Crunchyroll", key: "crunchyroll" },
        { id: "43", name: "Starz", key: "starz", region: "US" }
    ]
end function

' Región de consulta TMDB de cada plataforma (MX salvo que la plataforma indique otra).
function Srv_ProviderRegion(provider as object) as string
    if type(provider) = "roAssociativeArray" and provider.DoesExist("region") then return provider.region
    return "MX"
end function

function Srv_TmdbHomeUrls(media as string, key as string, lang as string) as object
    urls = []
    api = "https://api.themoviedb.org/3"
    tmdbType = "movie"
    if media = "series" then tmdbType = "tv"
    urls.Push(api + "/trending/" + tmdbType + "/week?api_key=" + key + "&language=" + lang)
    urls.Push(api + "/" + tmdbType + "/popular?api_key=" + key + "&language=" + lang)
    for each provider in Srv_TmdbProviderList()
        filter = "api_key=" + key + "&language=" + lang + "&watch_region=" + Srv_ProviderRegion(provider) + "&with_watch_providers=" + provider.id + "&with_watch_monetization_types=flatrate%7Cfree%7Cads&sort_by=popularity.desc&page=1"
        urls.Push(api + "/discover/" + tmdbType + "?" + filter)
    end for
    return urls
end function

function Srv_TmdbHomeRows(kindFilter as string, limit as integer) as object
    rows = []
    media = LCase(kindFilter)
    if media <> "movie" and media <> "series" then return rows
    integ = St_Integrations()
    key = Key_Tmdb(integ)
    if key = "" then key = Config_TmdbKey()
    if key = "" then return rows
    urls = Srv_TmdbHomeUrls(media, key, Tmdb_Lang())
    data = Http_FetchHook(urls, 9000, 0, 12, invalid).data
    return Srv_TmdbRowsFromData(data, media, limit, 0)
end function

' En Inicio se consultan películas y series en una sola tanda concurrente,
' evitando esperar una tanda TMDB completa antes de iniciar la otra.
function Srv_TmdbHomeRowsAll(limit as integer) as object
    rows = []
    integ = St_Integrations()
    key = Key_Tmdb(integ)
    if key = "" then key = Config_TmdbKey()
    if key = "" then return rows
    lang = Tmdb_Lang()
    urls = Srv_TmdbHomeUrls("movie", key, lang)
    urls.Append(Srv_TmdbHomeUrls("series", key, lang))
    data = Http_FetchHook(urls, 9000, 0, 22, invalid).data
    rows.Append(Srv_TmdbRowsFromData(data, "movie", limit, 0))
    rows.Append(Srv_TmdbRowsFromData(data, "series", limit, 2 + Srv_TmdbProviderList().Count()))
    return rows
end function

function Srv_TmdbRowsFromData(data as dynamic, media as string, limit as integer, offset as integer) as object
    rows = []
    if type(data) <> "roArray" or data.Count() < offset + 2 then return rows
    tmdbType = "movie"
    if media = "series" then tmdbType = "tv"

    trending = Srv_TmdbItems(data[offset], tmdbType, limit)
    if trending.Count() > 0
        rows.Push({ key: "tmdb-trending:" + media, name: "TMDB Trending", kind: media, shape: "poster", items: trending, source: "TMDB", rail: "trending" })
    end if

    popular = Srv_TmdbItems(data[offset + 1], tmdbType, limit)
    if popular.Count() > 0
        rows.Push({ key: "tmdb-popular:" + media, name: "TMDB Popular", kind: media, shape: "poster", items: popular, source: "TMDB", rail: "popular" })
    end if

    providers = Srv_TmdbProviderList()
    for i = 0 to providers.Count() - 1
        idx = offset + i + 2
        if idx < data.Count()
            provider = providers[i]
            items = Srv_TmdbItems(data[idx], tmdbType, limit)
            if items.Count() > 0
                providerRowName = provider.name
                if media = "series" then providerRowName = "Series " + provider.name
                rows.Push({ key: "tmdb-provider:" + provider.key + ":" + media, name: providerRowName, kind: media, shape: "poster", items: items, source: "TMDB", provider: provider.key })
            end if
        end if
    end for
    return rows
end function

function Srv_TmdbItems(response as dynamic, media as string, limit as integer) as object
    out = []
    if type(response) <> "roAssociativeArray" or type(response.results) <> "roArray" then return out
    seen = {}
    for each item in response.results
        meta = Folder_TmdbMeta(item, media)
        if meta <> invalid and not seen.DoesExist(meta.id)
            seen[meta.id] = true
            itemKind = media
            if media = "tv" then itemKind = "series"
            out.Push(Catalog_ItemData(meta, itemKind, ""))
            if limit > 0 and out.Count() >= limit then exit for
        end if
    end for
    return out
end function

function Srv_LibraryRow(sv as object, lib as object, limit as integer) as dynamic
    itemType = "Movie"
    if lib.kind = "series" then itemType = "Series"
    if limit < 10 then limit = 20
    q = Srv_UserQuery(sv)
    q.Append([["parentId", lib.id], ["recursive", "true"], ["includeItemTypes", itemType], ["fields", "ProviderIds,Overview,Genres,ProductionYear"], ["sortBy", "DateCreated,SortName"], ["sortOrder", "Descending"], ["limit", limit.ToStr()], ["imageTypeLimit", "1"], ["enableImageTypes", "Primary,Backdrop"]])
    r = Srv_Get(sv, Srv_ItemsPath(sv), q, 20000)
    items = Srv_J(r.json, "Items")
    if type(items) <> "roArray" then return invalid
    out = []
    for each it in items
        ids = Srv_Ids(it)
        mid = ""
        if Left(ids.imdb, 2) = "tt" then mid = ids.imdb
        if mid = "" and ids.tmdb <> "" then mid = "tmdb:" + ids.tmdb
        if mid <> ""
            iid = Str_Of(Srv_J(it, "Id"))
            genres = Srv_J(it, "Genres")
            if type(genres) <> "roArray" then genres = []
            meta = { id: mid, type: lib.kind, name: Str_Of(Srv_J(it, "Name")), poster: Srv_Image(sv, iid, "Primary", 342), background: Srv_Image(sv, iid, "Backdrop", 1280), releaseInfo: Str_Any(Srv_J(it, "ProductionYear")), genres: genres, description: Str_OneLine(Str_Of(Srv_J(it, "Overview"))) }
            out.Push(Catalog_ItemData(meta, lib.kind, ""))
        end if
    end for
    if out.Count() = 0 then return invalid
    return { key: "srv:" + sv.id + ":" + lib.id, name: lib.name + "  ·  " + sv.name, kind: lib.kind, shape: "poster", items: out }
end function

' Inicio: solo plataformas (Netflix, Disney+, HBO/Max, Prime, Apple TV, Paramount+)
' de películas y series, en una sola tanda. Sin Trending/Popular de TMDB.
function Srv_TmdbProviderRowsAll(limit as integer) as object
    rows = []
    integ = St_Integrations()
    key = Key_Tmdb(integ)
    if key = "" then key = Config_TmdbKey()
    if key = "" then return rows
    lang = Tmdb_Lang()
    api = "https://api.themoviedb.org/3"
    providers = Srv_TmdbProviderList()
    urls = []
    for each media in ["movie", "tv"]
        for each provider in providers
            urls.Push(api + "/discover/" + media + "?api_key=" + key + "&language=" + lang + "&watch_region=" + Srv_ProviderRegion(provider) + "&with_watch_providers=" + provider.id + "&with_watch_monetization_types=flatrate%7Cfree%7Cads&sort_by=popularity.desc&page=1")
        end for
    end for
    data = Http_FetchHook(urls, 9000, 0, 18, invalid).data
    if type(data) <> "roArray" then return rows
    n = providers.Count()
    for mi = 0 to 1
        media = "movie"
        tmdbType = "movie"
        if mi = 1
            media = "series"
            tmdbType = "tv"
        end if
        for i = 0 to n - 1
            idx = mi * n + i
            if idx < data.Count()
                items = Srv_TmdbItems(data[idx], tmdbType, limit)
                if items.Count() > 0
                    nm = providers[i].name
                    if media = "series" then nm = "Series " + nm
                    rows.Push({ key: "tmdb-provider:" + providers[i].key + ":" + media, name: nm, kind: media, shape: "poster", items: items, source: "TMDB", provider: providers[i].key })
                end if
            end if
        end for
    end for
    return rows
end function
