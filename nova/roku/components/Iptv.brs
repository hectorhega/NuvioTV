' ---------------------------------------------------------------
' IPTV: listas M3U / M3U8 (almacenamiento + parser)
' Solo se guardan las direcciones (URL) en el registro; el contenido
' de cada lista se descarga y se guarda en caché (cachefs:/).
' ---------------------------------------------------------------

function Iptv_MaxLists() as integer
    return 20
end function

function Iptv_MaxChannels() as integer
    return 12000
end function

function Iptv_UserAgent() as string
    return "VLC/3.0.20 LibVLC/3.0.20"
end function

function Iptv_Section() as object
    return CreateObject("roRegistrySection", "nuviotv_iptv")
end function

function Iptv_FilePaths() as object
    return ["cachefs:/iptv_lists.json", "tmp:/iptv_lists.json"]
end function

function Iptv_ParseLists(text as string) as dynamic
    if text = "" then return invalid
    parsed = ParseJson(text)
    if type(parsed) = "roArray" then return parsed
    return invalid
end function

' Lee primero el archivo (siempre actualizado) y si no existe, el registro
function Iptv_Lists() as object
    lists = invalid
    for each path in Iptv_FilePaths()
        parsed = Iptv_ParseLists(ReadAsciiFile(path))
        if parsed <> invalid
            lists = parsed
            exit for
        end if
    end for
    if lists = invalid
        sec = Iptv_Section()
        if sec.Exists("lists") then lists = Iptv_ParseLists(sec.Read("lists"))
    end if
    if type(lists) <> "roArray"
        lists = []
    end if

    ' Limpiar una sola vez las listas precargadas de TV en vivo.
    ' Después de esta limpieza, el usuario puede agregar sus propias listas.
    sec = Iptv_Section()
    if sec.Read("tv_live_lists_cleared_v1") <> "1"
        lists = []
        Iptv_SaveLists(lists)
        sec.Write("tv_live_lists_cleared_v1", "1")
        sec.Flush()
    end if
    return lists
end function

' Guarda en registro y en archivo. Devuelve true si quedó guardado en alguno.
function Iptv_SaveLists(lists as object) as boolean
    text = FormatJson(lists)
    saved = false
    sec = Iptv_Section()
    if sec.Write("lists", text)
        sec.Flush()
        if sec.Read("lists") = text then saved = true
    end if
    for each path in Iptv_FilePaths()
        if WriteAsciiFile(path, text)
            if ReadAsciiFile(path) = text then saved = true
        end if
    end for
    return saved
end function

function Iptv_CachePath(id as string) as string
    return "cachefs:/iptv_" + id + ".json"
end function

' Devuelve la lista nueva (o invalid si ya existe / se llenó el límite)
function Iptv_AddList(name as string, url as string) as dynamic
    lists = Iptv_Lists()
    if lists.Count() >= Iptv_MaxLists() then return invalid
    for each l in lists
        if LCase(Str_Of(l.url)) = LCase(url) then return invalid
    end for
    id = Left(CreateObject("roDeviceInfo").GetRandomUUID(), 8)
    entry = { id: id, name: name, url: url }
    lists.Push(entry)
    Iptv_SaveLists(lists)
    return entry
end function

sub Iptv_RenameList(id as string, name as string)
    lists = Iptv_Lists()
    for each l in lists
        if l.id = id then l.name = name
    end for
    Iptv_SaveLists(lists)
end sub

sub Iptv_RemoveList(id as string)
    lists = Iptv_Lists()
    keep = []
    for each l in lists
        if l.id <> id then keep.Push(l)
    end for
    Iptv_SaveLists(keep)
    fs = CreateObject("roFileSystem")
    path = Iptv_CachePath(id)
    if fs.Exists(path) then fs.Delete(path)
end sub

' Acepta solo http/https. Devuelve "" si la dirección no sirve.
function Iptv_NormalizeUrl(raw as dynamic) as string
    text = Str_Of(raw).Trim()
    if text = "" then return ""
    if Instr(1, text, " ") > 0 or Instr(1, text, chr(10)) > 0 then return ""
    low = LCase(text)
    if Left(low, 7) = "http://" or Left(low, 8) = "https://"
        if Len(text) <= 9 then return ""
        return text
    end if
    if Instr(1, text, "://") > 0 then return ""
    if Instr(1, text, ".") = 0 then return ""
    return "http://" + text
end function

function Iptv_HostName(url as string) as string
    text = url
    cut = Instr(1, text, "://")
    if cut > 0 then text = Mid(text, cut + 3)
    for each sep in ["/", ":", "?"]
        p = Instr(1, text, sep)
        if p > 0 then text = Left(text, p - 1)
    end for
    if text = "" then return "Lista IPTV"
    return text
end function

' ---------------------------------------------------------------
' Formatos de reproducción a intentar para una dirección
' ---------------------------------------------------------------
function Iptv_Formats(url as string) as object
    low = LCase(url)
    q = Instr(1, low, "?")
    if q > 0 then low = Left(low, q - 1)
    if Right(low, 5) = ".m3u8" or Right(low, 4) = ".m3u" then return ["hls", "ts"]
    if Right(low, 4) = ".mpd" then return ["dash"]
    if Right(low, 4) = ".mp4" or Right(low, 4) = ".m4v" then return ["mp4"]
    if Right(low, 4) = ".mkv" then return ["mkv"]
    if Right(low, 3) = ".ts" then return ["ts", "hls"]
    if Instr(1, low, "m3u8") > 0 then return ["hls", "ts"]
    return ["ts", "hls"]
end function

' ---------------------------------------------------------------
' Parser M3U / M3U8
' Devuelve { kind: "list"|"stream"|"none", channels: [], groups: [], truncated: bool }
' Cada canal: { n: nombre, u: url, l: logo, g: grupo, a: user-agent, r: referer }
' ---------------------------------------------------------------
function Iptv_Parse(text as string, maxChannels as integer) as object
    out = { kind: "none", channels: [], groups: [], truncated: false, total: 0 }
    if text = "" then return out
    if Left(text, 3) = chr(239) + chr(187) + chr(191) then text = Mid(text, 4)

    lines = text.Split(chr(10))
    reAttr = CreateObject("roRegex", "([A-Za-z0-9_\-]+)=" + chr(34) + "([^" + chr(34) + "]*)" + chr(34), "")
    channels = []
    groupIndex = {}
    groups = []
    sawStreamTags = false
    sawHls = false
    sawExtinf = false
    cur = invalid
    defaultGroup = "Sin grupo"

    for each raw in lines
        line = raw.Trim()
        if line <> ""
            if Left(line, 1) = "#"
                up = UCase(Left(line, 40))
                if Left(up, 7) = "#EXTINF"
                    sawExtinf = true
                    cur = Iptv_ParseExtinf(line, reAttr)
                else if Left(up, 7) = "#EXTGRP"
                    if cur <> invalid and cur.g = ""
                        cut = Instr(1, line, ":")
                        if cut > 0 then cur.g = Mid(line, cut + 1).Trim()
                    end if
                else if Left(up, 11) = "#EXTVLCOPT:"
                    if cur <> invalid then Iptv_ParseVlcOpt(line, cur)
                else if Left(up, 7) = "#EXT-X-"
                    sawStreamTags = true
                    if Instr(1, up, "#EXT-X-STREAM-INF") = 1 or Instr(1, up, "#EXT-X-TARGETDURATION") = 1 or Instr(1, up, "#EXT-X-MEDIA-SEQUENCE") = 1 or Instr(1, up, "#EXT-X-ENDLIST") = 1
                        sawHls = true
                    end if
                end if
            else if Instr(1, line, "://") > 0
                if channels.Count() >= maxChannels
                    out.truncated = true
                    exit for
                end if
                ch = cur
                if ch = invalid then ch = { n: "", l: "", g: "", a: "", r: "", id: "" }
                cur = invalid
                Iptv_SplitHeaders(line, ch)
                if ch.n = "" then ch.n = Iptv_NameFromUrl(ch.u)
                if ch.g = "" then ch.g = defaultGroup
                if not groupIndex.DoesExist(ch.g)
                    groupIndex[ch.g] = groups.Count()
                    groups.Push({ name: ch.g, count: 0 })
                end if
                groups[groupIndex[ch.g]].count = groups[groupIndex[ch.g]].count + 1
                channels.Push({ n: ch.n, u: ch.u, l: ch.l, g: ch.g, a: ch.a, r: ch.r })
            end if
        end if
    end for

    out.channels = channels
    out.groups = groups
    out.total = channels.Count()
    if sawHls
        out.kind = "stream"
    else if channels.Count() > 0
        out.kind = "list"
    end if
    return out
end function

function Iptv_ParseExtinf(line as string, reAttr as object) as object
    ch = { n: "", l: "", g: "", a: "", r: "", id: "" }
    ' el nombre va después de la última coma que sigue a los atributos entre comillas
    lastQuote = 0
    start = 1
    while true
        p = Instr(start, line, chr(34))
        if p = 0 then exit while
        lastQuote = p
        start = p + 1
    end while
    comma = Instr(lastQuote + 1, line, ",")
    header = line
    if comma > 0
        ch.n = Mid(line, comma + 1).Trim()
        header = Left(line, comma - 1)
    end if
    found = reAttr.MatchAll(header)
    for each hit in found
        key = LCase(hit[1])
        value = hit[2].Trim()
        if key = "tvg-logo" or key = "logo" then ch.l = value
        if key = "group-title" then ch.g = value
        if key = "tvg-id" then ch.id = value
        if key = "tvg-name" and ch.n = "" then ch.n = value
        if key = "http-user-agent" or key = "user-agent" then ch.a = value
    end for
    return ch
end function

sub Iptv_ParseVlcOpt(line as string, ch as object)
    cut = Instr(1, line, ":")
    body = Mid(line, cut + 1)
    eq = Instr(1, body, "=")
    if eq = 0 then return
    key = LCase(Left(body, eq - 1).Trim())
    value = Mid(body, eq + 1).Trim()
    if key = "http-user-agent" then ch.a = value
    if key = "http-referrer" or key = "http-referer" then ch.r = value
end sub

' Formato estilo Kodi: http://servidor/stream.m3u8|User-Agent=Algo&Referer=https://x
sub Iptv_SplitHeaders(line as string, ch as object)
    bar = Instr(1, line, "|")
    if bar = 0
        ch.u = line
        return
    end if
    ch.u = Left(line, bar - 1).Trim()
    opts = Mid(line, bar + 1).Split("&")
    for each o in opts
        eq = Instr(1, o, "=")
        if eq > 1
            key = LCase(Left(o, eq - 1).Trim())
            value = Mid(o, eq + 1).Trim()
            if key = "user-agent" then ch.a = value
            if key = "referer" or key = "referrer" then ch.r = value
        end if
    end for
end sub

function Iptv_NameFromUrl(url as string) as string
    text = url
    q = Instr(1, text, "?")
    if q > 0 then text = Left(text, q - 1)
    while Right(text, 1) = "/"
        text = Left(text, Len(text) - 1)
    end while
    last = text
    start = 1
    while true
        p = Instr(start, text, "/")
        if p = 0 then exit while
        last = Mid(text, p + 1)
        start = p + 1
    end while
    if last = "" or Instr(1, last, ":") > 0 then return Iptv_HostName(url)
    return last
end function

function Iptv_Fold(text as string) as string
    ' minúsculas y sin tildes para buscar canales
    t = LCase(text)
    pairs = [["á", "a"], ["é", "e"], ["í", "i"], ["ó", "o"], ["ú", "u"], ["ü", "u"], ["ñ", "n"]]
    for each p in pairs
        t = t.Replace(p[0], p[1])
    end for
    return t
end function
