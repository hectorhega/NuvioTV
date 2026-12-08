' ============================================================================
' M3uTask: descarga y analiza listas M3U / M3U8 en un hilo aparte.
' Todo el trabajo pesado (descarga, lectura y análisis) ocurre aquí para que la
' interfaz nunca se congele. Al terminar entrega el arreglo de canales ya listo
' en el campo "channels", o un mensaje en "error".
' ============================================================================

sub init()
    m.top.functionName = "RunFetch"
end sub

function M3uStr(value as Dynamic) as String
    if value = invalid then return ""
    if Type(value) = "roString" or Type(value) = "String" then return value
    return value.ToStr()
end function

function M3uUserAgents() as Object
    ' Muchos proveedores IPTV solo aceptan agentes de reproductores conocidos.
    ' Se prueban en orden hasta que uno sea aceptado.
    return [
        "VLC/3.0.18 LibVLC/3.0.18",
        "Mozilla/5.0 (Linux; Android 11; SHIELD Android TV) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/110.0 Safari/537.36",
        "AlexuperTV-Roku/1.0"
    ]
end function

sub RunFetch()
    url = M3uStr(m.top.url).Trim()
    if url = ""
        m.top.error = "La URL está vacía."
        return
    end if

    ' Las listas incluidas dentro del paquete se leen directamente desde pkg:/.
    if Left(LCase(url), 5) = "pkg:/"
        fsLocal = CreateObject("roFileSystem")
        localInfo = fsLocal.Stat(url)
        if localInfo = invalid or localInfo.size = invalid or localInfo.size = 0
            m.top.error = "No se encontró la lista mexicana incluida en la aplicación."
            return
        end if
        localResult = M3uParseFile(url, url, fsLocal)
        if localResult.error <> ""
            m.top.error = localResult.error
            return
        end if
        if localResult.channels.Count() = 0
            m.top.error = "La lista mexicana incluida no contiene canales válidos."
            return
        end if
        m.top.skipped = localResult.skipped
        m.top.channels = localResult.channels
        return
    end if

    ' Primero se descarga a cachefs: (almacenamiento en flash, soporta listas enormes);
    ' si no está disponible se usa tmp:.
    path = "cachefs:/m3u_download.txt"
    fs = CreateObject("roFileSystem")
    usedUa = ""
    lastMessage = "No hubo respuesta del servidor."

    agents = M3uUserAgents()
    attempts = []
    for each ua in agents
        attempts.Push({ ua: ua, insecure: false })
    end for
    if Left(LCase(url), 8) = "https://"
        attempts.Push({ ua: agents[0], insecure: true })
    end if

    sawConn = false
    for each att in attempts
        ' El intento sin verificar certificado solo se hace si falló la conexión.
        if att.insecure and not sawConn then exit for
        m.top.status = "Conectando con el servidor..."
        result = M3uDownload(url, att.ua, path, fs, att.insecure)
        if result.storage and Left(path, 8) = "cachefs:"
            path = "tmp:/m3u_download.txt"
            result = M3uDownload(url, att.ua, path, fs, att.insecure)
        end if
        if result.ok
            usedUa = att.ua
            exit for
        end if
        lastMessage = result.message
        if result.conn then sawConn = true
        if not result.retry then exit for
    end for

    if usedUa = ""
        fs.Delete(path)
        m.top.error = lastMessage
        return
    end if

    m.top.status = "Leyendo la lista..."
    res = M3uParseFile(path, url, fs)
    fs.Delete(path)

    if res.error <> ""
        m.top.error = res.error
        return
    end if
    if res.channels.Count() = 0
        m.top.error = "La respuesta no contiene canales M3U ni un manifiesto HLS reproducible. Comprueba que el enlace sea público y directo."
        return
    end if

    m.top.userAgent = usedUa
    m.top.skipped = res.skipped
    m.top.channels = res.channels
end sub

' Descarga la URL a un archivo temporal con control de tiempo de espera.
function M3uDownload(url as String, ua as String, path as String, fs as Object, insecure as Boolean) as Object
    out = { ok: false, retry: false, message: "", conn: false, storage: false }
    port = CreateObject("roMessagePort")
    transfer = CreateObject("roUrlTransfer")
    if transfer = invalid
        out.message = "No se pudo crear el cliente HTTP."
        return out
    end if

    transfer.SetMessagePort(port)
    transfer.SetUrl(url)
    transfer.AddHeader("User-Agent", ua)
    transfer.AddHeader("Accept", "*/*")
    transfer.EnableEncodings(true)
    transfer.EnableFreshConnection(true)
    if Left(LCase(url), 8) = "https://"
        transfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
        transfer.AddHeader("X-Roku-Reserved-Dev-Id", "")
        transfer.InitClientCertificates()
        if insecure
            transfer.EnablePeerVerification(false)
            transfer.EnableHostVerification(false)
        end if
    end if

    fs.Delete(path)
    if not transfer.AsyncGetToFile(path)
        out.message = "No se pudo iniciar la descarga."
        out.storage = true
        return out
    end if

    clock = CreateObject("roTimespan")
    clock.Mark()
    lastSize = 0
    lastGrowth = 0
    code = 0
    reason = ""
    finished = false

    while not finished
        msg = wait(1000, port)
        if msg <> invalid and Type(msg) = "roUrlEvent"
            ' Cualquier evento de la transferencia significa que terminó
            ' (éxito, error HTTP o fallo de conexión). Salir de inmediato
            ' en vez de esperar 60 s: un fallo de conexión llega sin
            ' código HTTP (GetResponseCode()=0) y sin GetInt()=1, y el
            ' código de abajo decide con el código y la razón.
            code = msg.GetResponseCode()
            reason = M3uStr(msg.GetFailureReason())
            finished = true
        end if
        if not finished
            now = clock.TotalMilliseconds()
            size = 0
            info = fs.Stat(path)
            if info <> invalid and info.size <> invalid then size = info.size
            if size > lastSize
                lastSize = size
                lastGrowth = now
            end if
            if size > 0
                mb = Int(size / 104857.6) / 10
                m.top.status = "Descargando lista... " + mb.ToStr() + " MB"
            else
                m.top.status = "Esperando respuesta del servidor... " + Int(now / 1000).ToStr() + " s"
            end if
            ' Sin datos nuevos durante 60 s, o más de 15 minutos en total: abandonar.
            if now - lastGrowth > 60000 or now > 900000
                transfer.AsyncCancel()
                out.message = "El servidor tardó demasiado en responder. Intenta de nuevo o verifica que el enlace funcione."
                return out
            end if
        end if
    end while

    if code >= 200 and code < 300
        info = fs.Stat(path)
        if info = invalid or info.size = invalid or info.size = 0
            out.message = "El servidor respondió pero la lista está vacía."
            out.retry = true
            return out
        end if
        if info.size > 400 * 1024 * 1024
            out.message = "La lista es demasiado grande para este dispositivo (más de 400 MB)."
            return out
        end if
        out.ok = true
        return out
    end if

    if code = 404 or code = 410
        out.message = "La lista no existe en el servidor (HTTP " + code.ToStr() + "). Revisa la URL."
    else if code = 401 or code = 403
        out.message = "El servidor rechazó el acceso (HTTP " + code.ToStr() + "). Revisa usuario, contraseña o si la lista está activa."
        out.retry = true
    else if code >= 400 and code < 500
        out.message = "El servidor respondió HTTP " + code.ToStr() + "."
        out.retry = true
    else if code >= 500
        out.message = "El servidor tiene un problema (HTTP " + code.ToStr() + "). Intenta más tarde."
    else
        out.message = "No se pudo conectar con el servidor"
        if reason <> "" then out.message = out.message + ": " + reason
        out.message = out.message + ". Verifica la URL y tu conexión."
        out.retry = true
        out.conn = true
    end if
    return out
end function

' ----------------------------------------------------------------------------
' Análisis del texto M3U
' ----------------------------------------------------------------------------
' Lee la lista por bloques de 512 KB (sin cargar todo el archivo en memoria), así
' funcionan listas con decenas de miles de canales. Las películas y series de los
' servidores IPTV se clasifican por tipo (en vivo, películas, series).
function M3uParseFile(path as String, baseUrl as String, fs as Object) as Object
    res = { channels: [], skipped: 0, error: "" }
    info = fs.Stat(path)
    if info = invalid or info.size = invalid or info.size = 0
        res.error = "El servidor respondió pero la lista está vacía."
        return res
    end if
    size = info.size

    st = {
        output: [],
        pendingLine: "",
        pendingGroup: "",
        pendingUa: "",
        pendingRef: "",
        baseUrl: baseUrl,
        skipped: 0,
        maxChannels: 80000,
        pool: {},
        done: false
    }
    ba = CreateObject("roByteArray")
    chunk = 524288
    offset = 0
    first = true

    while offset < size and not st.done
        n = chunk
        if offset + n > size then n = size - offset
        if not ba.ReadFile(path, offset, n)
            res.error = "No se pudo leer la lista descargada."
            return res
        end if
        total = ba.Count()
        if total = 0 then exit while
        if offset + total < size
            ' Cortar en el último salto de línea para no partir una línea ni un carácter.
            i = total - 1
            while i >= 0
                if ba[i] = 10 then exit while
                i = i - 1
            end while
            if i >= 0 and i < total - 1
                for k = 1 to total - 1 - i
                    ba.Pop()
                end for
            end if
        end if
        used = ba.Count()
        text = ba.ToAsciiString()
        offset = offset + used

        if first
            first = false
            if Len(text) > 0
                if Asc(Left(text, 1)) = 65279 then text = Mid(text, 2)
            end if
            if Left(text, 3) = Chr(239) + Chr(187) + Chr(191) then text = Mid(text, 4)
            head = LCase(Left(text, 400))
            if Instr(1, head, "<html") > 0 or Instr(1, head, "<!doctype") > 0
                res.error = "El enlace devolvió una página web y no una lista. Verifica que la URL apunte directamente al archivo .m3u / .m3u8 (o que el usuario y la contraseña sean correctos)."
                return res
            end if
            trimmed = head.Trim()
            firstChar = Left(trimmed, 1)
            if (firstChar = "{" or firstChar = "[") and Instr(1, head, "#extm3u") = 0 and Instr(1, head, "#extinf") = 0
                res.error = "El servidor respondió, pero no con una lista M3U. Revisa que el servidor, el usuario y la clave sean correctos y que la cuenta esté activa."
                return res
            end if
            if M3uIsHlsManifest(Left(text, 20000))
                name = M3uNameFromUrl(baseUrl)
                res.channels.Push({ name: name, url: baseUrl, logo: "", group: "HLS", playlistName: name })
                return res
            end if
        end if

        M3uFeed(st, text)
        text = invalid
        pct = Int((offset / size) * 100)
        m.top.status = "Leyendo la lista... " + st.output.Count().ToStr() + " canales (" + pct.ToStr() + "%)"
    end while

    res.channels = st.output
    res.skipped = st.skipped
    return res
end function

' ¿Es un manifiesto HLS (un solo stream) y no una lista de canales?
function M3uIsHlsManifest(text as String) as Boolean
    isHls = false
    scanned = 0
    hasChannelInf = false
    lines = text.Tokenize(Chr(10) + Chr(13))
    for each rawLine in lines
        line = rawLine.Trim()
        if line <> ""
            scanned = scanned + 1
            u = UCase(Left(line, 30))
            if Left(u, 21) = "#EXT-X-TARGETDURATION" or Left(u, 21) = "#EXT-X-MEDIA-SEQUENCE" or Left(u, 20) = "#EXT-X-PLAYLIST-TYPE" or Left(u, 17) = "#EXT-X-STREAM-INF"
                isHls = true
            end if
            if Left(u, 8) = "#EXTINF:" and Instr(1, line, ",") > 0
                nameAfter = Mid(line, Instr(1, line, ",") + 1).Trim()
                if nameAfter <> "" and Instr(1, line, "tvg-") + Instr(1, LCase(line), "group-title") > 0 then hasChannelInf = true
            end if
            if scanned >= 60 then exit for
        end if
    end for
    return isHls and not hasChannelInf
end function

' Analiza un bloque de texto (líneas completas) y agrega los canales a st.output.
sub M3uFeed(st as Object, text as String)
    lines = text.Tokenize(Chr(10) + Chr(13))
    for each rawLine in lines
        line = rawLine.Trim()
        if line <> ""
            if Left(line, 1) = "#"
                upper = UCase(Left(line, 11))
                if Left(upper, 8) = "#EXTINF:"
                    st.pendingLine = line
                else if Left(upper, 8) = "#EXTGRP:"
                    st.pendingGroup = Mid(line, 9).Trim()
                else if upper = "#EXTVLCOPT:"
                    opt = Mid(line, 12).Trim()
                    eq = Instr(1, opt, "=")
                    if eq > 0
                        key = LCase(Left(opt, eq - 1).Trim())
                        val = Mid(opt, eq + 1).Trim()
                        if key = "http-user-agent" then st.pendingUa = val
                        if key = "http-referrer" or key = "http-referer" then st.pendingRef = val
                    end if
                end if
            else
                ' Línea de URL.
                value = line
                ua = st.pendingUa
                ref = st.pendingRef
                bar = Instr(1, value, "|")
                if bar > 0
                    hdr = Mid(value, bar + 1)
                    value = Left(value, bar - 1).Trim()
                    if Instr(1, hdr, "=") > 0
                        for each pair in hdr.Tokenize("&")
                            eq = Instr(1, pair, "=")
                            if eq > 0
                                k = LCase(Left(pair, eq - 1).Trim())
                                v = Mid(pair, eq + 1).Trim()
                                if k = "user-agent" then ua = v
                                if k = "referer" or k = "referrer" then ref = v
                            end if
                        end for
                    end if
                end if

                resolved = M3uResolveUrl(st.baseUrl, value)
                if resolved <> ""
                    count = st.output.Count()
                    if st.pendingLine <> ""
                        pending = M3uParseExtInf(st.pendingLine, count + 1)
                    else
                        pending = { name: "Canal " + (count + 1).ToStr(), logo: "", group: "" }
                    end if
                    if pending.group = "" and st.pendingGroup <> "" then pending.group = st.pendingGroup
                    ' Misma cadena para la misma categoría (ahorra memoria en listas enormes).
                    g = pending.group
                    if g <> ""
                        pooled = st.pool[g]
                        if pooled = invalid
                            st.pool[g] = g
                        else
                            pending.group = pooled
                        end if
                    end if
                    ' Tipo de contenido según la ruta del servidor (formato Xtream).
                    kind = "live"
                    if Instr(1, resolved, "/movie/") > 0
                        kind = "movie"
                    else if Instr(1, resolved, "/series/") > 0
                        kind = "series"
                    end if
                    pending.kind = kind
                    pending.url = resolved
                    pending.playlistName = ""
                    if ua <> "" then pending.ua = ua
                    if ref <> "" then pending.referer = ref
                    st.output.Push(pending)
                    if st.output.Count() >= st.maxChannels then st.done = true
                end if
                st.pendingLine = ""
                st.pendingUa = ""
                st.pendingRef = ""
            end if
        end if
        if st.done then exit for
    end for
end sub

function M3uParseExtInf(line as String, index as Integer) as Object
    lower = LCase(line)
    ' La coma que separa los atributos del nombre es la primera que queda
    ' fuera de comillas (los atributos pueden contener comas).
    comma = Instr(1, line, ",")
    while comma > 0
        before = Left(line, comma - 1)
        quotes = Len(before) - Len(before.Replace(Chr(34), ""))
        if quotes mod 2 = 0 then exit while
        comma = Instr(comma + 1, line, ",")
    end while

    name = ""
    if comma > 0 then name = Mid(line, comma + 1).Trim()
    attrs = line
    if comma > 0 then attrs = Left(line, comma - 1)
    attrsLower = LCase(attrs)
    if name = "" then name = M3uAttr(attrs, attrsLower, "tvg-name")
    if name = "" then name = "Canal " + index.ToStr()

    entry = {
        name: name,
        logo: M3uAttr(attrs, attrsLower, "tvg-logo"),
        group: M3uAttr(attrs, attrsLower, "group-title")
    }
    rating = M3uAttr(attrs, attrsLower, "tvg-rating")
    if rating = "" then rating = M3uAttr(attrs, attrsLower, "rating")
    if rating <> "" then entry.rating = rating
    return entry
end function

function M3uAttr(line as String, lower as String, attr as String) as String
    needle = attr + "="
    position = Instr(1, lower, needle)
    if position = 0 then return ""
    startAt = position + Len(needle)
    quote = Mid(line, startAt, 1)
    if quote = Chr(34) or quote = "'"
        tail = Mid(line, startAt + 1)
        finishAt = Instr(1, tail, quote)
        if finishAt <= 0 then return ""
        return Left(tail, finishAt - 1).Trim()
    end if
    ' Valor sin comillas: hasta el siguiente espacio.
    tail = Mid(line, startAt)
    finishAt = Instr(1, tail, " ")
    if finishAt <= 0 then return tail.Trim()
    return Left(tail, finishAt - 1).Trim()
end function

function M3uNameFromUrl(url as String) as String
    clean = url
    q = Instr(1, clean, "?")
    if q > 0 then clean = Left(clean, q - 1)
    sep = Instr(1, clean, "://")
    if sep > 0 then clean = Mid(clean, sep + 3)
    if clean = "" then return "Canal HLS"
    p = Instr(1, clean, "/")
    host = clean
    if p > 0 then host = Left(clean, p - 1)
    lastSlash = 0
    for i = Len(clean) to 1 step -1
        if Mid(clean, i, 1) = "/"
            lastSlash = i
            exit for
        end if
    end for
    fileName = ""
    if lastSlash > 0 then fileName = Mid(clean, lastSlash + 1)
    if fileName <> "" then return host + " / " + fileName
    return host
end function

' Devuelve "" si la URL no es reproducible (rtmp, udp, etc.).
function M3uResolveUrl(baseUrl as String, itemUrl as String) as String
    value = itemUrl.Trim()
    if value = "" then return ""
    lower = LCase(value)
    if Left(lower, 7) = "http://" or Left(lower, 8) = "https://" then return value
    if Instr(1, value, "://") > 0 then return ""
    if Left(value, 2) = "//"
        schemeEnd = Instr(1, baseUrl, "://")
        if schemeEnd > 0 then return Left(baseUrl, schemeEnd - 1) + ":" + value
        return "http:" + value
    end if

    schemeEnd = Instr(1, baseUrl, "://")
    if schemeEnd <= 0 then return ""
    hostStart = schemeEnd + 3
    pathStart = Instr(hostStart, baseUrl, "/")
    if Left(value, 1) = "/"
        if pathStart > 0 then return Left(baseUrl, pathStart - 1) + value
        return baseUrl + value
    end if

    baseClean = baseUrl
    q = Instr(1, baseClean, "?")
    if q > 0 then baseClean = Left(baseClean, q - 1)
    hash = Instr(1, baseClean, "#")
    if hash > 0 then baseClean = Left(baseClean, hash - 1)
    lastSlash = 0
    for i = Len(baseClean) to hostStart step -1
        if Mid(baseClean, i, 1) = "/"
            lastSlash = i
            exit for
        end if
    end for
    if lastSlash > 0 then return Left(baseClean, lastSlash) + value
    return baseClean + "/" + value
end function
