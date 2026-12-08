' Coleccion: rango por HORAS vistas, medallas (una por rango) y mascotas con misiones.
' Corre en el scope de MainScene.
'
' Horas: se suma el tiempo realmente reproducido (sin pausas, sin saltos, sin TV en vivo).
' El rango sale de las horas. "Marcar como vista" NO cuenta para nada de esto.
'
' Mascotas: se desbloquean con misiones. Una pelicula solo cuenta si se eligio
' desde un tema del Modo Escena y se reprodujo al menos el 80 % de su duracion.
' Los capitulos (de cualquier serie o anime) cuentan desde cualquier lugar, con
' el mismo 80 %. Lo desbloqueado se queda guardado por perfil.

' min = horas necesarias.
function Coll_Ranks() as object
    return [
        { name: "El que limpia la sala", min: 0, color: "0xC3CAD6FF" }
        { name: "Acomodador de sillas", min: 5, color: "0xC98A4BFF" }
        { name: "Actor extra", min: 15, color: "0xF2C94CFF" }
        { name: "Protagonista", min: 35, color: "0x5EEAD4FF" }
        { name: "Estrella", min: 70, color: "0x60A5FAFF" }
        { name: "Director", min: 110, color: "0xB07CFFFF" }
        { name: "Leyenda de Hollywood", min: 160, color: "0xFF7AC8FF" }
    ]
end function

' ---------- datos guardados (por perfil) ----------
function Quest_Get() as object
    pid = St_ActiveProfile().id
    if m.questData <> invalid and m.questPid = pid then return m.questData
    d = St_Get("quest_" + pid, invalid)
    if type(d) <> "roAssociativeArray" then d = {}
    s = d.secs
    if s = invalid then s = 0
    d.secs = Int(s)
    for each k in ["part", "movies", "eps", "unlocked", "medals"]
        if type(d[k]) <> "roAssociativeArray" then d[k] = {}
    end for
    m.questData = d
    m.questPid = pid
    m.qDirty = 0
    return d
end function

sub Quest_Save()
    if m.questData = invalid then return
    St_Set("quest_" + m.questPid, m.questData)
    m.qDirty = 0
end sub

function Quest_Dur(secs as integer) as string
    if secs < 0 then secs = 0
    h = secs \ 3600
    mn = (secs mod 3600) \ 60
    if h > 0 then return h.ToStr() + " h " + mn.ToStr() + " min"
    return mn.ToStr() + " min"
end function

function Quest_RankIdx() as integer
    q = Quest_Get()
    ranks = Coll_Ranks()
    idx = 0
    for i = 0 to ranks.Count() - 1
        if q.secs >= ranks[i].min * 3600 then idx = i
    end for
    return idx
end function

' Peliculas validas por tema, capitulos validos y capitulos de anime.
function Quest_Counts() as object
    q = Quest_Get()
    c = { scifi: 0, romance: 0, accion: 0, aventura: 0, fantasia: 0, terror: 0, comedia: 0, superheroes: 0, anime: 0, eps: 0, movies: 0 }
    for each id in q.movies
        t = Str_Of(q.movies[id])
        if t <> "movies" and t <> "eps" and t <> "anime" and c.DoesExist(t) then c[t] = c[t] + 1
        c.movies = c.movies + 1
    end for
    for each k in q.eps
        c.eps = c.eps + 1
        if Str_Of(q.eps[k]) = "anime" then c.anime = c.anime + 1
    end for
    return c
end function

' ---------- conteo mientras se reproduce ----------
' Clave del titulo que se esta viendo ("" = no cuenta para las mascotas).
function Quest_TitleKey() as string
    kind = LCase(Str_Of(m.ctx.kind))
    if kind = "movie"
        theme = Str_Of(m.ctx.moodTheme)
        if theme = "" then return ""
        return Str_Of(m.ctx.metaId)
    else if kind = "series" or kind = "anime"
        s = ToInt(m.ctx.epSeason, -1)
        e = ToInt(m.ctx.epEpisode, -1)
        if s < 0 or e <= 0 then return ""
        return Str_Of(m.ctx.metaId) + ":" + s.ToStr() + ":" + e.ToStr()
    end if
    return ""
end function

' Se llama cuando cambia la posicion del reproductor.
sub Quest_Tick(current as integer)
    if m.ctx = invalid then return
    last = m.qLastPos
    m.qLastPos = current
    if last = invalid then return
    if last < 0 or current <= last or current - last > 3 then return
    kind = LCase(Str_Of(m.ctx.kind))
    if kind = "tv" or kind = "channel" or kind = "channels" or kind = "events" or kind = "live" then return
    d = current - last
    q = Quest_Get()
    q.secs = q.secs + d
    m.qDirty = m.qDirty + d
    key = Quest_TitleKey()
    if key <> "" then Quest_Part(q, key, kind, d)
    if m.qDirty >= 30 then Quest_Flush()
end sub

sub Quest_Part(q as object, key as string, kind as string, d as integer)
    if kind = "movie"
        if q.movies.DoesExist(key) then return
    else
        if q.eps.DoesExist(key) then return
    end if
    have = q.part[key]
    if have = invalid then have = 0
    have = have + d
    if q.part.Count() > 40 and not q.part.DoesExist(key) then q.part = {}
    q.part[key] = have
    dur = Int(m.playerVideo.duration)
    if dur >= 240 and have >= dur * 0.8 then Quest_Credit(q, key, kind)
end sub

sub Quest_Credit(q as object, key as string, kind as string)
    theme = Str_Of(m.ctx.moodTheme)
    if kind = "movie"
        q.movies[key] = theme
    else
        if kind = "anime" or theme = "anime" then q.eps[key] = "anime" else q.eps[key] = "series"
    end if
    q.part.Delete(key)
    Quest_Save()
    Quest_Check()
end sub

sub Quest_Flush()
    Quest_Save()
    Quest_Check()
end sub

' Revisa que mascotas ya cumplen su mision (y si subio el rango).
sub Quest_Check()
    q = Quest_Get()
    changed = false
    fresh = []
    for pass = 1 to 3
        again = false
        for each id in Pets_List()
            if not Coll_PetUnlocked(id) and Coll_PetMet(id)
                q.unlocked[id] = true
                fresh.Push(id)
                changed = true
                again = true
            end if
        end for
        if not again then exit for
    end for
    r = Quest_RankIdx()
    prev = q.rank
    if prev = invalid then prev = 0
    rankUp = r > prev
    if r <> prev
        q.rank = r
        changed = true
    end if
    if changed then Quest_Save()
    if fresh.Count() > 0
        names = []
        for each id in fresh
            names.Push(Pets_Name(id))
        end for
        Toast_Show(L("¡Mascota desbloqueada!") + " " + names.Join(", "))
    else if rankUp
        allRanks = Coll_Ranks()
        Toast_Show(L("¡Nuevo rango!") + " " + L(allRanks[r].name))
    end if
    if changed
        Coll_RefreshPets()
        Coll_RefreshMedals()
        Pets_Sync()
    end if
end sub

' Codigo secreto: desbloquea todas las mascotas y todas las medallas.
sub Quest_UnlockAll()
    q = Quest_Get()
    for each id in Pets_List()
        q.unlocked[id] = true
    end for
    for i = 0 to Coll_Ranks().Count() - 1
        q.medals[i.ToStr()] = true
    end for
    Quest_Save()
    Toast_Show(L("¡Código secreto! Mascotas y medallas desbloqueadas"))
    Coll_RefreshPets()
    Coll_RefreshMedals()
    Pets_Sync()
end sub

' ---------- codigo secreto en Inicio ----------
' Izquierda x2, derecha x2, abajo, arriba, izquierda x2 y OK (max 3 s entre pulsaciones).
function Code_Feed(tok as string) as boolean
    seq = ["left", "left", "right", "right", "down", "up", "left", "left", "OK"]
    if m.codeClock = invalid
        m.codeClock = CreateObject("roTimespan")
        m.codeClock.Mark()
        m.codeIdx = 0
    end if
    if m.codeIdx > 0 and m.codeClock.TotalMilliseconds() > 3000 then m.codeIdx = 0
    m.codeClock.Mark()
    if tok = seq[m.codeIdx]
        m.codeIdx = m.codeIdx + 1
        if m.codeIdx >= seq.Count()
            m.codeIdx = 0
            Quest_UnlockAll()
            return true
        end if
    else
        m.codeIdx = 0
        if tok = seq[0] then m.codeIdx = 1
    end if
    return false
end function

' Deduce la direccion pulsada a partir del cambio de foco en las filas de Inicio.
sub Code_Focus(rows as object)
    if m.page <> "home" or not rows.isSameNode(m.homeRows) then return
    f = rows.rowItemFocused
    if type(f) <> "roArray" or f.Count() < 2 then return
    p = m.codePrev
    m.codePrev = f
    if p = invalid then return
    tok = ""
    if f[0] > p[0]
        tok = "down"
    else if f[0] < p[0]
        tok = "up"
    else if f[1] > p[1]
        tok = "right"
    else if f[1] < p[1]
        tok = "left"
    end if
    if tok <> "" then Code_Feed(tok)
end sub

' ---------- mascotas ----------
' rank = indice del rango minimo; needs = cuanto hay que ver por tema.
function Coll_PetReq(id as string) as object
    reqs = {
        seta: { rank: 0, needs: [] }
        larry: { rank: 0, needs: [{ k: "scifi", n: 3 }] }
        brujilda: { rank: 0, needs: [{ k: "terror", n: 1 }, { k: "scifi", n: 1 }, { k: "fantasia", n: 1 }, { k: "aventura", n: 1 }, { k: "eps", n: 1 }] }
        draco: { rank: 0, needs: [{ k: "aventura", n: 3 }, { k: "fantasia", n: 2 }, { k: "eps", n: 3 }] }
        kuro: { rank: 2, needs: [{ k: "anime", n: 9 }, { k: "accion", n: 2 }] }
        zitlali: { rank: 2, needs: [{ k: "accion", n: 3 }, { k: "aventura", n: 2 }, { k: "romance", n: 3 }, { k: "scifi", n: 1 }, { k: "eps", n: 1 }] }
        boo: { rank: 0, needs: [{ k: "terror", n: 7 }, { k: "accion", n: 2 }, { k: "scifi", n: 1 }, { k: "pets", n: 6 }] }
    }
    if reqs.DoesExist(id) then return reqs[id]
    return { rank: 0, needs: [] }
end function

function Coll_NeedLabel(k as string) as string
    if k = "scifi" then return L("Películas de ciencia ficción")
    if k = "romance" then return L("Películas de amor")
    if k = "accion" then return L("Películas de acción")
    if k = "aventura" then return L("Películas de aventura")
    if k = "fantasia" then return L("Películas de fantasía")
    if k = "terror" then return L("Películas de terror")
    if k = "eps" then return L("Capítulos de cualquier serie")
    if k = "anime" then return L("Capítulos de anime")
    if k = "pets" then return L("Otras mascotas desbloqueadas")
    return k
end function

' Lista de requisitos con lo que lleva el usuario.
function Coll_PetItems(id as string) as object
    req = Coll_PetReq(id)
    c = Quest_Counts()
    items = []
    for each nd in req.needs
        have = 0
        if nd.k = "pets"
            for each p in Pets_List()
                if p <> id and Coll_PetUnlocked(p) then have = have + 1
            end for
        else
            have = c[nd.k]
        end if
        done = have >= nd.n
        if have > nd.n then have = nd.n
        items.Push({ label: Coll_NeedLabel(nd.k), have: have, need: nd.n, done: done })
    end for
    if req.rank > 0
        ranks = Coll_Ranks()
        cur = Quest_RankIdx()
        have = 0
        if cur >= req.rank then have = 1
        rankDone = have = 1
        items.Push({ label: L("Rango:") + " " + L(ranks[req.rank].name), have: have, need: 1, done: rankDone })
    end if
    return items
end function

function Coll_PetMet(id as string) as boolean
    for each it in Coll_PetItems(id)
        if not it.done then return false
    end for
    return true
end function

' Desbloqueada = ya cumplio la mision (queda guardado) o uso el codigo secreto.
function Coll_PetUnlocked(id as string) as boolean
    if id = "seta" then return true
    q = Quest_Get()
    return q.unlocked.DoesExist(id)
end function

' Datos de la cabecera: medalla, rango y progreso al siguiente.
function Coll_Info() as object
    q = Quest_Get()
    ranks = Coll_Ranks()
    idx = Quest_RankIdx()
    cur = ranks[idx]
    c = Quest_Counts()
    info = {
        rankName: L(cur.name)
        color: cur.color
        rankIndex: idx
        rankCount: ranks.Count()
        timeText: Quest_Dur(q.secs)
        movies: c.movies
        episodes: c.eps
        progress: 1.0
        nextName: ""
        nextNeedText: ""
    }
    if idx < ranks.Count() - 1
        nx = ranks[idx + 1]
        span = (nx.min - cur.min) * 3600
        done = q.secs - cur.min * 3600
        info.progress = done / span
        info.nextName = L(nx.name)
        info.nextNeedText = Quest_Dur(nx.min * 3600 - q.secs)
    end if
    return info
end function

' Lista para el menu, siempre en el mismo orden.
function Coll_Pets() as object
    out = []
    cur = Pets_Id()
    for each id in Pets_List()
        unlocked = Coll_PetUnlocked(id)
        items = Coll_PetItems(id)
        total = 0
        got = 0
        for each it in items
            if unlocked
                it.have = it.need
                it.done = true
            end if
            total = total + it.need
            got = got + it.have
        end for
        progress = 1.0
        if total > 0 then progress = got / total
        out.Push({ id: id, name: Pets_Name(id), unlocked: unlocked, equipped: id = cur, progress: progress, items: items, got: got, total: total })
    end for
    return out
end function

' ---------- medallas (una por rango) ----------
' Desbloqueada = ya alcanzo ese rango por horas o uso el codigo secreto.
function Coll_MedalUnlocked(i as integer) as boolean
    if i <= Quest_RankIdx() then return true
    q = Quest_Get()
    return q.medals.DoesExist(i.ToStr())
end function

' Lista para el panel de medallas, siempre en el orden de los rangos.
function Coll_Medals() as object
    q = Quest_Get()
    ranks = Coll_Ranks()
    cur = Quest_RankIdx()
    out = []
    for i = 0 to ranks.Count() - 1
        r = ranks[i]
        unlocked = Coll_MedalUnlocked(i)
        need = r.min
        have = q.secs \ 3600
        if have > need or unlocked then have = need
        items = []
        progress = 1.0
        countText = ""
        if need = 0
            items.Push({ label: L("Rango de inicio: lo tienes desde el principio"), have: 1, need: 1, done: true, unit: "" })
            countText = L("Rango inicial")
        else
            items.Push({ label: L("Horas viendo películas o series"), have: have, need: need, done: unlocked, unit: " h" })
            if not unlocked then progress = q.secs / (need * 3600.0)
            if progress > 1 then progress = 1.0
            if unlocked
                countText = need.ToStr() + " / " + need.ToStr() + " h"
            else
                countText = Quest_Dur(q.secs) + " / " + need.ToStr() + " h"
            end if
        end if
        out.Push({ index: i, name: L(r.name), color: r.color, unlocked: unlocked, current: i = cur, need: need, total: ranks.Count(), progress: progress, items: items, countText: countText })
    end for
    return out
end function

' Titulos guardados con "+ Mi lista" (misma fuente que la antigua biblioteca).
' wanted: "movie" o "series"
function Coll_Saved(wanted as string) as object
    rows = invalid
    source = Track_LibSource(St_Integrations())
    if source <> ""
        cache = St_ReadFile("tlib_" + St_ActiveProfile().id)
        if type(cache) = "roAssociativeArray" and Str_Of(cache.source) = source and type(cache.rows) = "roArray" then rows = cache.rows
    end if
    if rows = invalid then rows = [{ title: "", items: St_Library() }]
    out = []
    seen = {}
    for each r in rows
        if type(r) = "roAssociativeArray" and type(r.items) = "roArray"
            for each e in r.items
                if type(e) = "roAssociativeArray"
                    id = Str_Of(e.id)
                    k = LCase(Str_Of(e.kind))
                    isSeries = k = "series" or k = "tv" or k = "anime"
                    isMovie = k = "movie" or k = ""
                    ok = (wanted = "series" and isSeries) or (wanted = "movie" and isMovie)
                    if ok and id <> "" and not seen.DoesExist(id)
                        seen[id] = true
                        out.Push({ id: id, name: Str_Of(e.name), poster: Str_Of(e.poster), kind: k })
                    end if
                end if
            end for
        end if
    end for
    return out
end function

' Fila "Seguir viendo" (la misma que el inicio) para la Coleccion.
function Coll_CwRoot() as dynamic
    rows = Content_ContinueRows()
    if rows.Count() = 0 then return invalid
    root = CreateObject("roSGNode", "ContentNode")
    root.appendChild(rows[0])
    return root
end function

' Pasa todos los datos a la pagina.
sub Coll_Refresh()
    if m.collection = invalid then return
    c = m.collection
    c.info = Coll_Info()
    c.petOn = Pets_On()
    c.pets = Coll_Pets()
    c.medals = Coll_Medals()
    c.cw = Coll_CwRoot()
    c.movies = Coll_Saved("movie")
    c.series = Coll_Saved("series")
end sub

' Solo medallas (al subir de rango o con el codigo secreto).
sub Coll_RefreshMedals()
    if m.collection = invalid then return
    m.collection.info = Coll_Info()
    m.collection.medals = Coll_Medals()
end sub

' Solo mascotas (despues de elegir o de activar/desactivar).
sub Coll_RefreshPets()
    if m.collection = invalid then return
    m.collection.petOn = Pets_On()
    m.collection.pets = Coll_Pets()
end sub

sub onCollAction()
    a = m.collection.action
    if type(a) <> "roAssociativeArray" then return
    t = Str_Of(a.type)
    if t = "petToggle"
        St_SetPref("petOn", not Pets_On())
        Pets_Sync()
        Coll_RefreshPets()
    else if t = "pet"
        id = Str_Of(a.id)
        if Coll_PetUnlocked(id)
            St_SetPref("petId", id)
            Pets_Sync()
            Coll_RefreshPets()
            Toast_Show(Pets_Name(id) + " " + L("te acompaña ahora"))
        else
            Toast_Show(L("Todavía está bloqueada. Cumple su misión para desbloquearla."))
        end if
    else if t = "open"
        Coll_OpenEntry(a.entry)
    end if
end sub

sub onCollCwItem()
    item = m.collection.cwItem
    if item = invalid then return
    Cw_Select(item)
end sub

sub Coll_OpenEntry(e as dynamic)
    if type(e) <> "roAssociativeArray" then return
    kind = LCase(Str_Of(e.kind))
    if kind = "" then kind = "movie"
    root = CreateObject("roSGNode", "ContentNode")
    item = Content_Item(root, {
        title: Str_Of(e.name)
        poster: Str_Of(e.poster)
        description: ""
        kind: kind
        metaId: Str_Of(e.id)
        videoId: ""
        background: ""
        metaLine: TypeLabel(kind)
        episodeLabel: ""
        progress: 0.0
    })
    openDetails(item)
end sub
