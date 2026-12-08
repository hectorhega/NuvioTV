sub init()
    m.top.functionName = "execute"
end sub

sub execute()
    kind = m.top.kind
    ids = m.top.videoIds
    if type(ids) <> "roArray" then ids = []
    targets = []
    urls = []
    order = 0
    sortedManifests = []
    if type(m.top.manifests) = "roArray" then sortedManifests.Append(m.top.manifests)
    for each entry in sortedManifests
        for each vid in ids
            if Addon_Supports(entry.manifest, "stream", kind, vid)
                logo = ""
                if type(entry.manifest) = "roAssociativeArray" then logo = Str_Of(entry.manifest.logo)
                targets.Push({ name: entry.name, logo: logo, order: order })
                urls.Push(Addon_ResourceUrl(entry.base, "stream", kind, vid))
                exit for
            end if
        end for
        order = order + 1
    end for

    deb = Deb_Active(St_Integrations())
    season = -1
    episode = -1
    for each vid in ids
        parts = Str_Of(vid).Split(":")
        if parts.Count() >= 3 and season < 0
            season = parts[parts.Count() - 2].ToInt()
            episode = parts[parts.Count() - 1].ToInt()
        end if
    end for
    torrents = []
    rules = []
    if Bool_Of(St_Pref("fusionBadges"), true) then rules = Badge_Compile(St_Badges(St_ActiveProfile().id))
    sizeBadges = Bool_Of(St_Pref("sizeBadges"), true)

    buckets = []
    for i = 0 to targets.Count() - 1
        buckets.Push([])
    end for
    seen = {}
    skipped = 0
    port = CreateObject("roMessagePort")
    active = {}
    nextIndex = 0
    clock = CreateObject("roTimespan")
    while true
        while active.Count() < 15 and nextIndex < urls.Count()
            t = Http_Transfer(urls[nextIndex], port)
            if t.AsyncGetToString() then active[t.GetIdentity().ToStr()] = { transfer: t, index: nextIndex, started: clock.TotalMilliseconds() }
            nextIndex = nextIndex + 1
        end while
        if active.Count() = 0 then exit while
        msg = wait(400, port)
        if type(msg) = "roUrlEvent" and msg.GetInt() = 1
            key = msg.GetSourceIdentity().ToStr()
            job = active[key]
            if job <> invalid
                active.Delete(key)
                data = invalid
                if msg.GetResponseCode() = 200 and msg.GetString() <> "" then data = ParseJson(msg.GetString())
                added = []
                if type(data) = "roAssociativeArray" and type(data.streams) = "roArray"
                    target = targets[job.index]
                    for each s in data.streams
                        if type(s) = "roAssociativeArray"
                            url = Str_Of(s.url)
                            if LCase(Left(url, 4)) = "http"
                                if not seen.DoesExist(url)
                                    seen[url] = true
                                    added.Push(Stream_Build(s, url, target, rules, sizeBadges))
                                end if
                            else if deb <> invalid and Str_Of(s.infoHash) <> ""
                                torrents.Push({ s: s, index: job.index })
                            else
                                skipped = skipped + 1
                            end if
                        end if
                    end for
                end if
                buckets[job.index] = added
                m.top.batch = { addon: job.index, count: added.Count(), streams: added, pending: active.Count() + urls.Count() - nextIndex }
            end if
        end if
        now = clock.TotalMilliseconds()
        for each key in active.Keys()
            if now - active[key].started > 45000
                active[key].transfer.AsyncCancel()
                active.Delete(key)
            end if
        end for
    end while
    servers = Srv_Streams(Str_Of(m.top.title), kind, ids)
    if servers.Count() > 0
        added = []
        for each x in servers
            st = Stream_Build({ name: x.name, title: x.desc, subtitles: x.subtitles, subSourceType: "server", behaviorHints: { filename: x.filename } }, x.url, { name: x.name, logo: "", order: -1 }, rules, sizeBadges)
            added.Push(st)
        end for
        buckets.Unshift(added)
        m.top.batch = { addon: -1, count: added.Count(), streams: added, pending: 0 }
    end if
    if torrents.Count() > 0
        hashes = []
        for each t in torrents
            hashes.Push(t.s.infoHash)
        end for
        cached = Deb_CheckCached(deb, hashes)
        if cached = invalid then cached = {}
        added = []
        for each t in torrents
            h = LCase(Str_Of(t.s.infoHash))
            if cached.DoesExist(h)
                file = ""
                if type(t.s.behaviorHints) = "roAssociativeArray" then file = Str_Of(t.s.behaviorHints.filename)
                if file = "" then file = Str_Of(cached[h].name)
                url = "debrid:" + deb.id + ":" + h + ":" + ToInt(t.s.fileIdx, -1).ToStr()
                if not seen.DoesExist(url)
                    seen[url] = true
                    st = Stream_Build(t.s, url, targets[t.index], rules, sizeBadges)
                    chips = [deb.short]
                    chips.Append(st.chips)
                    st.chips = chips
                    st.debrid = { provider: deb.id, hash: h, idx: ToInt(t.s.fileIdx, -1), file: file, sources: t.s.sources, s: season, e: episode }
                    buckets[t.index].Push(st)
                    added.Push(st)
                end if
            else
                skipped = skipped + 1
            end if
        end for
        if added.Count() > 0 then m.top.batch = { addon: -1, count: added.Count(), streams: added, pending: 0 }
    end if
    ' Orden por grupos con clasificación por resolución.
    ' ALEX ADDONS por ciclos: hasta 4x720p + 1x1080p + 1x4K.
    ' ADDONS GATITO por ciclos: hasta 3x720p + 2x1080p + 1x4K.
    ' Se repite hasta agotar ambos; después van los demás addons.
    ' Los enlaces que responden quedan primero DENTRO de cada grupo,
    ' así el patrón se respeta y no hay que buscar uno por uno.
    out = []
    shift = 0
    if servers.Count() > 0 then shift = 1
    latamList = []
    latList = []
    otherList = []
    for bIdx = 0 to buckets.Count() - 1
        sourceIdx = bIdx - shift
        u = ""
        if sourceIdx >= 0 and sourceIdx < urls.Count() then u = LCase(Str_Of(urls[sourceIdx]))
        if shift = 1 and bIdx = 0
            ' Ya se insertan los enlaces del servidor local al principio.
        else if Instr(1, u, "/wzvlcyfmksbyqwwxoeqg0hop/") > 0
            for each item in buckets[bIdx]
                latamList.Push(item)
            end for
        else if Instr(1, u, "/gjjaqjapnk3b0qsf_0e712j8/") > 0
            for each item in buckets[bIdx]
                latList.Push(item)
            end for
        else
            for each item in buckets[bIdx]
                otherList.Push(item)
            end for
        end if
    end for
    ' Los enlaces del servidor local conservan la primera posición.
    if servers.Count() > 0 and buckets.Count() > 0
        for each item in buckets[0]
            out.Push(item)
        end for
    end if
    ' Verificar qué enlaces responden ANTES de clasificar.
    ' Se comprueban los primeros 20 enlaces http de los dos addons con una
    ' petición de 1 byte (Range), en paralelo, 2 s por enlace. Los de debrid
    ' no se comprueban (el servicio ya verificó el torrent) y quedan con los buenos.
    vOk = {}
    vAll = []
    vAll.Append(latamList)
    vAll.Append(latList)
    lmCount = latamList.Count()
    if vAll.Count() > 1
        vCheck = []
        for vi = 0 to vAll.Count() - 1
            if vCheck.Count() >= 20 then exit for
            if LCase(Left(Str_Of(vAll[vi].url), 4)) = "http" then vCheck.Push(vi)
        end for
        if vCheck.Count() > 1
            vPort = CreateObject("roMessagePort")
            vActive = {}
            vNext = 0
            vClock = CreateObject("roTimespan")
            while true
                while vActive.Count() < 15 and vNext < vCheck.Count()
                    vIdx = vCheck[vNext]
                    vt = Http_Transfer(Str_Of(vAll[vIdx].url), vPort)
                    vt.AddHeader("Range", "bytes=0-0")
                    vHeads = vAll[vIdx].headers
                    if type(vHeads) = "roArray"
                        for each vH in vHeads
                            if IsStr(vH)
                                vCut = Instr(1, vH, ":")
                                if vCut > 1 then vt.AddHeader(Left(vH, vCut - 1).Trim(), Mid(vH, vCut + 1).Trim())
                            end if
                        end for
                    end if
                    vFile = "tmp:/vfy_" + vIdx.ToStr() + ".bin"
                    if vt.AsyncGetToFile(vFile) then vActive[vt.GetIdentity().ToStr()] = { transfer: vt, index: vIdx, started: vClock.TotalMilliseconds(), file: vFile }
                    vNext = vNext + 1
                end while
                if vActive.Count() = 0 then exit while
                vMsg = wait(200, vPort)
                if type(vMsg) = "roUrlEvent"
                    vKey = vMsg.GetSourceIdentity().ToStr()
                    vJob = vActive[vKey]
                    if vJob <> invalid
                        vActive.Delete(vKey)
                        DeleteFile(vJob.file)
                        if vMsg.GetInt() = 1
                            vCode = vMsg.GetResponseCode()
                            if vCode = 200 or vCode = 206 then vOk[vJob.index.ToStr()] = true
                        end if
                    end if
                end if
                vNow = vClock.TotalMilliseconds()
                for each vKey in vActive.Keys()
                    if vNow - vActive[vKey].started > 1800
                        vActive[vKey].transfer.AsyncCancel()
                        DeleteFile(vActive[vKey].file)
                        vActive.Delete(vKey)
                    end if
                end for
            end while
        end if
    end if
    ' Clasificar ALEX ADDONS por resolución (verificados primero en cada grupo).
    lm720ok = []
    lm720no = []
    lm1080ok = []
    lm1080no = []
    lm4kok = []
    lm4kno = []
    lmOthOk = []
    lmOthNo = []
    for p = 0 to latamList.Count() - 1
        s = latamList[p]
        if type(s) = "roAssociativeArray"
            t = UCase(Stream_SearchText(s))
            ok = vOk.DoesExist(p.ToStr())
            if LCase(Left(Str_Of(s.url), 4)) <> "http" then ok = true
            if Instr(1, t, "2160P") > 0 or Instr(1, t, "4K") > 0 or Instr(1, t, "UHD") > 0
                if ok then lm4kok.Push(s) else lm4kno.Push(s)
            else if Instr(1, t, "1080P") > 0
                if ok then lm1080ok.Push(s) else lm1080no.Push(s)
            else if Instr(1, t, "720P") > 0
                if ok then lm720ok.Push(s) else lm720no.Push(s)
            else
                if ok then lmOthOk.Push(s) else lmOthNo.Push(s)
            end if
        end if
    end for
    lm720 = []
    lm720.Append(lm720ok)
    lm720.Append(lm720no)
    lm1080 = []
    lm1080.Append(lm1080ok)
    lm1080.Append(lm1080no)
    lm4k = []
    lm4k.Append(lm4kok)
    lm4k.Append(lm4kno)
    lmOth = []
    lmOth.Append(lmOthOk)
    lmOth.Append(lmOthNo)
    ' Clasificar ADDONS GATITO por resolución (verificados primero en cada grupo).
    la720ok = []
    la720no = []
    la1080ok = []
    la1080no = []
    la4kok = []
    la4kno = []
    laOthOk = []
    laOthNo = []
    for p = 0 to latList.Count() - 1
        s = latList[p]
        if type(s) = "roAssociativeArray"
            t = UCase(Stream_SearchText(s))
            ok = vOk.DoesExist((lmCount + p).ToStr())
            if LCase(Left(Str_Of(s.url), 4)) <> "http" then ok = true
            if Instr(1, t, "2160P") > 0 or Instr(1, t, "4K") > 0 or Instr(1, t, "UHD") > 0
                if ok then la4kok.Push(s) else la4kno.Push(s)
            else if Instr(1, t, "1080P") > 0
                if ok then la1080ok.Push(s) else la1080no.Push(s)
            else if Instr(1, t, "720P") > 0
                if ok then la720ok.Push(s) else la720no.Push(s)
            else
                if ok then laOthOk.Push(s) else laOthNo.Push(s)
            end if
        end if
    end for
    la720 = []
    la720.Append(la720ok)
    la720.Append(la720no)
    la1080 = []
    la1080.Append(la1080ok)
    la1080.Append(la1080no)
    la4k = []
    la4k.Append(la4kok)
    la4k.Append(la4kno)
    laOth = []
    laOth.Append(laOthOk)
    laOth.Append(laOthNo)
    ' Ciclos: ALEX ADDONS (4x720 + 1x1080 + 1x4K), ADDONS GATITO (3x720 + 2x1080 + 1x4K).
    lm720p = 0
    lm1080p = 0
    lm4kp = 0
    la720p = 0
    la1080p = 0
    la4kp = 0
    while true
        took = 0
        for q = 1 to 4
            if lm720p < lm720.Count()
                out.Push(lm720[lm720p])
                lm720p = lm720p + 1
                took = took + 1
            end if
        end for
        if lm1080p < lm1080.Count()
            out.Push(lm1080[lm1080p])
            lm1080p = lm1080p + 1
            took = took + 1
        end if
        if lm4kp < lm4k.Count()
            out.Push(lm4k[lm4kp])
            lm4kp = lm4kp + 1
            took = took + 1
        end if
        for q = 1 to 3
            if la720p < la720.Count()
                out.Push(la720[la720p])
                la720p = la720p + 1
                took = took + 1
            end if
        end for
        for q = 1 to 2
            if la1080p < la1080.Count()
                out.Push(la1080[la1080p])
                la1080p = la1080p + 1
                took = took + 1
            end if
        end for
        if la4kp < la4k.Count()
            out.Push(la4k[la4kp])
            la4kp = la4kp + 1
            took = took + 1
        end if
        if took = 0 then exit while
    end while
    ' Restos de los dos addons (otras resoluciones) y los demás addons.
    for each s in lmOth
        out.Push(s)
    end for
    for each s in laOth
        out.Push(s)
    end for
    for each item in otherList
        out.Push(item)
    end for
    m.top.skipped = skipped
    m.top.streams = out
end sub
