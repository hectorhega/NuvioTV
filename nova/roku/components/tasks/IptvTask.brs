sub init()
    m.top.functionName = "execute"
end sub

sub execute()
    id = m.top.listId
    cachePath = Iptv_CachePath(id)
    cached = Iptv_ReadCache(cachePath)
    now = CreateObject("roDateTime").AsSeconds()

    ' Caché reciente (menos de 12 horas): se usa directo
    if not m.top.force and cached <> invalid
        age = now - ToInt(cached.t, 0)
        if age >= 0 and age < 43200
            cached.ok = true
            cached.fromCache = true
            m.top.result = cached
            return
        end if
    end if

    parsed = invalid
    errText = ""
    if m.top.kind = "xtream"
        fx = Iptv_Xtream(m.top.url, m.top.user, m.top.pass)
        if fx.ok
            parsed = fx.parsed
        else
            errText = fx.error
        end if
    else
        download = Iptv_Download(m.top.url, 60000)
        if download.ok
            parsed = Iptv_Parse(download.text, Iptv_MaxChannels())
            download.text = invalid
        else
            errText = download.error
        end if
    end if

    if parsed <> invalid and parsed.kind = "stream"
        name = m.top.name
        if name = "" then name = Iptv_HostName(m.top.url)
        parsed.channels = [{ n: name, u: m.top.url, l: "", g: "Sin grupo", a: "", r: "" }]
        parsed.groups = [{ name: "Sin grupo", count: 1 }]
        parsed.total = 1
        parsed.kind = "list"
    end if

    if parsed <> invalid and (parsed.kind <> "list" or parsed.channels.Count() = 0)
        parsed = invalid
        errText = L("El contenido no parece una lista M3U válida. Revisa la dirección.")
    end if

    if parsed = invalid
        if cached <> invalid
            cached.ok = true
            cached.fromCache = true
            cached.stale = true
            cached.note = errText
            m.top.result = cached
        else
            m.top.result = { ok: false, error: errText }
        end if
        return
    end if

    entry = { ok: true, t: now, channels: parsed.channels, groups: parsed.groups, total: parsed.total, truncated: parsed.truncated, fromCache: false }
    ' primero se entrega el resultado (la pantalla no espera); la caché se guarda después
    m.top.result = entry
    Iptv_WriteCache(cachePath, entry)
end sub

' ---------------------------------------------------------------
' Perfil Xtream Codes: player_api.php (canales en vivo)
' Si el panel no responde la API, se usa get.php?type=m3u_plus
' ---------------------------------------------------------------
function Iptv_Xtream(server as string, user as string, pass as string) as object
    base = server
    while Right(base, 1) = "/"
        base = Left(base, Len(base) - 1)
    end while
    esc = CreateObject("roUrlTransfer")
    creds = "username=" + esc.Escape(user) + "&password=" + esc.Escape(pass)
    api = base + "/player_api.php?" + creds

    auth = Iptv_Download(api, 30000)
    if auth.ok
        info = ParseJson(auth.text)
        if type(info) = "roAssociativeArray" and type(info.user_info) = "roAssociativeArray"
            ui = info.user_info
            if Str_Any(ui.auth) = "0"
                return { ok: false, error: L("Usuario o contraseña incorrectos.") }
            end if
            status = LCase(Str_Of(ui.status))
            if status <> "" and status <> "active"
                return { ok: false, error: L("La cuenta no está activa ({s}).").Replace("{s}", Str_Of(ui.status)) }
            end if
            catsRes = Iptv_Download(api + "&action=get_live_categories", 60000)
            cats = invalid
            if catsRes.ok then cats = ParseJson(catsRes.text)
            streamsRes = Iptv_Download(api + "&action=get_live_streams", 120000)
            streams = invalid
            if streamsRes.ok
                streams = ParseJson(streamsRes.text)
                streamsRes.text = invalid
            end if
            if type(streams) = "roArray"
                return { ok: true, parsed: Iptv_XtreamBuild(base, user, pass, cats, streams) }
            end if
        end if
    end if

    ' Respaldo: lista m3u_plus del propio panel
    plus = Iptv_Download(base + "/get.php?" + creds + "&type=m3u_plus&output=ts", 120000)
    if plus.ok
        parsed = Iptv_Parse(plus.text, Iptv_MaxChannels())
        if parsed.kind = "list" and parsed.channels.Count() > 0 then return { ok: true, parsed: parsed }
    end if
    err = auth.error
    if auth.ok then err = L("El servidor no devolvió canales. Revisa servidor, usuario y contraseña.")
    return { ok: false, error: err }
end function

function Iptv_XtreamBuild(base as string, user as string, pass as string, cats as dynamic, streams as object) as object
    names = {}
    if type(cats) = "roArray"
        for each c in cats
            if type(c) = "roAssociativeArray" then names[Str_Any(c.category_id)] = Str_Of(c.category_name)
        end for
    end if
    prefix = base + "/live/" + user + "/" + pass + "/"
    channels = []
    groupIndex = {}
    groups = []
    out = { kind: "list", channels: [], groups: [], truncated: false, total: 0 }
    for each sItem in streams
        if channels.Count() >= Iptv_MaxChannels()
            out.truncated = true
            exit for
        end if
        if type(sItem) = "roAssociativeArray"
            sid = Str_Any(sItem.stream_id)
            if sid <> ""
                g = ""
                cid = Str_Any(sItem.category_id)
                if names.DoesExist(cid) then g = names[cid]
                if g = "" then g = "Sin grupo"
                name = Str_Of(sItem.name)
                if name = "" then name = "Canal " + sid
                if not groupIndex.DoesExist(g)
                    groupIndex[g] = groups.Count()
                    groups.Push({ name: g, count: 0 })
                end if
                groups[groupIndex[g]].count = groups[groupIndex[g]].count + 1
                channels.Push({ n: name, u: prefix + sid + ".ts", l: Str_Of(sItem.stream_icon), g: g, a: "", r: "" })
            end if
        end if
    end for
    out.channels = channels
    out.groups = groups
    out.total = channels.Count()
    return out
end function

function Iptv_ReadCache(path as string) as dynamic
    fs = CreateObject("roFileSystem")
    if not fs.Exists(path) then return invalid
    text = ReadAsciiFile(path)
    if text = "" then return invalid
    data = ParseJson(text)
    if type(data) <> "roAssociativeArray" then return invalid
    if type(data.channels) <> "roArray" or type(data.groups) <> "roArray" then return invalid
    return data
end function

sub Iptv_WriteCache(path as string, entry as object)
    save = { t: entry.t, channels: entry.channels, groups: entry.groups, total: entry.total, truncated: entry.truncated }
    WriteAsciiFile(path, FormatJson(save))
end sub

function Iptv_Download(url as string, timeoutMs as integer) as object
    if LCase(Left(url, 5)) = "pkg:/"
        localText = ReadAsciiFile(url)
        if localText = "" then return { ok: false, error: L("La lista está vacía") }
        return { ok: true, text: localText }
    end if
    current = url
    for hop = 0 to 5
        port = CreateObject("roMessagePort")
        t = CreateObject("roUrlTransfer")
        t.SetUrl(current)
        t.SetPort(port)
        t.EnableEncodings(true)
        t.RetainBodyOnError(true)
        t.AddHeader("User-Agent", Iptv_UserAgent())
        t.AddHeader("Accept", "*/*")
        if LCase(Left(current, 6)) = "https:"
            t.SetCertificatesFile("common:/certs/ca-bundle.crt")
            t.InitClientCertificates()
        end if
        file = "tmp:/iptv_download.txt"
        if not t.AsyncGetToFile(file) then return { ok: false, error: L("No se pudo iniciar la conexión") }
        msg = wait(timeoutMs, port)
        if type(msg) <> "roUrlEvent"
            t.AsyncCancel()
            return { ok: false, error: L("Tardó demasiado en responder") }
        end if
        code = msg.GetResponseCode()
        if code = 200
            text = ReadAsciiFile(file)
            DeleteFile(file)
            if text = "" then return { ok: false, error: L("La lista está vacía") }
            return { ok: true, text: text }
        else if code >= 300 and code < 400
            DeleteFile(file)
            location = ""
            heads = msg.GetResponseHeaders()
            if type(heads) = "roAssociativeArray"
                for each k in heads
                    if LCase(k) = "location" then location = Str_Of(heads[k])
                end for
            end if
            if location = "" then return { ok: false, error: L("Error HTTP ") + code.ToStr() }
            current = Iptv_ResolveUrl(current, location)
        else if code < 0
            DeleteFile(file)
            return { ok: false, error: L("Error de red: ") + msg.GetFailureReason() }
        else
            DeleteFile(file)
            return { ok: false, error: L("Error HTTP ") + code.ToStr() }
        end if
    end for
    return { ok: false, error: L("Demasiadas redirecciones") }
end function

function Iptv_ResolveUrl(base as string, location as string) as string
    low = LCase(location)
    if Left(low, 7) = "http://" or Left(low, 8) = "https://" then return location
    scheme = "http://"
    rest = base
    cut = Instr(1, base, "://")
    if cut > 0
        scheme = Left(base, cut + 2)
        rest = Mid(base, cut + 3)
    end if
    slash = Instr(1, rest, "/")
    host = rest
    if slash > 0 then host = Left(rest, slash - 1)
    if Left(location, 1) = "/" then return scheme + host + location
    return scheme + host + "/" + location
end function
