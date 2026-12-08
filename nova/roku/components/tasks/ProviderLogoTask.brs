sub init()
    m.top.functionName = "execute"
end sub

' Pide a TMDB los logos oficiales de las plataformas (Netflix, Disney+, HBO/Max,
' Prime, Paramount+, Apple TV). Si no hay TMDB o falla, devuelve {} y no se muestra nada.
sub execute()
    integ = St_Integrations()
    key = Key_Tmdb(integ)
    if key = "" then key = Config_TmdbKey()
    out = {}
    if key = "" then
        m.top.result = out
        return
    end if
    api = "https://api.themoviedb.org/3/watch/providers/movie?api_key=" + key
    data = Http_FetchHook([api + "&watch_region=MX", api], 12000, 0, 2, invalid).data
    if type(data) = "roArray"
        for each resp in data
            if type(resp) = "roAssociativeArray" and type(resp.results) = "roArray"
                for each p in resp.results
                    if type(p) = "roAssociativeArray"
                        path = Str_Of(p.logo_path)
                        id = ToInt(p.provider_id, 0)
                        k = ""
                        if id = 8 then k = "netflix"
                        if id = 337 then k = "disney"
                        if id = 1899 or id = 384 then k = "max"
                        if id = 119 then k = "prime"
                        if id = 531 then k = "paramount"
                        if id = 350 then k = "apple"
                        if k <> "" and path <> "" and not out.DoesExist(k) then out[k] = "https://image.tmdb.org/t/p/w92" + path
                    end if
                end for
            end if
        end for
    end if
    m.top.result = out
end sub
