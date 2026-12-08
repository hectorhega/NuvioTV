' Modos de ambiente: pantalla propia por genero que reune titulos de todos los catalogos.
function Mood_Ids() as object
    return ["terror", "scifi", "accion", "aventura", "romance", "comedia", "anime", "fantasia", "superheroes"]
end function

function Mood_Label(id as string) as string
    if id = "scifi" then return L("Ciencia ficción")
    if id = "terror" then return L("Terror y suspenso")
    if id = "aventura" then return L("Aventura")
    if id = "accion" then return L("Acción")
    if id = "romance" then return L("Romance")
    if id = "comedia" then return L("Comedia")
    if id = "anime" then return L("Anime")
    if id = "fantasia" then return L("Fantasía")
    if id = "superheroes" then return L("Súper héroes")
    return L("Normal")
end function

'  Volumen del ambiente: lo elige el boton de volumen en pasos de 25 (0, 25, 50, 75, 100); por defecto 75.
function Mood_Level() as integer
    s = Str_Of(St_Pref("moodLevel"))
    if s = "" then return 75
    v = Int(Val(s))
    if v = 0 or v = 25 or v = 50 or v = 75 or v = 100 then return v
    return 75
end function

function Mood_VolMax() as float
    if m.moodLevel = invalid then return 75.0
    return m.moodLevel * 1.0
end function

function Mood_Id() as string
    id = Str_Of(St_Pref("mood"))
    for each k in Mood_Ids()
        if k = id then return id
    end for
    return "normal"
end function

sub Mood_Setup()
    m.fx = m.top.findNode("fx")
    m.moodScreen = m.top.findNode("moodScreen")
    m.moodOpen = false
    m.searchMood = ""
    id = Mood_Id()
    m.moodId = id
    m.nav.mood = id
    if m.fx <> invalid then m.fx.mode = id
    if m.moodScreen <> invalid then m.moodScreen.observeField("event", "onMoodEvent")
    ' Capa de particulas del tema para el resto de pantallas (se apaga sola en reproductor, trailer y salvapantallas).
    m.moodFx = m.top.findNode("moodFx")
    m.moodLevel = Mood_Level()
    m.moodMuted = m.moodLevel = 0
    m.moodScreen.level = m.moodLevel
    m.moodScreen.muted = m.moodMuted
    m.moodAudio = m.top.createChild("Audio")
    m.moodAudio.loop = true
    m.moodSndId = ""
    m.moodFading = false
    m.moodVol = Mood_VolMax()
    m.moodHasVol = m.moodAudio.hasField("volume")
    if m.moodHasVol then m.moodAudio.volume = Int(Mood_VolMax())
    m.moodFadeT = m.top.createChild("Timer")
    m.moodFadeT.duration = 0.05
    m.moodFadeT.repeat = true
    m.moodFadeT.observeField("fire", "Mood_FadeTick")
    ' Limpieza de portadas al salir: en tandas pequenas cada 0,1 s para no congelar la pantalla.
    m.moodClean = m.top.createChild("Timer")
    m.moodClean.duration = 0.1
    m.moodClean.repeat = true
    m.moodClean.observeField("fire", "Mood_CleanContent")
    m.moodCleanTicks = 0
    m.moodAppendTimer = m.top.createChild("Timer")
    m.moodAppendTimer.duration = 0.03
    m.moodAppendTimer.repeat = false
    m.moodAppendTimer.observeField("fire", "Mood_FlushPending")
    m.moodSheetAt = CreateObject("roTimespan")
    m.moodSheetAt.Mark()
    m.player.observeField("visible", "Mood_FxSync")
    m.trailerPlayer.observeField("visible", "Mood_FxSync")
    m.ambient.observeField("visible", "Mood_FxSync")
    m.details.observeField("visible", "Mood_FxSync")
    Mood_FxSync()
end sub

sub Mood_FxSync()
    id = Str_Of(m.moodId)
    if id = "" then id = "normal"
    if m.moodFx <> invalid
        ' Sin animaciones en TV en vivo ni en las fichas; solo se ven en una ficha abierta desde la cuadricula de un tema (pantalla del modo o su busqueda).
        inDetails = (m.details.visible or Bool_Of(m.detailsOpen, false)) and Str_Of(m.searchMood) = ""
        on = id <> "normal" and not Bool_Of(m.moodOpen, false) and not Bool_Of(m.iptvOpen, false) and not inDetails and not m.player.visible and not m.trailerPlayer.visible and not m.ambient.visible
        if m.moodFx.mood <> id then m.moodFx.mood = id
        m.moodFx.visible = on
        m.moodFx.active = on
    end if
    Mood_SoundSync(id)
end sub

' Sonido del tema: suena en la pantalla del modo y en su busqueda; se calla en fichas, reproductor, trailer y salvapantallas.
sub Mood_SoundSync(id as string)
    if m.moodAudio = invalid then return
    inMood = Bool_Of(m.moodOpen, false) or Str_Of(m.searchMood) <> ""
    want = id <> "normal" and inMood and not Bool_Of(m.moodMuted, false) and not m.details.visible and not m.player.visible and not m.trailerPlayer.visible and not m.ambient.visible
    if want
        if Str_Of(m.moodSndId) <> id
            ' Tema nuevo (el desvanecido solo se aplica a Accion).
            m.moodFadeT.control = "stop"
            m.moodFading = false
            c = CreateObject("roSGNode", "ContentNode")
            c.url = Mood_SoundUri(id)
            c.streamFormat = "mp3"
            m.moodAudio.control = "stop"
            m.moodAudio.content = c
            if id = "accion"
                ' Accion es el unico audio sin desvanecido propio: entra subiendo suave.
                m.moodVol = 0.0
                if m.moodHasVol then m.moodAudio.volume = 0
            else
                m.moodVol = Mood_VolMax()
                if m.moodHasVol then m.moodAudio.volume = Int(Mood_VolMax())
            end if
            m.moodAudio.control = "play"
            m.moodSndId = id
            if id = "accion" and m.moodHasVol then Mood_FadeStart(Mood_VolMax(), 0.06, false)
        else if m.moodAudio.state <> "playing" and m.moodAudio.state <> "buffering"
            if id = "accion"
                m.moodVol = 0.0
                if m.moodHasVol then m.moodAudio.volume = 0
            else
                m.moodVol = Mood_VolMax()
                if m.moodHasVol then m.moodAudio.volume = Int(Mood_VolMax())
            end if
            m.moodAudio.control = "play"
            if id = "accion" and m.moodHasVol then Mood_FadeStart(Mood_VolMax(), 0.06, false)
        else if m.moodFading and Bool_Of(m.moodFadeStop, false)
            ' Estaba bajando y se vuelve a querer el tema: sube de nuevo.
            if m.moodHasVol then Mood_FadeStart(Mood_VolMax(), 0.10, false)
        end if
    else if Str_Of(m.moodSndId) <> ""
        if not (m.moodFading and Bool_Of(m.moodFadeStop, false))
            Mood_FadeOut()
        end if
    end if
end sub

' Salida: si el equipo permite volumen baja suave en ~1 s; si no, se detiene (el final del bucle ya trae su propio desvanecimiento).
sub Mood_FadeOut()
    ' Solo Accion se desvanece al salir; los demas audios ya traen su propio final y se detienen directo.
    if m.moodHasVol and Str_Of(m.moodSndId) = "accion"
        Mood_FadeStart(0.0, 0.17, true)
        return
    end if
    m.moodAudio.control = "stop"
    m.moodSndId = ""
    m.moodFading = false
    m.moodFadeStop = false
end sub

sub Mood_FadeStart(target as float, rate as float, stopAfter as boolean)
    m.moodFadeTarget = target
    m.moodFadeRate = rate
    m.moodFadeStop = stopAfter
    m.moodFading = true
    m.moodFadeCount = 0
    m.moodFadeT.control = "start"
end sub

sub Mood_FadeTick()
    if m.moodAudio = invalid then return
    if not m.moodHasVol then return
    diff = m.moodFadeTarget - m.moodVol
    m.moodVol = m.moodVol + diff * m.moodFadeRate
    if Abs(m.moodFadeTarget - m.moodVol) < 1.5 then m.moodVol = m.moodFadeTarget
    m.moodAudio.volume = Int(m.moodVol)
    if m.moodVol = m.moodFadeTarget
        m.moodFadeT.control = "stop"
        m.moodFading = false
        if Bool_Of(m.moodFadeStop, false)
            m.moodAudio.control = "stop"
            m.moodSndId = ""
            m.moodFadeStop = false
        end if
    end if
end sub

' Cada OK sube el volumen 25% (0, 25, 50, 75, 100); despues de 100 vuelve a 0. El nivel se guarda aunque se salga del modo.
sub Mood_ToggleMute()
    lv = Int(Mood_VolMax()) + 25
    if lv > 100 then lv = 0
    m.moodLevel = lv
    St_SetPref("moodLevel", lv.ToStr())
    m.moodMuted = lv = 0
    m.moodScreen.level = lv
    m.moodScreen.muted = m.moodMuted
    ' Si ya esta sonando, el nuevo nivel se aplica de inmediato.
    if lv > 0 and m.moodHasVol and Str_Of(m.moodSndId) <> "" and not Bool_Of(m.moodFadeStop, false)
        m.moodFadeT.control = "stop"
        m.moodFading = false
        m.moodVol = lv * 1.0
        m.moodAudio.volume = lv
    end if
    Mood_FxSync()
end sub

sub Mood_Rain()
    if m.fx = invalid then return
    m.fx.cmd = { type: "rain" }
end sub

' Boton "Ambiente" del panel: abre directo el ambiente guardado; si estas en modo normal,
' entra al primer ambiente de la lista (sin mostrar el menu de ambientes).
sub Mood_Open()
    id = Mood_Id()
    if id = "normal"
        ids = Mood_Ids()
        id = ids[0]
        St_SetPref("mood", id)
        m.moodId = id
        m.nav.mood = id
        if m.fx <> invalid then m.fx.mode = id
    end if
    Mood_Show(id)
end sub

sub Mood_Pick()
    ' Si el menu ya esta abierto no se vuelve a abrir (un OK mantenido lo abria y cerraba en bucle).
    if m.sheet.visible then return
    m.moodSheetAt.Mark()
    cur = Mood_Id()
    items = []
    focus = 0
    ids = Mood_Ids()
    for i = 0 to ids.Count() - 1
        if ids[i] = cur then focus = i
        items.Push({ id: ids[i], label: Mood_Label(ids[i]), checked: ids[i] = cur })
    end for
    items.Push({ id: "normal", label: L("Volver al modo normal"), checked: cur = "normal" })
    Sheet_Open({ title: L("Modo de ambiente"), items: items, focus: focus, style: "cards", width: 760, compact: true, wrap: true }, "moodPick", {})
end sub

sub Mood_Chosen(choice as string)
    if choice = ""
        focusCurrent()
        return
    end if
    ' Elegir el modo que ya esta abierto: solo se cierra el menu (sin recargar todo).
    if choice = Str_Of(m.moodId) and choice <> "normal" and Bool_Of(m.moodOpen, false)
        focusCurrent()
        return
    end if
    St_SetPref("mood", choice)
    m.moodId = choice
    m.nav.mood = choice
    if m.fx <> invalid then m.fx.mode = choice
    if choice = "normal"
        if Bool_Of(m.moodOpen, false) then Mood_Close(false)
        Mood_FxSync()
        Toast_Show(L("Modo normal"))
        focusCurrent()
    else
        Mood_Show(choice)
    end if
end sub

' Etiquetas que cuentan como "de este genero" (ingles, espanol y portugues). Se usan para elegir catalogos,
' para filtrar cada titulo por sus etiquetas y para la busqueda dentro del modo.
function Mood_Aliases(id as string) as object
    if id = "scifi" then return ["sci-fi", "science fiction", "ciencia ficción", "ciencia ficcion", "scifi", "ficción científica", "ficcion cientifica", "ficção científica", "ficcao cientifica"]
    if id = "terror" then return ["horror", "terror", "thriller", "suspense", "suspenso", "suspensão", "slasher"]
    if id = "accion" then return ["action", "acción", "accion", "ação", "acao"]
    if id = "aventura" then return ["adventure", "aventura", "aventuras"]
    if id = "romance" then return ["romance", "romantic", "romántica", "romantica", "romántico", "romantico"]
    if id = "comedia" then return ["comedy", "comedia", "comédia"]
    if id = "anime" then return ["anime", "animation", "アニメ"]
    if id = "fantasia" then return ["fantasy", "fantasía", "fantasia", "fantástico", "fantastico"]
    if id = "superheroes" then return ["superhero", "super hero", "super-hero", "superhéroe", "superheroe", "superhéroes", "superheroes", "super héroes", "super heroes", "súper héroes", "super-héroes"]
    return []
end function

' Etiquetas que descartan un titulo aunque tenga la del genero (documentales, realities, infantiles en terror...).
function Mood_Reject(id as string) as object
    out = ["documentary", "documental", "documentário", "reality", "talk-show", "talk show", "news", "noticias", "game-show", "game show", "soap"]
    if id = "terror" then out.Append(["family", "familiar", "kids", "infantil", "children"])
    if id = "comedia" or id = "romance" then out.Append(["horror", "terror"])
    if id = "anime" then return []
    return out
end function

' Consulta TMDB de respaldo por género; no usa búsquedas de estrenos recientes.
function Mood_Tmdb(id as string) as object
    q = { genres: "", keywords: "", exclude: "99", lang: "" }
    if id = "terror"
        q.genres = "27|53"
        q.exclude = "99|10751"
    else if id = "scifi"
        q.genres = "878"
    else if id = "accion"
        q.genres = "28"
    else if id = "aventura"
        q.genres = "12"
    else if id = "romance"
        q.genres = "10749"
        q.exclude = "99|27"
    else if id = "comedia"
        q.genres = "35"
        q.exclude = "99|27"
    else if id = "anime"
        q.genres = "16"
        q.lang = "ja"
    else if id = "fantasia"
        q.genres = "14"
    else if id = "superheroes"
        q.keywords = "9715|849|180547"
    end if
    return q
end function

function Mood_TmdbKey() as string
    key = Key_Tmdb(St_Integrations())
    if key = "" then key = Config_TmdbKey()
    return key
end function

' Clave simple para comparar titulos (minusculas, solo letras y numeros).
function Mood_TitleKey(t as string) as string
    return CreateObject("roRegex", "[^a-z0-9]", "i").ReplaceAll(LCase(t), "")
end function

' Fecha de estreno normalizada AAAA-MM-DD (vacia si no hay).
function Mood_Rel(it as object) as string
    rel = Left(Str_Of(it.released), 10)
    if Len(rel) < 4 then rel = Str_Of(it.releaseInfo)
    if Len(rel) = 4 then rel = rel + "-06-30"
    if Len(rel) < 10 then return ""
    return rel
end function

' Tipos de catalogo: solo películas; Anime usa únicamente series y catálogos de anime.
function Mood_KindOk(id as string, kind as string) as boolean
    k = LCase(kind)
    if id = "anime" then return k = "series" or k = "anime"
    return k = "movie"
end function

' Catalogos de anime sin selector de genero (p. ej. Kitsu): se reconocen por su nombre.
function Mood_IsAnimeCat(cat as object) as boolean
    n = LCase(Str_Of(cat.id) + " " + Str_Of(cat.name) + " " + Str_Of(cat.title) + " " + Str_Of(cat.kind))
    return Instr(1, n, "anime") > 0 or Instr(1, n, "kitsu") > 0
end function

' Devuelve TODOS los generos del catalogo que encajan con el modo (p. ej. Horror y Thriller para "Terror y suspenso").
function Mood_FindGenres(cat as object, id as string) as object
    found = []
    if type(cat.genres) <> "roArray" then return found
    aliases = Mood_Aliases(id)
    for each g in cat.genres
        lg = LCase(Str_Of(g))
        for each a in aliases
            if lg = a
                found.Push(Str_Of(g))
                exit for
            end if
        end for
    end for
    if found.Count() > 0 then return found
    for each g in cat.genres
        lg = LCase(Str_Of(g))
        for each a in aliases
            if Instr(1, lg, a) > 0
                found.Push(Str_Of(g))
                exit for
            end if
        end for
    end for
    return found
end function

' Abre la pantalla del modo y busca el genero en los catalogos de peliculas (Anime: peliculas y series).
' Cada modo consulta únicamente catálogos del tipo permitido y del género seleccionado.
sub Mood_Show(id as string)
    if m.moodClean <> invalid then m.moodClean.control = "stop"
    Mood_Cancel()
    hideExpanded()
    Gif_Hide()
    hasTmdb = Mood_TmdbKey() <> ""
    jobs = []
    ' Anime: las portadas salen del carril de Crunchyroll (Series), igual que la tarjeta "más" (TMDB, proveedor 283).
    animeCr = id = "anime" and hasTmdb
    if animeCr
        jobs.Push({ cat: invalid, genre: "", skip: 0, pages: 0, more: true, loading: false, tmdb: true, provider: "283", media: "tv" })
    end if
    if not animeCr and type(m.catalogs) = "roArray"
        for each c in m.catalogs
            if type(c) = "roAssociativeArray" and Str_Of(c.base) <> "" and Str_Of(c.id) <> ""
                if Mood_KindOk(id, Str_Of(c.kind))
                    gl = Mood_FindGenres(c, id)
                    if gl.Count() = 0 and id = "anime" and Mood_IsAnimeCat(c) then gl = [""]
                    for each g in gl
                        jobs.Push({ cat: c, genre: g, skip: 0, pages: 0, more: true, loading: false, tmdb: false })
                    end for
                end if
            end if
        end for
    end if
    ' TMDB solo se consulta como respaldo cuando ningun catalogo ofrece el genero elegido.
    if hasTmdb and jobs.Count() = 0
        jobs.Push({ cat: invalid, genre: "", skip: 0, pages: 0, more: true, loading: false, tmdb: true })
    end if
    root = CreateObject("roSGNode", "ContentNode")
    root.addFields({ shape: "poster", labels: true })
    top = CreateObject("roSGNode", "ContentNode")
    m.moodState = { id: id, jobs: jobs, tasks: [], seen: {}, titles: {}, pending: [], total: 0, want: 36, stopped: false }
    m.moodScreen.mood = id
    m.moodScreen.title = Mood_Label(id)
    m.moodScreen.info = ""
    m.moodScreen.status = ""
    m.moodScreen.railTitle = ""
    m.moodScreen.topContent = top
    m.moodScreen.content = root
    m.moodScreen.loading = jobs.Count() > 0
    m.moodOpen = true
    Mood_FxSync()
    m.moodScreen.visible = true
    m.moodScreen.active = true
    m.moodScreen.setFocus(true)
    m.moodScreen.focusBar = true
    if jobs.Count() = 0
        m.moodScreen.status = L("Tus catálogos no tienen este género") + chr(10) + L("Agrega un addon con catálogos de ") + Mood_Label(id)
        return
    end if
    Mood_Pump()
end sub

function Mood_TmdbTask(id as string, page as integer, recentDays as integer, provider = "" as string, media = "movie" as string) as object
    q = Mood_Tmdb(id)
    task = CreateObject("roSGNode", "DiscoverTask")
    task.tmdbMedia = media
    if provider <> ""
        ' Carril de plataforma (Crunchyroll): misma consulta que la tarjeta "más", sin filtros de género.
        task.tmdbProvider = provider
        task.coverOnly = false
    else
        task.tmdbGenres = q.genres
        task.tmdbKeywords = q.keywords
        task.tmdbExclude = q.exclude
        task.tmdbLang = q.lang
        task.coverOnly = true
    end if
    task.recentDays = recentDays
    task.page = page
    task.observeField("result", "onMoodResult")
    return task
end function

' Publica un lote pequeno en la cuadrícula y mantiene el resto en memoria.
' Así cada entrada muestra como máximo 45 títulos y no crea un salto al insertar una página grande.
sub Mood_FlushPending()
    st = m.moodState
    if st = invalid or st.pending.Count() = 0 then return
    room = st.want - st.total
    if room <= 0 then return
    nodes = []
    limit = 9
    while room > 0 and st.pending.Count() > 0 and nodes.Count() < limit
        f = st.pending[0]
        st.pending.Delete(0)
        nodes.Push(f.node)
        st.total = st.total + 1
        room = room - 1
    end while
    if nodes.Count() > 0
        m.moodScreen.addItems = nodes
        m.moodScreen.status = ""
        m.moodScreen.info = st.total.ToStr() + " " + L("títulos")
    end if
    if st.pending.Count() > 0 then m.moodAppendTimer.control = "start"
end sub

' Lanza pedidos en segundo plano; la navegación nunca espera a que terminen.
sub Mood_Pump()
    st = m.moodState
    if st = invalid or Bool_Of(st.stopped, false) then return
    Mood_FlushPending()
    if st.total + st.pending.Count() < st.want
        for each job in st.jobs
            if st.tasks.Count() >= 2 then exit for
            limit = 8
            if job.tmdb then limit = 12
            if st.total + st.pending.Count() < st.want and st.total < 360 and job.more and not job.loading and job.pages < limit
                if job.tmdb
                    if job.DoesExist("provider")
                        task = Mood_TmdbTask(st.id, job.pages + 1, 0, job.provider, job.media)
                    else
                        task = Mood_TmdbTask(st.id, job.pages + 1, 0)
                    end if
                else
                    cat = job.cat
                    task = CreateObject("roSGNode", "DiscoverTask")
                    task.base = cat.base
                    task.kind = cat.kind
                    task.catalogId = cat.id
                    task.genre = job.genre
                    task.accept = Mood_Aliases(st.id)
                    task.reject = Mood_Reject(st.id)
                    task.filter = Str_Of(cat.filter)
                    task.skip = job.skip
                    task.coverOnly = true
                    task.observeField("result", "onMoodResult")
                end if
                job.loading = true
                st.tasks.Push({ task: task, job: job, rank: false })
                task.control = "RUN"
            end if
        end for
    end if
    m.moodScreen.loading = st.tasks.Count() > 0
    if st.tasks.Count() = 0 and st.pending.Count() = 0 and st.total = 0 and m.moodScreen.status = ""
        m.moodScreen.status = L("No se encontró contenido de este género")
    end if
end sub

sub onMoodResult(event as object)
    task = event.getRoSGNode()
    st = m.moodState
    if st = invalid or Bool_Of(st.stopped, false) then return
    entry = invalid
    keep = []
    for each e in st.tasks
        if e.task.isSameNode(task) then entry = e else keep.Push(e)
    end for
    if entry = invalid then return
    st.tasks = keep
    r = task.result
    if type(r) <> "roAssociativeArray" or type(r.items) <> "roArray" then r = { items: [], count: 0 }

    job = entry.job
    job.loading = false
    fresh = []
    tmp = CreateObject("roSGNode", "ContentNode")
    for each it in r.items
        key = Str_Of(it.kind) + ":" + Str_Of(it.metaId)
        tk = Mood_TitleKey(Str_Of(it.title))
        ok = Str_Of(it.poster) <> "" and not st.seen.DoesExist(key)
        if ok and tk <> "" and st.titles.DoesExist(tk) then ok = false
        if ok
            st.seen[key] = true
            node = Content_Item(tmp, it)
            fresh.Push({ node: node, key: key, tk: tk, rel: Mood_Rel(it) })
        end if
    end for
    count = ToInt(r.count, 0)
    job.skip = job.skip + count
    job.pages = job.pages + 1
    if job.tmdb
        job.more = count > 0 and not Bool_Of(r.done, false) and (fresh.Count() > 0 or job.pages < 2)
    else
        job.more = count > 0 and Bool_Of(job.cat.skip, false) and (fresh.Count() > 0 or job.pages < 2)
    end if
    if fresh.Count() > 0
        for each f in fresh
            if f.tk <> "" then st.titles[f.tk] = true
            st.pending.Push(f)
        end for
    end if
    Mood_Pump()
end sub

sub onMoodEvent(event as object)
    ev = event.getData()
    if type(ev) <> "roAssociativeArray" then return
    if ev.type = "pauseLoad"
        Mood_StopLoading()
    else if ev.type = "back"
        ' Atras desde el boton "Cambiar modo": salir al inicio.
        Mood_Close(false)
        m.area = "page"
        showPage("home")
    else if ev.type = "mode"
        if not m.sheet.visible then Mood_Pick()
    else if ev.type = "search"
        Mood_SearchOpen()
    else if ev.type = "mute"
        Mood_ToggleMute()
    else if ev.type = "near"
        st = m.moodState
        if st <> invalid and not Bool_Of(st.stopped, false)
            st.want = st.total + 36
            Mood_Pump()
        end if
    else if ev.type = "select"
        Mood_Select(ToInt(ev.index, -1), Bool_Of(ev.rank, false))
    end if
end sub

' Busqueda dentro del modo: solo muestra portadas del genero elegido.
sub Mood_SearchOpen()
    id = Str_Of(m.moodId)
    Mood_Close(false)
    ' Empezar limpio: sin texto ni resultados de busquedas anteriores.
    if m.searchTask <> invalid
        m.searchTask.unobserveField("row")
        m.searchTask.unobserveField("done")
        m.searchTask.control = "STOP"
        m.searchTask = invalid
    end if
    m.lastQuery = ""
    m.searchMood = ""
    m.searchGrid.content = CreateObject("roSGNode", "ContentNode")
    m.searchGrid.visible = false
    m.keyboard.text = ""
    m.area = "page"
    m.nav.active = "search"
    showPage("search")
    m.searchMood = id
    m.top.findNode("searchHeading").text = L("Buscar en ") + Mood_Label(id)
    Search_Idle()
    Mood_FxSync()
end sub

' Salir de la busqueda del modo: restaura el titulo normal.
sub Mood_SearchReset()
    if Str_Of(m.searchMood) = "" then return
    m.searchMood = ""
    if not Bool_Of(m.sportsMode, false) then m.top.findNode("searchHeading").text = L("Buscar")
    Mood_FxSync()
end sub

' Atras dentro de la busqueda del modo: vuelve a la pantalla del modo.
sub Mood_SearchExit()
    id = Str_Of(m.searchMood)
    Mood_SearchReset()
    if m.searchTask <> invalid
        m.searchTask.unobserveField("row")
        m.searchTask.unobserveField("done")
        m.searchTask.control = "STOP"
        m.searchTask = invalid
    end if
    m.lastQuery = ""
    m.keyboard.text = ""
    m.searchGrid.visible = false
    Mood_Show(id)
end sub

sub Mood_Select(index as integer, rank as boolean)
    ' Con un menu, una ficha o el reproductor encima no se abre otra pelicula.
    if m.sheet.visible or m.detailsOpen or m.player.visible then return
    if rank then root = m.moodScreen.topContent else root = m.moodScreen.content
    if root = invalid or index < 0 or index >= root.getChildCount() then return
    item = root.getChild(index)
    if item = invalid then return
    Mood_Rain()
    openDetails(item)
    ' Marca de donde se eligio el titulo: solo asi cuenta para las mascotas.
    if m.ctx <> invalid then m.ctx.moodTheme = Mood_PickTheme()
end sub

function Mood_PickTheme() as string
    id = ""
    if m.moodState <> invalid then id = Str_Of(m.moodState.id)
    if id = "" then id = Str_Of(m.moodId)
    for each k in Mood_Ids()
        if k = id then return id
    end for
    return ""
end function

' Detiene la paginación al pulsar Atrás sin borrar las portadas ya cargadas.
sub Mood_StopLoading()
    st = m.moodState
    if st = invalid or Bool_Of(st.stopped, false) then return
    st.stopped = true
    if m.moodAppendTimer <> invalid then m.moodAppendTimer.control = "stop"
    st.pending = []
    for each e in st.tasks
        e.task.unobserveField("result")
        e.task.control = "STOP"
    end for
    st.tasks = []
    m.moodScreen.loading = false
end sub

sub Mood_Cancel()
    st = m.moodState
    if st <> invalid
        for each e in st.tasks
            e.task.unobserveField("result")
            e.task.control = "STOP"
        end for
    end if
    m.moodState = invalid
end sub

sub Mood_Close(refocus as boolean)
    if not Bool_Of(m.moodOpen, false) then return
    m.moodOpen = false
    Mood_Cancel()
    m.moodScreen.active = false
    m.moodScreen.visible = false
    m.moodScreen.loading = false
    Mood_FxSync()
    ' Liberar las portadas pesa: se hace despues y en tandas pequenas, sin congelar la salida.
    if m.moodClean <> invalid
        m.moodCleanTicks = 0
        m.moodClean.control = "stop"
        m.moodClean.control = "start"
    end if
    if refocus then focusCurrent()
end sub

sub Mood_CleanContent()
    if Bool_Of(m.moodOpen, false)
        m.moodClean.control = "stop"
        return
    end if
    ' Espera ~1 s: deja pasar el cambio de pantalla antes de tocar nada.
    m.moodCleanTicks = m.moodCleanTicks + 1
    if m.moodCleanTicks < 10 then return
    pending = false
    for each root in [m.moodScreen.content, m.moodScreen.topContent]
        if root <> invalid
            n = root.getChildCount()
            if n > 0
                cut = 20
                if n < cut then cut = n
                root.removeChildrenIndex(cut, n - cut)
                if n - cut > 0 then pending = true
            end if
        end if
    end for
    if not pending then m.moodClean.control = "stop"
end sub
