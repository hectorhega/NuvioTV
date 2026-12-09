' ---------------------------------------------------------------
' TV en vivo (IPTV) — Port del apartado TV en vivo del ZIP 4K
' Alexuper TV (V2.2.8), adaptado a Nova TV Premium.
'
' Misma interfaz y funciones del 4K (lista, categorías, favoritos
' con estrella, buscar, panel a pantalla completa, PIN +18,
' doble OK a pantalla completa, recuperación con salto de canal),
' pero los canales vienen de listas M3U/M3U8 locales y se
' reproducen DIRECTO, sin API del proveedor, sin slbInfo,
' sin startPlayLive y sin proxy local 127.0.0.1:8888.
'
' Fuente de datos:
'   Sin lista por defecto: el TV en vivo arranca vacío.
'   El usuario agrega sus propias listas con AGREGAR LISTA POR URL
'   o AGREGAR USUARIO.
' Las categorías son los group-title en el orden del archivo.
'
' Regiones: grid (lista) -> catsbar (botones + desplegable) ->
' preview. Región "cats" = overlay grande de categorías.
' Atrás en grid -> catsbar; en catsbar -> salir (m.top.back);
' en cats -> grid. En pantalla completa: arriba/abajo cambia
' de canal, OK abre el panel, Atrás sale a incrustado.
' ---------------------------------------------------------------

sub init()
    m.bg = m.top.findNode("bg")
    m.browse = m.top.findNode("browse")
    m.video = m.top.findNode("video")
    m.video.focusable = false
    m.catsOverlay = m.top.findNode("catsOverlay")
    m.fullPanel = m.top.findNode("fullPanel")
    m.osd = m.top.findNode("osd")
    m.osdLogo = m.top.findNode("osdLogo")
    m.osdName = m.top.findNode("osdName")
    m.osdInfo = m.top.findNode("osdInfo")
    m.osdHint = m.top.findNode("osdHint")
    m.loading = m.top.findNode("loading")
    m.loadSpin = m.top.findNode("loadSpin")
    m.loadText = m.top.findNode("loadText")
    m.errorBox = m.top.findNode("errorBox")
    m.errTitle = m.top.findNode("errTitle")
    m.errText = m.top.findNode("errText")
    m.osdTimer = m.top.findNode("osdTimer")
    m.recTimer = m.top.findNode("recTimer")
    m.holdTimer = m.top.findNode("holdTimer")
    m.zapTimer = m.top.findNode("zapTimer")
    m.liveBanner = m.top.findNode("liveBanner")
    m.liveBannerIcon = m.top.findNode("liveBannerIcon")
    m.liveBlinkTimer = m.top.findNode("liveBlinkTimer")
    m.listBlinkTimer = m.top.findNode("listBlinkTimer")
    m.listStopTimer = m.top.findNode("listStopTimer")
    m.wheelTimer = m.top.findNode("wheelTimer")
    m.pwTimer = m.top.findNode("pwTimer")
    m.liveDim = false

    m.video.observeField("state", "Lv_OnVideoState")
    m.osdTimer.observeField("fire", "Lv_OnOsdTimer")
    m.recTimer.observeField("fire", "Lv_OnRecTimer")
    m.holdTimer.observeField("fire", "Lv_OnHoldTick")
    m.zapTimer.observeField("fire", "Lv_OnZapTimer")
    if m.liveBlinkTimer <> invalid then m.liveBlinkTimer.observeField("fire", "Lv_OnLiveBlink")
    if m.listBlinkTimer <> invalid then m.listBlinkTimer.observeField("fire", "Lv_OnListBlink")
    if m.listStopTimer <> invalid then m.listStopTimer.observeField("fire", "Lv_OnListStopTimer")
    if m.wheelTimer <> invalid then m.wheelTimer.observeField("fire", "Lv_OnWheelTick")
    if m.pwTimer <> invalid then m.pwTimer.observeField("fire", "Lv_OnPwTick")

    ' Acento: viene de m.top.accent (morado 0x107C10FF por defecto).
    m.accent = "0x107C10FF"
    m.accent2 = "0x5E35B1FF"
    if Lv_SafeStr(m.top.accent) <> "" then m.accent = Lv_SafeStr(m.top.accent)
    m.fontCache = {}

    ' Datos
    m.loaded = false
    m.dataSource = ""
    m.allChannels = []
    m.categories = []
    m.catCache = {}
    m.catIdx = 0
    m.liveCatCursor = 0
    m.savedLiveCatIdx = 0
    m.items = []
    m.gridIdx = 0
    m.rowOffset = 0
    m.gridState = "ready"
    m.region = "grid"
    m.panelW = 200

    ' Favoritos (persistentes en registro, ver Lv_LoadFavs)
    m.favs = {}
    m.favOrder = []
    m.liveFavsOnly = false
    m.liveFavsSaved = invalid
    m.liveFavFocus = false
    m.liveFavArm = false
    m.liveFavJustRemoved = false

    ' Búsqueda
    m.liveAllItems = invalid
    m.searchTerm = ""
    m.lastChanSearch = ""

    ' Botones / desplegable de categorías
    m.catBtnIdx = 0
    m.stripCursor = 0
    m.catStripOffset = 0

    ' Reproducción
    m.playing = invalid
    m.livePlayingIdx = -1
    m.liveFullscreen = false
    m.formats = ["hls"]
    m.fmtAttempt = 0
    m.switchingLive = false
    m.zapping = false
    ' Optimización de logos/reproducción: reutilizar las filas de la lista
    ' (y sus Poster de logo) entre renders para no volver a descargar
    ' las imágenes en cada tecla; solo se reconstruyen si cambia el contenido.
    m.listSig = ""
    m.listRows = invalid
    m.listGroupNode = invalid
    m.previewArtNode = invalid
    m.previewGroupNode = invalid

    ' Panel a pantalla completa
    m.fullPanelMode = ""
    m.fullPanelCursor = 0
    m.fullPanelStarFocus = false
    m.fullPanelStarArm = false
    m.fullPanelPositions = {}
    m.fullPanelWidth = 500
    m.fullPanelWidthKey = ""
    m.fullPanelWaiting = false

    ' PIN / adultos
    m.adultUnlocked = false
    m.adultPendingCat = -1
    m.adultPendingIdx = -1
    m.pinContext = ""
    m.pinMode = ""
    m.pinEntry1 = ""
    m.pinDlg = invalid

    ' Recuperación
    m.recoveryState = "IDLE"
    m.recoveryGeneration = 0
    m.recoveryTried = {}
    m.recoveryRetryUsed = false
    m.recoveryWasPlaying = false
    m.recoveryInternal = false
    m.recTimerKind = ""
    m.recTimerGen = 0

    ' Teclado (AlexKeyboard) y diálogos
    m.kbKind = ""
    m.kbDlg = invalid
    m.kbText = ""
    m.kbCancel = false
    m.kbHandled = false
    m.dlgKind = ""

    ' Listas (carrusel inferior: agregar por URL / usuario Xtream)
    m.playlists = invalid
    m.currentListId = ""
    m.listRow = 1
    m.addBtnIdx = 0
    m.listCursor = 0
    m.listOffsetX = 0
    m.listRowOffset = 0
    m.listRowIcons = []
    m.btnBlink = []
    m.listBlinkDim = false
    m.autoPlayAfterLoad = false
    m.listTask = invalid
    m.listTaskMode = ""
    m.listTaskDone = false
    m.pendingAddUrl = ""
    m.pendingAddName = ""
    m.pendingAddType = ""
    m.pendingListEntry = invalid
    m.xtServer = ""
    m.xtUser = ""
    m.xtPass = ""
    m.lastAddUrl = ""

    ' Mantener pulsado arriba/abajo
    m.holdKey = ""
    m.holdActive = false
    m.holdRepeat = false
    m.holdSpan = CreateObject("roTimespan")

    ' Lista lateral de canales tipo carrusel (selector fijo, canales que se mueven)
    m.wheel = invalid
    Lv_WheelInit()
end sub

sub applyAccent()
    color = Lv_SafeStr(m.top.accent)
    if color = "" then color = "0x107C10FF"
    m.accent = color
    if m.loaded then Lv_RenderBrowser()
end sub

sub onActive()
    if m.top.active
        Lv_LoadData()
        Lv_BuildPlaylists()
        ' Auto-cargar México Canal Premium si no hay ninguna activa.
        ' Es archivo local del paquete, carga al instante.
        if m.currentListId = "" and m.playlists <> invalid and m.playlists.Count() > 0
            startIdx = Lv_PlaylistIndexById("lst-1-mexico-premium")
            if startIdx < 0 then startIdx = 0
            m.listCursor = startIdx
            Lv_LoadPlaylist(m.playlists[startIdx])
        end if
        Lv_LoadFavs()
        Lv_ResumeLastLive()
        if m.liveBanner <> invalid then m.liveBanner.visible = not m.liveFullscreen
        if m.liveBlinkTimer <> invalid then m.liveBlinkTimer.control = "start"
        if m.listBlinkTimer <> invalid then m.listBlinkTimer.control = "start"
        m.top.setFocus(true)
    else
        if m.liveBlinkTimer <> invalid then m.liveBlinkTimer.control = "stop"
        if m.listBlinkTimer <> invalid then m.listBlinkTimer.control = "stop"
        Lv_StopAll()
    end if
end sub

' Parpadeo del icono verde del cartel "TV en vivo" (como el del panel lateral: opacidad 1.0 / 0.2).
sub Lv_OnLiveBlink()
    if m.liveBannerIcon = invalid then return
    m.liveDim = not m.liveDim
    if m.liveDim then m.liveBannerIcon.opacity = 0.2 else m.liveBannerIcon.opacity = 1.0
end sub

' Parpadeo de los iconos verdes de los renglones de listas.
sub Lv_OnListBlink()
    m.listBlinkDim = not m.listBlinkDim
    if m.listRowIcons = invalid then return
    for each ic in m.listRowIcons
        if ic <> invalid
            if m.listBlinkDim then ic.opacity = 0.2 else ic.opacity = 1.0
        end if
    end for
    if m.btnBlink <> invalid
        for each bt in m.btnBlink
            if bt <> invalid
                if m.listBlinkDim then bt.opacity = 0.2 else bt.opacity = 1.0
            end if
        end for
    end if
end sub

' ---------------------------------------------------------------
' Helpers locales (prefijo Lv_ para no chocar con Util/Iptv/bslib)
' ---------------------------------------------------------------
function Lv_SafeStr(value as dynamic) as string
    if value = invalid then return ""
    return value.ToStr()
end function

function Lv_Tern(cond as boolean, a as dynamic, b as dynamic) as dynamic
    if cond then return a
    return b
end function

function Lv_Font(size as integer, bold as boolean) as object
    key = size.ToStr() + Lv_Tern(bold, "b", "r")
    if m.fontCache.DoesExist(key) then return m.fontCache[key]
    f = CreateObject("roSGNode", "Font")
    if bold then f.uri = "font:BoldSystemFontFile" else f.uri = "font:SystemFontFile"
    f.size = size
    m.fontCache[key] = f
    return f
end function

' Ancho aproximado de texto, igual que el TextW del 4K.
function Lv_TextW(s as string, size as integer) as integer
    return Int(Len(s) * size * 0.56)
end function

' Cambia el alfa de un color "0xRRGGBBAA" por el de 2 dígitos dado.
function Lv_Alpha(color as string, alpha as string) as string
    if Len(color) = 10 then return Left(color, 8) + alpha
    return color
end function

function Lv_Reg() as object
    return CreateObject("roRegistrySection", "nuviotv_iptv_live")
end function

' Categoría adulta: el nombre contiene 18, adult o xxx (igual que el 4K).
function Lv_IsAdultGroup(name as string) as boolean
    low = LCase(name)
    if Instr(1, low, "18") > 0 then return true
    if Instr(1, low, "adult") > 0 then return true
    if Instr(1, low, "xxx") > 0 then return true
    return false
end function

' Un canal está bloqueado si su grupo es adulto.
function Lv_IsLocked(ch as object) as boolean
    if ch = invalid then return false
    return Lv_IsAdultGroup(Lv_SafeStr(ch.group))
end function

' Clave estable de un canal: su URL.
function Lv_ChanKey(ch as object) as string
    if ch = invalid then return ""
    return Lv_SafeStr(ch.url)
end function

function Lv_NowSeconds() as integer
    dt = CreateObject("roDateTime")
    return dt.AsSeconds()
end function

' ---------------------------------------------------------------
' Carga de datos (M3U local, sin red para la lista)
' ---------------------------------------------------------------
sub Lv_LoadData()
    if m.loaded then return
    m.allChannels = []
    m.catCache = {}
    ' Sin lista por defecto: el TV en vivo arranca vacío.
    ' El usuario agrega sus propias listas con AGREGAR LISTA POR URL
    ' o AGREGAR USUARIO. No se carga ninguna m3u del ZIP.
    m.dataSource = "empty"
    ' Categorías = group-title en el orden en que aparecen.
    m.categories = []
    seen = {}
    for each raw in m.allChannels
        g = Lv_SafeStr(raw.group)
        if g = "" then g = "Sin grupo"
        if not seen.DoesExist(g)
            seen[g] = true
            m.categories.Push({ name: g })
        end if
    end for
    m.loaded = true
end sub

sub Lv_MergeParsed(parsed as object)
    if parsed = invalid then return
    for each raw in parsed.channels
        ch = {
            name: Lv_SafeStr(raw.n),
            url: Lv_SafeStr(raw.u),
            logo: Lv_SafeStr(raw.l),
            group: Lv_SafeStr(raw.g),
            ua: Lv_SafeStr(raw.a),
            referer: Lv_SafeStr(raw.r)
        }
        if ch.url <> "" then m.allChannels.Push(ch)
    end for
end sub

function Lv_ChannelsForCat(catName as string) as object
    key = "cat:" + catName
    if m.catCache.DoesExist(key) then return m.catCache[key]
    list = []
    ' "Todos" muestra los 148 canales juntos (antes la primera categoría
    ' era "General" con solo 14 y los demás quedaban escondidos).
    if catName = "Todos"
        for each ch in m.allChannels
            list.Push(ch)
        end for
        m.catCache[key] = list
        return list
    end if
    for each ch in m.allChannels
        g = Lv_SafeStr(ch.group)
        if g = "" then g = "Sin grupo"
        if g = catName then list.Push(ch)
    end for
    m.catCache[key] = list
    return list
end function

function Lv_FindChannelByUrl(url as string) as object
    for each ch in m.allChannels
        if Lv_SafeStr(ch.url) = url then return ch
    end for
    return invalid
end function

function Lv_CatIndexByName(catName as string) as integer
    for i = 0 to m.categories.Count() - 1
        if Lv_SafeStr(m.categories[i].name) = catName then return i
    end for
    return -1
end function

' ---------------------------------------------------------------
' Favoritos persistentes (registro nuviotv_iptv_live, clave "favs":
' JSON con las URLs en el orden en que se agregaron)
' ---------------------------------------------------------------
sub Lv_LoadFavs()
    m.favs = {}
    m.favOrder = []
    reg = Lv_Reg()
    raw = reg.Read("favs")
    if raw = invalid or raw = "" then return
    parsed = ParseJson(raw)
    if type(parsed) <> "roArray" then return
    for each url in parsed
        ch = Lv_FindChannelByUrl(Lv_SafeStr(url))
        if ch <> invalid
            m.favs[Lv_SafeStr(url)] = ch
            m.favOrder.Push(Lv_SafeStr(url))
        end if
    end for
end sub

sub Lv_SaveFavs()
    reg = Lv_Reg()
    reg.Write("favs", FormatJson(m.favOrder))
    reg.Flush()
end sub

function Lv_FavItems() as object
    list = []
    for each url in m.favOrder
        ch = m.favs[url]
        if ch <> invalid then list.Push(ch)
    end for
    return list
end function

function Lv_IsFav(ch as object) as boolean
    if ch = invalid then return false
    return m.favs.DoesExist(Lv_ChanKey(ch))
end function

' ---------------------------------------------------------------
' Último canal visto (registro, clave "lastLive")
' ---------------------------------------------------------------
function Lv_LoadLastLive() as object
    reg = Lv_Reg()
    raw = reg.Read("lastLive")
    if raw = invalid or raw = "" then return invalid
    parsed = ParseJson(raw)
    if type(parsed) <> "roAssociativeArray" then return invalid
    return parsed
end function

sub Lv_SaveLastLive()
    if m.playing = invalid then return
    if Lv_IsLocked(m.playing) then return
    reg = Lv_Reg()
    rec = { url: Lv_SafeStr(m.playing.url), name: Lv_SafeStr(m.playing.name), group: Lv_SafeStr(m.playing.group) }
    reg.Write("lastLive", FormatJson(rec))
    reg.Flush()
end sub

' Al entrar a TV en vivo: reproduce en el preview el último canal
' visto (si sigue en las listas y no es adulto); si no, el primer
' canal de la primera categoría no adulta.
sub Lv_ResumeLastLive()
    if m.categories.Count() = 0
        m.gridState = "error"
        m.items = []
        Lv_RenderBrowser()
        Lv_ShowError(L("No se pudieron cargar las listas"), L("No se encontró ningún canal en las listas M3U del canal."))
        return
    end if
    target = invalid
    rec = Lv_LoadLastLive()
    if rec <> invalid and Lv_SafeStr(rec.url) <> ""
        ch = Lv_FindChannelByUrl(Lv_SafeStr(rec.url))
        if ch <> invalid and not Lv_IsLocked(ch) then target = ch
    end if
    ' Siempre abrir en "Todos" (todos los canales de la lista). Antes saltaba a la
    ' categoría del último canal visto y solo se veían unos cuantos (p. ej. 14).
    ' El cursor se posiciona abajo en el último canal visto dentro de "Todos".
    m.catIdx = 0
    m.savedLiveCatIdx = 0
    Lv_LoadCategoryItems()
    if Lv_IsAdultGroup(Lv_SafeStr(m.categories[m.catIdx].name)) and not m.adultUnlocked
        m.gridState = "locked"
        m.gridIdx = 0
        m.rowOffset = 0
        Lv_RenderBrowser()
        return
    end if
    m.gridState = "ready"
    if target <> invalid
        for i = 0 to m.items.Count() - 1
            if Lv_SafeStr(m.items[i].url) = Lv_SafeStr(target.url) then m.gridIdx = i
        end for
    else
        m.gridIdx = 0
    end if
    m.rowOffset = 0
    m.region = "grid"
    Lv_RenderBrowser()
    if m.items.Count() > 0 then Lv_PlayChannel(m.gridIdx, false)
end sub

' Carga m.items con los canales de la categoría actual (de caché).
sub Lv_LoadCategoryItems()
    if m.catIdx < 0 or m.catIdx >= m.categories.Count()
        m.items = []
        return
    end if
    m.items = Lv_ChannelsForCat(Lv_SafeStr(m.categories[m.catIdx].name))
    if m.items.Count() = 0 then m.gridState = "empty" else m.gridState = "ready"
end sub

sub Lv_EnsureVisible()
    VISIBLE = 10
    if m.gridIdx < m.rowOffset then m.rowOffset = m.gridIdx
    if m.gridIdx > m.rowOffset + VISIBLE - 1 then m.rowOffset = m.gridIdx - VISIBLE + 1
end sub


' ---------------------------------------------------------------
' Render: pantalla principal (MakeLiveBrowser del 4K)
' ---------------------------------------------------------------
sub Lv_RenderBrowser()
    if m.browse = invalid then return
    m.browse.RemoveChildren(m.browse.GetChildren(-1, 0))
    Lv_WheelReset()
    if m.categories.Count() = 0
        ' Sin categorías: solo botones y la sección inferior (para agregar/cambiar de lista).
        Lv_RenderButtons()
        Lv_RenderListsSection()
        return
    end if
    if m.catIdx < 0 then m.catIdx = 0
    if m.catIdx > m.categories.Count() - 1 then m.catIdx = m.categories.Count() - 1
    if m.gridIdx < 0 then m.gridIdx = 0
    if m.items.Count() > 0 and m.gridIdx > m.items.Count() - 1 then m.gridIdx = m.items.Count() - 1

    ' --- Preview [80,82] (más grande: 1280x720, ocupa más a los lados) ---
    preview = m.browse.CreateChild("Group")
    m.previewGroupNode = preview
    preview.translation = [80, 82]
    previewFocus = preview.CreateChild("Rectangle")
    previewFocus.translation = [-6, -6]
    previewFocus.width = 1292
    previewFocus.height = 732
    if m.region = "preview" then previewFocus.color = m.accent else previewFocus.color = "0x1A221AFF"
    frame = preview.CreateChild("Rectangle")
    frame.width = 1280
    frame.height = 720
    frame.color = "0x07080CB3"
    m.previewArtNode = invalid
    if m.gridState <> "locked" and m.items.Count() > 0 and m.gridIdx >= 0 and m.gridIdx < m.items.Count()
        it = m.items[m.gridIdx]
        art = preview.CreateChild("Poster")
        m.previewArtNode = art
        art.translation = [390, 190]
        art.width = 500
        art.height = 340
        art.loadDisplayMode = "scaleToFit"
        logo = Lv_SafeStr(it.logo)
        if logo <> "" then art.uri = logo else art.uri = "pkg:/images/logo_mark.png"
    end if
    ' --- Lista de canales [1520,128] (recorrida a su máximo, ocupa todo el espacio azul) ---
    listBg = m.browse.CreateChild("Rectangle")
    listBg.translation = [1500, 110]
    listBg.width = 428
    listBg.height = 900
    listBg.color = "0x00000000"
    list = m.browse.CreateChild("Group")
    m.listGroupNode = list
    m.listRows = invalid
    m.listSig = Lv_ListSig()
    list.translation = [1520, 128]
    title = list.CreateChild("Label")
    if m.liveFavsOnly
        title.text = "FAVORITOS  •  " + m.items.Count().ToStr() + " CANALES"
    else if m.searchTerm <> ""
        title.text = "Buscar canal: " + m.searchTerm + " (" + m.items.Count().ToStr() + ")"
    else
        catName = Lv_SafeStr(m.categories[m.catIdx].name)
        title.text = UCase(catName) + "  •  " + m.items.Count().ToStr() + " CANALES"
    end if
    title.font = Lv_Font(22, true)
    title.color = "0xFFFFFFFF"
    title.width = 378
    title.height = 38
    ' Instrucción en azul arriba de la lista de canales.
    hint = list.CreateChild("Label")
    hint.text = "DA DOS OK PARA ABRIR EL CANAL EN PANTALLA COMPLETA"
    hint.font = Lv_Font(22, true)
    hint.color = "0x3B9CFFFF"
    hint.translation = [0, -92]
    hint.width = 380
    hint.height = 84
    hint.wrap = true
    hint.maxLines = 3
    hint.horizAlign = "left"
    hint.vertAlign = "bottom"

    if m.gridState = "locked"
        lockTitle = list.CreateChild("Label")
        lockTitle.text = "Contenido +18"
        lockTitle.font = Lv_Font(30, true)
        lockTitle.color = "0xFFFFFFFF"
        lockTitle.translation = [0, 120]
        lockTitle.width = 380
        lockTitle.height = 44
        lockMsg = list.CreateChild("Label")
        lockMsg.text = "Pulsa OK para desbloquear con tu PIN."
        lockMsg.font = Lv_Font(20, false)
        lockMsg.color = "0xA9A9B8FF"
        lockMsg.translation = [0, 176]
        lockMsg.width = 380
        lockMsg.height = 80
        lockMsg.wrap = true
        lockMsg.maxLines = 2
    else if m.gridState = "empty" or m.items.Count() = 0
        emptyMsg = list.CreateChild("Label")
        emptyMsg.text = "Sin canales en esta categoría."
        emptyMsg.font = Lv_Font(22, false)
        emptyMsg.color = "0xA9A9B8FF"
        emptyMsg.translation = [0, 120]
        emptyMsg.width = 380
        emptyMsg.height = 80
        emptyMsg.wrap = true
        emptyMsg.maxLines = 2
    else
        ' Carrusel vertical: el selector (marco) queda FIJO en el centro y los
        ' canales son los que se mueven. El canal del selector se ve grande y
        ' los demás se hacen más pequeños mientras se alejan.
        ' Selector: recuadro redondeado con el fondo 100% transparente (solo contorno + halo tenue).
        if m.region = "grid" then frameColor = m.accent else frameColor = "0x4A4D5EFF"
        selHalo = list.CreateChild("Poster")
        selHalo.uri = "pkg:/images/row_ring.9.png"
        selHalo.translation = [-148, m.wCT - 22]
        selHalo.width = m.wW + 170
        selHalo.height = m.wH + 44
        selHalo.blendColor = frameColor
        if m.region = "grid" then selHalo.opacity = 0.28 else selHalo.opacity = 0.0
        Lv_WheelBuild(list)
        selRing = list.CreateChild("Poster")
        selRing.uri = "pkg:/images/row_ring.9.png"
        selRing.translation = [-140, m.wCT - 14]
        selRing.width = m.wW + 156
        selRing.height = m.wH + 28
        selRing.blendColor = frameColor
    end if

    ' --- Botones y=817: FAVORITOS | BUSCAR CANAL (sin CATEGORIAS) ---
    Lv_RenderButtons()
    ' --- Sección inferior: agregar listas + carrusel de listas ---
    Lv_RenderListsSection()
end sub

' Firma del contenido de la lista: categoría, nº de canales,
' favoritos/búsqueda/estado y la URL del primer canal (para que un cambio
' de contenido sin render no deje filas viejas). El canal enfocado NO
' forma parte de la firma: moverse entre canales solo anima la rueda.
function Lv_ListSig() as string
    firstUrl = ""
    if m.items.Count() > 0
        firstUrl = Lv_SafeStr(m.items[0].url)
    end if
    favs = ""
    if m.liveFavsOnly then favs = "F"
    return m.catIdx.ToStr() + "|" + m.items.Count().ToStr() + "|" + favs + "|" + m.searchTerm + "|" + m.gridState + "|" + firstUrl
end function

' Actualiza solo el foco / desplazamiento (al mover arriba/abajo) sin
' recrear toda la pantalla: la rueda anima los canales hacia su nuevo
' lugar. Si cambió la categoría o los canales, se hace el render completo.
' No toca el Video, así que no se reinicia el stream.
sub Lv_UpdateFocusOnly()
    if m.wheel = invalid or m.listGroupNode = invalid
        Lv_RenderBrowser()
        return
    end if
    if Lv_ListSig() <> m.listSig
        Lv_RenderBrowser()
        return
    end if
    if m.items.Count() = 0
        Lv_RenderBrowser()
        return
    end if
    delta = Abs(m.gridIdx - m.wheel.lastIdx)
    Lv_WheelRetarget(delta = 1)
    ' Preview: solo cambiar la imagen (no recrear el Poster).
    if m.previewArtNode <> invalid and m.gridIdx >= 0 and m.gridIdx < m.items.Count()
        logo = Lv_SafeStr(m.items[m.gridIdx].logo)
        if logo <> "" then m.previewArtNode.uri = logo else m.previewArtNode.uri = "pkg:/images/logo_mark.png"
    end if
end sub

' ---------------------------------------------------------------
' Rueda de canales (lista lateral): selector fijo + animación
' ---------------------------------------------------------------
' Posiciones por distancia al selector (d = -6..6): el canal del selector
' (d=0) mide 120 de alto; los demás se achican (1.0 / .72 / .56 / .46 /
' .40 / .38). Los de d=+-6 quedan invisibles (entran/salen con fundido).
sub Lv_WheelInit()
    m.wH = 120
    m.wW = 380
    m.wGap = 6
    m.wPad = 16
    m.wCT = 404
    ' Recorrido del logo hacia la izquierda dentro del selector. El marco empieza
    ' 140 px a la izquierda de la fila, así que 112 deja ~40 px de margen (sin pegarlo
    ' al borde). Más número = más a la izquierda; menos = más cerca del centro.
    m.wShift = 112
    scales = [1.0, 0.76, 0.60, 0.49, 0.42, 0.38, 0.36]
    fade = [1.0, 0.92, 0.78, 0.62, 0.46, 0.30, 0.0]
    arc = [0, 8, 18, 30, 44, 58, 72]
    tbl = []
    for d = -6 to 6
        a = Abs(d)
        sc = scales[a]
        if d = 0
            y = m.wCT
        else if d > 0
            y = m.wCT + m.wH + m.wGap + m.wPad
            for k = 1 to d - 1
                y = y + m.wH * scales[k] + m.wGap
            end for
        else
            y = m.wCT - m.wGap - m.wPad - m.wH * sc
            for k = 1 to a - 1
                y = y - (m.wH * scales[k] + m.wGap)
            end for
        end if
        op = fade[a]
        ' Curva: los canales lejanos se corren un poco a la derecha (efecto de rueda).
        tbl.Push({ x: (m.wW - m.wW * sc) / 2 + arc[a], y: y, s: sc, o: op })
    end for
    m.wPos = tbl
end sub

function Lv_WheelPos(d as integer) as object
    if d < -6 then d = -6
    if d > 6 then d = 6
    return m.wPos[d + 6]
end function

sub Lv_WheelReset()
    if m.wheelTimer <> invalid then m.wheelTimer.control = "stop"
    m.wheel = invalid
end sub

sub Lv_WheelBuild(list as object)
    m.wheel = { rows: {}, lastIdx: m.gridIdx, p: 1.0, stp: 0.25 }
    n = m.items.Count()
    for d = -6 to 6
        idx = m.gridIdx + d
        if idx >= 0 and idx < n
            r = Lv_WheelMakeRow(list, idx)
            Lv_WheelPlace(r, Lv_WheelPos(d))
            m.wheel.rows[idx.ToStr()] = r
            Lv_WheelStyle(r)
        end if
    end for
end sub

' Nombre para la fila de la rueda: si termina en una calidad entre paréntesis
' ("(1080p)", "(720p)", "(4K)"...) la pasa a su propia línea, para que el nombre
' no se parta a la mitad ni se corte con "...".
function Lv_RowName(name as string) as string
    nm = Str_Glyphs(name).Trim()
    n = Len(nm)
    if n < 4 then return nm
    if Right(nm, 1) <> ")" then return nm
    p = 0
    for i = n to 1 step -1
        if Mid(nm, i, 1) = "(" then
            p = i
            exit for
        end if
    end for
    if p <= 1 then return nm
    if n - p > 8 then return nm
    hasDigit = false
    for k = p + 1 to n - 1
        c = Asc(Mid(nm, k, 1))
        if c >= 48 and c <= 57 then hasDigit = true
    end for
    if not hasDigit then return nm
    head = Left(nm, p - 1).Trim()
    if head = "" then return nm
    return head + Chr(10) + Mid(nm, p)
end function

' Crea una fila (se diseña en tamaño "grande"; el escalado la achica).
function Lv_WheelMakeRow(list as object, idx as integer) as object
    channel = m.items[idx]
    node = list.CreateChild("Group")
    ' sx: borde izquierdo de la fila (negativo = recorrida hacia la izquierda).
    ' La fila ocupa de sx a 380; el logo y el nombre se acomodan dentro de ese espacio.
    sx = 0 - m.wShift
    bg = node.CreateChild("Poster")
    bg.uri = "pkg:/images/row.9.png"
    bg.translation = [sx, 0]
    bg.width = m.wW - sx
    bg.height = m.wH
    bg.blendColor = "0x1C1E29FF"
    bg.opacity = 0.0
    bar = node.CreateChild("Rectangle")
    bar.translation = [sx, 0]
    bar.width = 6
    bar.height = m.wH
    tile = node.CreateChild("Poster")
    tile.uri = "pkg:/images/row.9.png"
    tile.width = 104
    tile.height = 100
    tile.translation = [sx + 12, 10]
    tile.blendColor = "0x2A2D3DFF"
    tile.opacity = 0.9
    logo = node.CreateChild("Poster")
    logoUri = Lv_SafeStr(channel.logo)
    if logoUri <> "" then logo.uri = logoUri else logo.uri = "pkg:/images/logo_mark.png"
    logo.width = 86
    logo.height = 80
    logo.translation = [sx + 21, 20]
    logo.loadDisplayMode = "scaleToFit"
    ' Nombre: empieza 14 px después del recuadro del logo y llega hasta antes de la
    ' estrella (x=326), así cabe completo. La calidad "(1080p)" baja a su propia línea.
    nm = Lv_RowName(Lv_SafeStr(channel.name))
    textX = sx + 130
    textW = 326 - textX
    sh = node.CreateChild("Label")
    sh.text = nm
    sh.color = "0x000000CC"
    sh.translation = [textX + 2, 2]
    sh.width = textW
    sh.height = m.wH
    sh.horizAlign = "left"
    sh.vertAlign = "center"
    sh.wrap = true
    sh.maxLines = 3
    sh.ellipsisText = "..."
    label = node.CreateChild("Label")
    label.text = nm
    label.color = "0xFFFFFFFF"
    label.translation = [textX, 0]
    label.width = textW
    label.height = m.wH
    label.horizAlign = "left"
    label.vertAlign = "center"
    label.wrap = true
    label.maxLines = 3
    label.ellipsisText = "..."
    return { idx: idx, node: node, bg: bg, bar: bar, label: label, sh: sh, stars: [], styled: false, foc: false, sig: "", cx: 0.0, cy: 0.0, cs: 1.0, co: 1.0, x0: 0.0, y0: 0.0, s0: 1.0, o0: 1.0, x1: 0.0, y1: 0.0, s1: 1.0, o1: 1.0 }
end function

' Coloca la fila de golpe en una posición (sin animar).
sub Lv_WheelPlace(r as object, wpos as object)
    r.cx = wpos.x
    r.cy = wpos.y
    r.cs = wpos.s
    r.co = wpos.o
    r.x0 = wpos.x
    r.y0 = wpos.y
    r.s0 = wpos.s
    r.o0 = wpos.o
    r.x1 = wpos.x
    r.y1 = wpos.y
    r.s1 = wpos.s
    r.o1 = wpos.o
    r.node.translation = [wpos.x, wpos.y]
    r.node.scale = [wpos.s, wpos.s]
    r.node.opacity = wpos.o
end sub

' Colores, fuente y estrella de una fila según el foco actual.
sub Lv_WheelStyle(r as object)
    i = r.idx
    if i < 0 or i >= m.items.Count() then return
    rowFocused = (m.region = "grid") and (i = m.gridIdx)
    if not r.styled or r.foc <> rowFocused
        if rowFocused then r.bg.opacity = 0.0 else r.bg.opacity = 0.55
        r.bar.color = "0x00000000"
        if rowFocused then r.label.color = "0xFFFFFFFF" else r.label.color = "0xD3D6E4FF"
        r.label.font = Lv_Font(32, rowFocused)
        r.sh.font = Lv_Font(32, rowFocused)
        r.foc = rowFocused
    end if
    starFocused = m.liveFavFocus and (i = m.gridIdx)
    starArmed = m.liveFavArm and (i = m.gridIdx)
    isFav = Lv_IsFav(m.items[i])
    sig = ""
    if isFav then sig = sig + "F"
    if starFocused then sig = sig + "S"
    if starArmed then sig = sig + "A"
    if rowFocused then sig = sig + "R"
    if m.liveFavJustRemoved then sig = sig + "J"
    if not r.styled or sig <> r.sig
        for each st in r.stars
            if st <> invalid then r.node.RemoveChild(st)
        end for
        r.stars = Lv_RenderStar(r.node, 338, 37, isFav, starFocused, starArmed, rowFocused, m.liveFavJustRemoved, false)
        r.sig = sig
    end if
    r.styled = true
end sub

' Reacomoda la rueda al canal enfocado actual. animate=true: las filas
' se deslizan (y cambian de tamaño) desde donde están hasta su lugar.
sub Lv_WheelRetarget(animate as boolean)
    w = m.wheel
    list = m.listGroupNode
    if w = invalid or list = invalid then return
    n = m.items.Count()
    drop = []
    for each k in w.rows
        if Abs(w.rows[k].idx - m.gridIdx) > 6 then drop.Push(k)
    end for
    for each k in drop
        list.RemoveChild(w.rows[k].node)
        w.rows.Delete(k)
    end for
    for d = -6 to 6
        idx = m.gridIdx + d
        if idx >= 0 and idx < n
            key = idx.ToStr()
            wpos = Lv_WheelPos(d)
            if w.rows.DoesExist(key)
                r = w.rows[key]
                r.x0 = r.cx
                r.y0 = r.cy
                r.s0 = r.cs
                r.o0 = r.co
                r.x1 = wpos.x
                r.y1 = wpos.y
                r.s1 = wpos.s
                r.o1 = wpos.o
            else
                r = Lv_WheelMakeRow(list, idx)
                Lv_WheelPlace(r, wpos)
                w.rows[key] = r
            end if
            Lv_WheelStyle(r)
        end if
    end for
    w.lastIdx = m.gridIdx
    if animate and m.wheelTimer <> invalid
        w.p = 0.0
        if m.holdRepeat then w.stp = 0.5 else w.stp = 0.2
        m.wheelTimer.control = "stop"
        m.wheelTimer.control = "start"
    else
        w.p = 1.0
        Lv_WheelApply(1.0)
        if m.wheelTimer <> invalid then m.wheelTimer.control = "stop"
    end if
end sub

' Aplica el avance e (0..1) de la animación a todas las filas.
sub Lv_WheelApply(e as float)
    w = m.wheel
    if w = invalid then return
    for each k in w.rows
        r = w.rows[k]
        r.cx = r.x0 + (r.x1 - r.x0) * e
        r.cy = r.y0 + (r.y1 - r.y0) * e
        r.cs = r.s0 + (r.s1 - r.s0) * e
        r.co = r.o0 + (r.o1 - r.o0) * e
        if r.co > 1.0 then r.co = 1.0
        if r.co < 0.0 then r.co = 0.0
        r.node.translation = [r.cx, r.cy]
        r.node.scale = [r.cs, r.cs]
        r.node.opacity = r.co
    end for
end sub

sub Lv_OnWheelTick()
    w = m.wheel
    if w = invalid
        if m.wheelTimer <> invalid then m.wheelTimer.control = "stop"
        return
    end if
    w.p = w.p + w.stp
    if w.p >= 1.0
        w.p = 1.0
        Lv_WheelApply(1.0)
        m.wheelTimer.control = "stop"
        return
    end if
    ' Curva "ease-out" con un pequeño rebote al llegar.
    t = w.p - 1.0
    Lv_WheelApply(1.0 + 2.0 * t * t * t + 1.0 * t * t)
end sub

' Estrella ★: transparente por defecto; contorno aqua (38) + interior
' acento (26) al enfocar la fila; aqua sólida chica (30) al armar
' (primer derecha); aqua sólida grande (36) al enfocar (segundo
' derecha); dorada si es favorito. Nunca blanca.
function Lv_RenderStar(parent as object, x as integer, y as integer, isFav as boolean, starFocused as boolean, starArmed as boolean, rowFocused as boolean, justRemoved as boolean, inPanel as boolean) as object
    nodes = []
    if isFav
        sz = 30
        if starFocused then sz = 36
        nodes.Push(Lv_StarLabel(parent, x, y, sz, "0xFFD700FF"))
    else if starFocused
        nodes.Push(Lv_StarLabel(parent, x, y, 36, "0x9BF00BFF"))
    else if starArmed
        nodes.Push(Lv_StarLabel(parent, x, y, 30, "0x9BF00BFF"))
    else if rowFocused and not justRemoved
        nodes.Push(Lv_StarLabel(parent, x, y, 38, "0x9BF00BFF"))
        nodes.Push(Lv_StarLabel(parent, x, y, 26, m.accent))
    else if not inPanel
        nodes.Push(Lv_StarLabel(parent, x, y, 30, "0x00000000"))
    end if
    return nodes
end function

function Lv_StarLabel(parent as object, x as integer, y as integer, size as integer, color as string) as object
    star = parent.CreateChild("Label")
    star.text = "★"
    star.font = Lv_Font(size, true)
    star.color = color
    star.translation = [x, y]
    star.width = 44
    star.height = 46
    star.horizAlign = "center"
    star.vertAlign = "center"
    return star
end function

sub Lv_BorderRects(parent as object, x as integer, y as integer, w as integer, h as integer, color as string)
    top = parent.CreateChild("Rectangle")
    top.translation = [x - 3, y - 3]
    top.width = w + 6
    top.height = 3
    top.color = color
    bottom = parent.CreateChild("Rectangle")
    bottom.translation = [x - 3, y + h]
    bottom.width = w + 6
    bottom.height = 3
    bottom.color = color
    left = parent.CreateChild("Rectangle")
    left.translation = [x - 3, y]
    left.width = 3
    left.height = h
    left.color = color
    right = parent.CreateChild("Rectangle")
    right.translation = [x + w, y]
    right.width = 3
    right.height = h
    right.color = color
end sub

' Caja de esquinas redondeadas: relleno (row.9.png, opcional) + contorno
' (row_ring.9.png). fillColor "" o fillOpacity 0 = sin relleno.
function Lv_RoundBox(parent as object, x as integer, y as integer, w as integer, h as integer, fillColor as string, fillOpacity as float, ringColor as string) as object
    g = parent.CreateChild("Group")
    g.translation = [x, y]
    if fillColor <> "" and fillOpacity > 0
        fill = g.CreateChild("Poster")
        fill.uri = "pkg:/images/row.9.png"
        fill.width = w
        fill.height = h
        fill.blendColor = fillColor
        fill.opacity = fillOpacity
    end if
    ring = g.CreateChild("Poster")
    ring.uri = "pkg:/images/row_ring.9.png"
    ring.width = w
    ring.height = h
    ring.blendColor = ringColor
    return g
end function

' Texto grande centrado dentro de un botón. blink=true: parpadea (opacidad 1.0 / 0.2).
function Lv_BtnLabel(parent as object, text as string, w as integer, h as integer, color as string, blink as boolean) as object
    lbl = parent.CreateChild("Label")
    lbl.text = text
    lbl.font = Lv_Font(30, true)
    lbl.color = color
    lbl.translation = [0, 0]
    lbl.width = w
    lbl.height = h
    lbl.horizAlign = "center"
    lbl.vertAlign = "center"
    if blink
        if m.listBlinkDim then lbl.opacity = 0.2 else lbl.opacity = 1.0
        m.btnBlink.Push(lbl)
    end if
    return lbl
end function

sub Lv_RenderButtons()
    ' Dos botones de esquinas redondeadas, del mismo largo que AGREGAR LISTA POR URL
    ' y AGREGAR USUARIO (632 cada uno, del video x=80 al final x=1360).
    ' Sin parpadeo: FAVORITOS (estrella amarilla) y BUSCAR CANAL (verde) fijos.
    btnX0 = 80
    btnW = 632
    btnH = 56
    btnY = 817
    m.panelW = btnW
    m.btnBlink = []
    catsbar = (m.region = "catsbar")
    ' FAVORITOS [80,817]
    if catsbar and m.catBtnIdx = 0
        btn2 = Lv_RoundBox(m.browse, btnX0, btnY, btnW, btnH, m.accent, 0.7, m.accent)
    else if m.liveFavsOnly
        btn2 = Lv_RoundBox(m.browse, btnX0, btnY, btnW, btnH, m.accent2, 0.7, m.accent)
    else
        btn2 = Lv_RoundBox(m.browse, btnX0, btnY, btnW, btnH, "", 0.0, m.accent)
    end if
    ' Texto blanco fijo + estrellita amarilla fija (sin parpadeo).
    favTxt = "FAVORITOS"
    starW = 40
    favGap = 10
    favTxtW = Lv_TextW(favTxt, 30) + 20
    favGrpX = Int((btnW - (starW + favGap + favTxtW)) / 2)
    if favGrpX < 0 then favGrpX = 0
    favStar = btn2.CreateChild("Label")
    favStar.text = "★"
    favStar.font = Lv_Font(30, true)
    favStar.color = "0xFFD700FF"
    favStar.translation = [favGrpX, 0]
    favStar.width = starW
    favStar.height = btnH
    favStar.horizAlign = "center"
    favStar.vertAlign = "center"
    favLbl = btn2.CreateChild("Label")
    favLbl.text = favTxt
    favLbl.font = Lv_Font(30, true)
    favLbl.color = "0xFFFFFFFF"
    favLbl.translation = [favGrpX + starW + favGap, 0]
    favLbl.width = favTxtW
    favLbl.height = btnH
    favLbl.vertAlign = "center"
    ' BUSCAR CANAL [728,817]
    searchX = btnX0 + btnW + 16
    if catsbar and m.catBtnIdx = 1
        btn3 = Lv_RoundBox(m.browse, searchX, btnY, btnW, btnH, m.accent, 0.7, m.accent)
    else
        btn3 = Lv_RoundBox(m.browse, searchX, btnY, btnW, btnH, "", 0.0, m.accent)
    end if
    Lv_BtnLabel(btn3, "BUSCAR CANAL", btnW, btnH, "0x22C55EFF", false)
end sub


' ---------------------------------------------------------------
' Sección inferior: agregar listas + carrusel de listas
' (debajo de los botones, y 890-1010, x=80)
' ---------------------------------------------------------------
sub Lv_BuildPlaylists()
    ' Las 7 listas del paquete (carpeta pkg:/lists/) van PRIMERO, en el orden
    ' 1-7. Después, las listas que el usuario agregue por URL o usuario.
    ' Las listas viejas por defecto (MEXICO remoto, latino, builtin-mx) no se muestran.
    lists = []
    bundledIds = {}
    for each b in Lv_BundledLists()
        bundledIds[b.id] = true
        item = { id: b.id, name: b.name, url: b.url }
        item.count = Lv_PlaylistCount(item)
        lists.Push(item)
    end for
    for each e in Iptv_Lists()
        id = Lv_SafeStr(e.id)
        isOldDefault = (Left(id, 4) = "lst-" or id = "m3u-mexico" or id = "m3u-mexico-latam" or id = "m3u-otros-mexico" or id = "latino" or id = "builtin-mx")
        if id <> "" and not bundledIds.DoesExist(id) and not isOldDefault and Lv_SafeStr(e.url) <> ""
            item = { id: id, name: Lv_SafeStr(e.name), url: Lv_SafeStr(e.url) }
            if e.type <> invalid then item.type = Lv_SafeStr(e.type)
            item.count = Lv_PlaylistCount(item)
            lists.Push(item)
        end if
    end for
    m.playlists = lists
end sub

' Las 7 listas M3U incluidas en el paquete. Cada una tiene su propio id
' (distinto de los ids viejos) para no reutilizar cachés de listas anteriores.
function Lv_BundledLists() as object
    ' Nova TV Premium: solo canales gratuitos y legales (Pluto TV, Tubi, Xumo, Vizio y TV abierta oficial).
    return [
        { id: "nova-0-mis-canales", name: "Mis canales", url: "pkg:/lists/0_mis_canales.m3u" },
        { id: "nova-1-mexico-v2", name: "México", url: "pkg:/lists/1_mexico_premium.m3u" },
        { id: "nova-7-pluto-tv", name: "Pluto TV", url: "pkg:/lists/7_pluto_tv.m3u" },
        { id: "nova-4-caricaturas", name: "Caricaturas", url: "pkg:/lists/4_caricaturas.m3u" },
        { id: "nova-3-peliculas-series", name: "Películas y Series", url: "pkg:/lists/3_peliculas_series.m3u" },
        { id: "nova-2-deportes", name: "Deportes", url: "pkg:/lists/2_deportes.m3u" },
        { id: "nova-5-musica", name: "Música", url: "pkg:/lists/5_musica.m3u" },
        { id: "nova-6-cocina-hogar", name: "Cocina y Hogar", url: "pkg:/lists/6_cocina_hogar.m3u" },
        { id: "nova-8-latinoamerica", name: "Latinoamérica", url: "pkg:/lists/8_latinoamerica.m3u" },
        { id: "nova-9-espana", name: "España", url: "pkg:/lists/9_espana.m3u" },
        { id: "nova-10-noticias", name: "Noticias", url: "pkg:/lists/10_noticias.m3u" },
        { id: "nova-11-peliculas-ingles", name: "Películas gratis (inglés)", url: "pkg:/lists/11_peliculas_gratis_ingles.m3u" },
        { id: "nova-12-en-ingles", name: "TV en inglés", url: "pkg:/lists/12_en_ingles.m3u" }
    ]
end function

' Número de canales de una lista: primero el conteo guardado aparte
' (un archivo pequeño) para no hacer ParseJson de toda la caché en
' cada activación — con listas grandes eso congelaba la pantalla.
' Si no hay conteo guardado, se cae al parseo completo (cachés viejas).
function Lv_ListCountPath(id as string) as string
    return "cachefs:/iptv_" + id + "_count.txt"
end function

function Lv_PlaylistCount(entry as object) as dynamic
    if entry = invalid then return invalid
    cntRaw = ReadAsciiFile(Lv_ListCountPath(Lv_SafeStr(entry.id)))
    if cntRaw <> ""
        n = Val(cntRaw)
        if n > 0 then return n
    end if
    raw = ReadAsciiFile(Iptv_CachePath(Lv_SafeStr(entry.id)))
    if raw <> ""
        parsed = ParseJson(raw)
        if type(parsed) = "roAssociativeArray" and type(parsed.channels) = "roArray"
            return parsed.channels.Count()
        end if
    end if
    url = Lv_SafeStr(entry.url)
    if Left(LCase(url), 5) = "pkg:/"
        text = ReadAsciiFile(url)
        if text <> ""
            p = Iptv_Parse(text, Iptv_MaxChannels())
            if p <> invalid then return p.channels.Count()
        end if
    end if
    return invalid
end function

function Lv_PlaylistIndexById(id as string) as integer
    if m.playlists = invalid then return -1
    for i = 0 to m.playlists.Count() - 1
        if Lv_SafeStr(m.playlists[i].id) = id then return i
    end for
    return -1
end function

sub Lv_RefreshPlaylistCount(id as string, count as integer)
    if m.playlists = invalid then return
    for each e in m.playlists
        if Lv_SafeStr(e.id) = id then e.count = count
    end for
end sub

' Icono de cada lista (símbolo que parpadea en verde dentro de su renglón).
function Lv_ListGlyph(id as string) as string
    if id = "lst-0-mis-canales" then return "■"
    if id = "lst-1-mexico-premium" then return "▶"
    if id = "lst-2-deportes" then return "●"
    if id = "lst-3-peliculas-series" then return "◆"
    if id = "lst-4-caricaturas" then return "★"
    if id = "lst-5-musica" then return "♪"
    if id = "lst-6-cocina-hogar" then return "▲"
    if id = "lst-7-pluto-tv" then return "○"
    return "▶"
end function

' Un solo renglón grueso: no hay desplazamiento, solo limitar el cursor.
sub Lv_EnsureListVisible()
    if m.playlists = invalid then return
    n = m.playlists.Count()
    if n = 0
        m.listRowOffset = 0
        return
    end if
    ' El cursor puede quedar fuera de rango si la lista guardada cambió
    ' de tamaño entre activaciones: limitarlo antes de usarlo como índice.
    if m.listCursor < 0 then m.listCursor = 0
    if m.listCursor > n - 1 then m.listCursor = n - 1
end sub

sub Lv_RenderListsSection()
    if m.playlists = invalid then Lv_BuildPlaylists()
    ' (Los botones AGREGAR LISTA POR URL / AGREGAR USUARIO se quitaron:
    '  los canales se agregan por código en pkg:/lists/0_mis_canales.m3u)
    ' --- Renglón grueso de la lista seleccionada (y=960, alto 120) ---
    Lv_RenderListCarousel()
end sub

sub Lv_RenderListCarousel()
    if m.playlists = invalid then return
    n = m.playlists.Count()
    if n = 0 then return
    if m.listCursor < 0 then m.listCursor = 0
    if m.listCursor > n - 1 then m.listCursor = n - 1
    Lv_EnsureListVisible()
    ' UN SOLO renglón grueso de esquinas redondeadas (y=960 a 1080, alto 120):
    ' muestra la lista seleccionada con su icono y su nombre grande en el centro.
    ' ARRIBA/ABAJO cambia de lista (carrusel) y OK la carga. A la derecha, dos
    ' flechas verdes parpadeantes (arriba / abajo) avisan que hay más listas.
    ROW_H = 120
    ROW_W = 1280
    entry = m.playlists[m.listCursor]
    focused = (m.region = "lists" and m.listRow = 1)
    active = (Lv_SafeStr(entry.id) = m.currentListId)
    if focused
        row = Lv_RoundBox(m.browse, 80, 960, ROW_W, ROW_H, m.accent, 0.7, m.accent)
    else if active
        row = Lv_RoundBox(m.browse, 80, 960, ROW_W, ROW_H, "0x1A221AFF", 1.0, m.accent)
    else
        row = Lv_RoundBox(m.browse, 80, 960, ROW_W, ROW_H, "0x181921FF", 1.0, m.accent)
    end if
    m.listRowIcons = []
    ' Icono + nombre centrados como un grupo en la zona libre (sin flechas ni conteo).
    name = Str_Glyphs(Lv_SafeStr(entry.name))
    nameW = Lv_TextW(name, 56) + 24
    if nameW > 800 then nameW = 800
    ICON_W = 90
    GAP = 24
    groupW = ICON_W + GAP + nameW
    groupX = Int((ROW_W - 300 - groupW) / 2)
    if groupX < 10 then groupX = 10
    ' Icono grande: símbolo de la lista, verde, parpadea (opacidad 1.0 / 0.2).
    ic = row.CreateChild("Label")
    ic.text = Lv_ListGlyph(Lv_SafeStr(entry.id))
    ic.font = Lv_Font(64, true)
    ic.color = "0x22C55EFF"
    if m.listBlinkDim then ic.opacity = 0.2 else ic.opacity = 1.0
    ic.translation = [groupX, 0]
    ic.width = ICON_W
    ic.height = ROW_H
    ic.horizAlign = "center"
    ic.vertAlign = "center"
    m.listRowIcons.Push(ic)
    ' Nombre MÁS GRANDE en el centro del renglón.
    nm = row.CreateChild("Label")
    nm.text = name
    nm.font = Lv_Font(56, true)
    if active and not focused
        nm.color = m.accent
    else
        nm.color = "0xFFFFFFFF"
    end if
    nm.translation = [groupX + ICON_W + GAP, 0]
    nm.width = nameW
    nm.height = ROW_H
    nm.vertAlign = "center"
    nm.ellipsisText = "..."
    ' Nº de canales a la derecha (antes de las flechas).
    if entry.count <> invalid
        ct = row.CreateChild("Label")
        ct.text = Lv_SafeStr(entry.count) + " canales"
        ct.font = Lv_Font(26, false)
        ct.color = "0x9A9AAAFF"
        ct.translation = [ROW_W - 300, 0]
        ct.width = 200
        ct.height = ROW_H
        ct.horizAlign = "right"
        ct.vertAlign = "center"
    end if
    ' Flechas verdes FIJAS (sin parpadeo) del lado derecho, como imagen PNG:
    ' arriba / abajo avisan que hay más listas.
    if n > 1
        up = row.CreateChild("Poster")
        up.uri = "pkg:/images/arrow_up_g.png"
        up.blendColor = "0x22C55EFF"
        up.translation = [ROW_W - 84, 6]
        up.width = 56
        up.height = 52
        up.loadDisplayMode = "scaleToFit"
        dn = row.CreateChild("Poster")
        dn.uri = "pkg:/images/arrow_down_g.png"
        dn.blendColor = "0x22C55EFF"
        dn.translation = [ROW_W - 84, 62]
        dn.width = 56
        dn.height = 52
        dn.loadDisplayMode = "scaleToFit"
    end if
end sub

' ---------------------------------------------------------------
' Cargar una lista (REEMPLAZA los canales, nunca suma)
' ---------------------------------------------------------------
sub Lv_LoadPlaylist(entry as object)
    if entry = invalid then return
    m.errorBox.visible = false
    ' 1. Caché (las listas del paquete pkg:/ no la usan: se leen siempre del archivo)
    raw = ""
    if Left(LCase(Lv_SafeStr(entry.url)), 5) <> "pkg:/" then raw = ReadAsciiFile(Iptv_CachePath(Lv_SafeStr(entry.id)))
    if raw <> ""
        parsed = ParseJson(raw)
        if type(parsed) = "roAssociativeArray" and type(parsed.channels) = "roArray" and parsed.channels.Count() > 0
            Lv_ApplyPlaylistChannels(parsed.channels, entry)
            return
        end if
    end if
    url = Lv_SafeStr(entry.url)
    ' 2. Archivo local pkg:/
    if Left(LCase(url), 5) = "pkg:/"
        text = ReadAsciiFile(url)
        if text <> ""
            p = Iptv_Parse(text, Iptv_MaxChannels())
            if p <> invalid and p.channels.Count() > 0
                channels = []
                for each rawCh in p.channels
                    channels.Push({ name: Lv_SafeStr(rawCh.n), url: Lv_SafeStr(rawCh.u), logo: Lv_SafeStr(rawCh.l), group: Lv_SafeStr(rawCh.g), ua: Lv_SafeStr(rawCh.a), referer: Lv_SafeStr(rawCh.r) })
                end for
                Lv_SaveListCache(entry, channels)
                Lv_ApplyPlaylistChannels(channels, entry)
                return
            end if
        end if
        Lv_ShowError("No se pudo cargar la lista", "No se encontró ningún canal en " + Lv_SafeStr(entry.name) + ".")
        return
    end if
    ' 3. URL remota: descargar con M3uTask (asíncrono)
    m.pendingListEntry = entry
    Lv_StartListFetch(url, "load")
end sub

' Ya no hay lista por defecto (la m3u del ZIP se quitó).
' Esta función queda sin efecto: ATRÁS desde el carrusel
' simplemente vuelve a los botones.
sub Lv_RestoreDefaultList()
    return
end sub

sub Lv_ApplyPlaylistChannels(channels as object, entry as object)
    if channels = invalid or type(channels) <> "roArray" then return
    m.allChannels = channels
    m.catCache = {}
    m.categories = []
    ' "Todos" va primero: muestra los 148 canales juntos al abrir la lista.
    m.categories.Push({ name: "Todos" })
    seen = {}
    seen["Todos"] = true
    for each ch in m.allChannels
        g = Lv_SafeStr(ch.group)
        if g = "" then g = "Sin grupo"
        if not seen.DoesExist(g)
            seen[g] = true
            m.categories.Push({ name: g })
        end if
    end for
    m.catIdx = 0
    m.gridIdx = 0
    m.rowOffset = 0
    m.liveCatCursor = 0
    m.savedLiveCatIdx = 0
    m.searchTerm = ""
    m.liveAllItems = invalid
    m.liveFavsOnly = false
    m.liveFavFocus = false
    m.liveFavArm = false
    m.liveFavJustRemoved = false
    m.currentListId = Lv_SafeStr(entry.id)
    m.dataSource = "list:" + Lv_SafeStr(entry.id)
    Lv_StopVideo()
    Lv_LoadCategoryItems()
    if m.categories.Count() > 0 and Lv_IsAdultGroup(Lv_SafeStr(m.categories[0].name)) and not m.adultUnlocked
        m.gridState = "locked"
    end if
    m.region = "grid"
    Lv_RenderBrowser()
    ' Si la lista se eligió con OK en el botón de listas, reproducir solo el primer canal.
    if m.autoPlayAfterLoad = true
        m.autoPlayAfterLoad = false
        if m.gridState <> "locked" and m.items.Count() > 0 then Lv_PlayChannel(0, false)
    end if
end sub

sub Lv_SaveListCache(entry as object, channels as object)
    if entry = invalid or channels = invalid then return
    groups = []
    idx = {}
    for each ch in channels
        g = Lv_SafeStr(ch.group)
        if g = "" then g = "Sin grupo"
        if not idx.DoesExist(g)
            idx[g] = groups.Count()
            groups.Push({ name: g, count: 0 })
        end if
        groups[idx[g]].count = groups[idx[g]].count + 1
    end for
    WriteAsciiFile(Iptv_CachePath(Lv_SafeStr(entry.id)), FormatJson({ channels: channels, groups: groups }))
    ' Conteo aparte (archivo pequeño) para que Lv_PlaylistCount no tenga
    ' que parsear toda la caché en cada activación.
    WriteAsciiFile(Lv_ListCountPath(Lv_SafeStr(entry.id)), channels.Count().ToStr())
end sub

' Canales de M3uTask ({name,url,logo,group,ua,referer,...}) al formato interno.
function Lv_NormalizeTaskChannels(raw as object) as object
    out = []
    if raw = invalid or type(raw) <> "roArray" then return out
    for each c in raw
        if c <> invalid
            ch = {
                name: Lv_SafeStr(c.name),
                url: Lv_SafeStr(c.url),
                logo: Lv_SafeStr(c.logo),
                group: Lv_SafeStr(c.group),
                ua: Lv_SafeStr(c.ua),
                referer: Lv_SafeStr(c.referer)
            }
            if ch.name = "" then ch.name = Iptv_NameFromUrl(ch.url)
            if ch.url <> "" then out.Push(ch)
        end if
    end for
    return out
end function

' ---------------------------------------------------------------
' Descarga de listas con M3uTask (como M3uScreen)
' ---------------------------------------------------------------
sub Lv_StartListFetch(url as string, mode as string)
    Lv_CancelListFetch()
    m.listTaskMode = mode
    m.listTaskDone = false
    task = CreateObject("roSGNode", "M3uTask")
    if task = invalid
        Lv_ShowError("No se pudo cargar la lista", "No se pudo iniciar la descarga.")
        return
    end if
    m.listTask = task
    task.ObserveField("channels", "Lv_OnListTaskChannels")
    task.ObserveField("error", "Lv_OnListTaskError")
    task.ObserveField("status", "Lv_OnListTaskStatus")
    task.ObserveField("state", "Lv_OnListTaskState")
    task.url = url
    task.control = "RUN"
    m.loadText.text = L("Descargando lista...")
    m.loading.visible = true
    m.errorBox.visible = false
end sub

sub Lv_CancelListFetch()
    if m.listStopTimer <> invalid then m.listStopTimer.control = "stop"
    if m.listTask <> invalid
        m.listTask.UnobserveField("channels")
        m.listTask.UnobserveField("error")
        m.listTask.UnobserveField("status")
        m.listTask.UnobserveField("state")
        m.listTask.control = "STOP"
        m.listTask = invalid
    end if
    m.listTaskMode = ""
    m.listTaskDone = false
end sub

sub Lv_ClearPendingAdd()
    m.pendingAddUrl = ""
    m.pendingAddName = ""
    m.pendingAddType = ""
    m.pendingListEntry = invalid
end sub

sub Lv_OnListTaskStatus(event as object)
    if m.listTask = invalid then return
    text = Lv_SafeStr(event.GetData())
    if text <> "" then m.loadText.text = text
end sub

sub Lv_OnListTaskState(event as object)
    if m.listTask = invalid then return
    if Lv_SafeStr(event.GetData()) = "stop" and not m.listTaskDone
        ' La tarea terminó. Si ya dejó canales o error en sus campos,
        ' procesarlos directamente (el observador a veces no dispara
        ' antes que el cambio de estado); solo si no hay nada se
        ' espera 1.5 s y se reporta la lectura inesperada.
        task = m.listTask
        if task <> invalid
            chs = task.channels
            if chs <> invalid and type(chs) = "roArray" and chs.Count() > 0
                Lv_HandleTaskChannels(chs)
                return
            end if
            err = Lv_SafeStr(task.error)
            if err <> ""
                Lv_HandleTaskError(err)
                return
            end if
        end if
        if m.listStopTimer <> invalid
            m.listStopTimer.control = "stop"
            m.listStopTimer.control = "start"
        end if
    end if
end sub

sub Lv_OnListStopTimer()
    if m.listTask = invalid then return
    if m.listTaskDone then return
    Lv_CancelListFetch()
    m.loading.visible = false
    Lv_ClearPendingAdd()
    Lv_ShowError("No se pudo cargar la lista", "La lectura terminó de forma inesperada. Revisa que el enlace sea una lista M3U/M3U8 válida.")
end sub

sub Lv_OnListTaskError(event as object)
    if m.listTask = invalid then return
    message = Lv_SafeStr(event.GetData())
    if message = "" then return
    Lv_HandleTaskError(message)
end sub

sub Lv_HandleTaskError(message as string)
    m.listTaskDone = true
    Lv_CancelListFetch()
    m.loading.visible = false
    Lv_ClearPendingAdd()
    Lv_ShowError("No se pudo cargar la lista", message)
end sub

sub Lv_OnListTaskChannels(event as object)
    if m.listTask = invalid then return
    raw = event.GetData()
    Lv_HandleTaskChannels(raw)
end sub

sub Lv_HandleTaskChannels(raw as object)
    if m.listTask = invalid then return
    m.listTaskDone = true
    mode = m.listTaskMode
    pendingEntry = m.pendingListEntry
    pendingUrl = m.pendingAddUrl
    pendingName = m.pendingAddName
    pendingType = m.pendingAddType
    Lv_CancelListFetch()
    m.loading.visible = false
    channels = Lv_NormalizeTaskChannels(raw)
    if channels.Count() = 0
        Lv_ClearPendingAdd()
        Lv_ShowError("No se pudo cargar la lista", "La respuesta no contiene canales M3U ni un manifiesto HLS reproducible. Comprueba que el enlace sea público y directo.")
        return
    end if
    if mode = "add"
        Lv_FinishAddList(pendingUrl, pendingName, pendingType, channels)
    else if mode = "load"
        if pendingEntry = invalid then return
        Lv_SaveListCache(pendingEntry, channels)
        Lv_RefreshPlaylistCount(pendingEntry.id, channels.Count())
        Lv_ApplyPlaylistChannels(channels, pendingEntry)
        Lv_ClearPendingAdd()
    end if
end sub

sub Lv_FinishAddList(url as string, listName as string, listType as string, channels as object)
    if url = "" or listName = "" then return
    entry = Iptv_AddList(listName, url)
    if entry = invalid
        existing = invalid
        for each e in Iptv_Lists()
            if LCase(Lv_SafeStr(e.url)) = LCase(url) then existing = e
        end for
        if existing <> invalid
            ' Si la URL ya existía como lista por defecto, marcarla como agregada
            ' por el usuario para que aparezca en el carrusel (no duplicarla).
            exId = Lv_SafeStr(existing.id)
            if exId = "m3u-mexico" or exId = "m3u-mexico-latam" or exId = "m3u-otros-mexico" or exId = "latino"
                allLists = Iptv_Lists()
                for each e in allLists
                    if Lv_SafeStr(e.id) = exId then e.userAdded = true
                end for
                Iptv_SaveLists(allLists)
            end if
            Lv_BuildPlaylists()
            idx = Lv_PlaylistIndexById(Lv_SafeStr(existing.id))
            if idx >= 0
                m.listCursor = idx
                m.listRow = 1
                m.region = "lists"
                Lv_EnsureListVisible()
            end if
            Lv_RenderBrowser()
            Lv_Message("Lista ya agregada", "Esa lista ya estaba en el carrusel.")
        else
            Lv_ShowError("No se pudo guardar la lista", "Se llegó al límite de listas guardadas.")
        end if
        Lv_ClearPendingAdd()
        return
    end if
    if listType <> ""
        all = Iptv_Lists()
        for each e in all
            if Lv_SafeStr(e.id) = Lv_SafeStr(entry.id) then e.type = listType
        end for
        Iptv_SaveLists(all)
    end if
    Lv_SaveListCache(entry, channels)
    Lv_BuildPlaylists()
    idx = Lv_PlaylistIndexById(Lv_SafeStr(entry.id))
    if idx >= 0
        m.listCursor = idx
        m.listRow = 1
        m.region = "lists"
        Lv_EnsureListVisible()
    end if
    Lv_RenderBrowser()
    Lv_Message("Lista agregada", channels.Count().ToStr() + " canales. La lista quedó guardada; ábrela con OK.")
    Lv_ClearPendingAdd()
end sub

' ---------------------------------------------------------------
' Agregar lista por URL / usuario Xtream (reciclado de M3uScreen)
' ---------------------------------------------------------------
sub Lv_AddListByUrl()
    if m.kbDlg <> invalid then return
    text = "http://"
    if m.lastAddUrl <> "" then text = m.lastAddUrl
    Lv_ShowKeyboard("addUrl", "Agregar lista por URL", "Pega el link .m3u o .m3u8", ["Continuar", "Cancelar"], text)
end sub

sub Lv_AddUrlNext(typed as string)
    url = Lv_NormalizeAddUrl(typed)
    if url = ""
        Lv_ShowKeyboard("addUrl", "Agregar lista por URL", "URL no válida. Pega el link .m3u o .m3u8", ["Continuar", "Cancelar"], typed)
        return
    end if
    m.lastAddUrl = url
    m.pendingAddUrl = url
    m.pendingAddType = "url"
    defName = Iptv_NameFromUrl(url)
    Lv_ShowKeyboard("addName", "Nombre de la lista", "", ["Guardar", "Cancelar"], defName)
end sub

sub Lv_AddNameNext(typed as string)
    name = typed.Trim()
    if name = "" then name = Iptv_NameFromUrl(m.pendingAddUrl)
    if name = "" then name = "Lista"
    m.pendingAddName = name
    Lv_StartListFetch(m.pendingAddUrl, "add")
end sub

sub Lv_AddUserXtream()
    if m.kbDlg <> invalid then return
    Lv_ShowKeyboard("xtServer", "Servidor Xtream", "http(s)://host[:puerto][/ruta]", ["Continuar", "Cancelar"], "http://")
end sub

sub Lv_XtServerNext(typed as string)
    base = Lv_ServerBase(typed)
    if base = ""
        Lv_ShowKeyboard("xtServer", "Servidor Xtream", "Falta el servidor. Ejemplo: servidor.com:8080", ["Continuar", "Cancelar"], typed)
        return
    end if
    m.xtServer = base
    Lv_ShowKeyboard("xtUser", "Usuario", "", ["Continuar", "Cancelar"], "")
end sub

sub Lv_XtUserNext(typed as string)
    if typed.Trim() = ""
        Lv_ShowKeyboard("xtUser", "Usuario", "Falta el usuario.", ["Continuar", "Cancelar"], "")
        return
    end if
    m.xtUser = typed.Trim()
    Lv_ShowKeyboard("xtPass", "Contraseña", "", ["Continuar", "Cancelar"], "")
end sub

sub Lv_XtPassNext(typed as string)
    if typed.Trim() = ""
        Lv_ShowKeyboard("xtPass", "Contraseña", "Falta la clave.", ["Continuar", "Cancelar"], "")
        return
    end if
    m.xtPass = typed.Trim()
    url = m.xtServer + "/get.php?username=" + Lv_UrlEncode(m.xtUser) + "&password=" + Lv_UrlEncode(m.xtPass) + "&type=m3u_plus&output=ts"
    m.pendingAddUrl = url
    m.pendingAddType = "xtream"
    host = Iptv_HostName(m.xtServer)
    defName = "Xtream " + host
    Lv_ShowKeyboard("addName", "Nombre de la lista", "", ["Guardar", "Cancelar"], defName)
end sub

' Limpia el servidor Xtream: http(s)://host[:puerto][/ruta] sin barra final ni get.php.
function Lv_ServerBase(text as string) as string
    s = text.Trim()
    s = s.Replace(" ", "").Replace(Chr(10), "").Replace(Chr(13), "").Replace(Chr(9), "")
    lower = LCase(s)
    if lower = "" or lower = "http://" or lower = "https://" then return ""
    if Left(lower, 15) = "http://https://" or Left(lower, 14) = "http://http://"
        s = Mid(s, 8)
        lower = LCase(s)
    end if
    if Left(lower, 9) = "webcal://"
        s = "http://" + Mid(s, 10)
        lower = LCase(s)
    end if
    if Instr(1, lower, "://") = 0
        s = "http://" + s
        lower = LCase(s)
    else if Left(lower, 7) <> "http://" and Left(lower, 8) <> "https://"
        return ""
    end if
    q = Instr(1, s, "?")
    if q > 0
        s = Left(s, q - 1)
        lower = LCase(s)
    end if
    gp = Instr(1, lower, "/get.php")
    if gp > 0
        s = Left(s, gp - 1)
    end if
    while Len(s) > 0 and Right(s, 1) = "/"
        s = Left(s, Len(s) - 1)
    end while
    host = s.Replace("https://", "").Replace("http://", "")
    if host = "" then return ""
    return s
end function

function Lv_NormalizeAddUrl(text as string) as string
    url = text.Trim()
    url = url.Replace(" ", "").Replace(Chr(10), "").Replace(Chr(13), "").Replace(Chr(9), "")
    lower = LCase(url)
    if Left(lower, 15) = "http://https://" or Left(lower, 14) = "http://http://"
        url = Mid(url, 8)
        lower = LCase(url)
    end if
    if lower = "" or lower = "http://" or lower = "https://" then return ""
    if Left(lower, 9) = "webcal://"
        url = "http://" + Mid(url, 10)
        lower = LCase(url)
    end if
    if Left(lower, 7) <> "http://" and Left(lower, 8) <> "https://"
        if Instr(1, lower, "://") > 0 then return ""
        url = "http://" + url
    end if
    return url
end function

function Lv_UrlEncode(text as string) as string
    keep = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.~"
    out = ""
    for i = 1 to Len(text)
        ch = Mid(text, i, 1)
        if Instr(1, keep, ch) > 0
            out = out + ch
        else
            code = Asc(ch)
            if code < 128
                out = out + Lv_Pct(code)
            else if code < 2048
                out = out + Lv_Pct(192 + Int(code / 64)) + Lv_Pct(128 + (code mod 64))
            else
                out = out + Lv_Pct(224 + Int(code / 4096)) + Lv_Pct(128 + (Int(code / 64) mod 64)) + Lv_Pct(128 + (code mod 64))
            end if
        end if
    end for
    return out
end function

function Lv_Pct(b as integer) as string
    digits = "0123456789ABCDEF"
    return "%" + Mid(digits, Int(b / 16) + 1, 1) + Mid(digits, (b mod 16) + 1, 1)
end function

' ---------------------------------------------------------------
' Render: overlay de categorías (región "cats", RenderLiveCategories)
' Panel de 470x1080 a la izquierda, 12 filas de 68px, +18 en adultas,
' navegación NO circular. Sin imagen de fondo estrellado en este
' ZIP: panel sólido oscuro.
' ---------------------------------------------------------------
sub Lv_RenderCats()
    if m.catsOverlay = invalid then return
    m.catsOverlay.RemoveChildren(m.catsOverlay.GetChildren(-1, 0))
    if m.region <> "cats"
        m.catsOverlay.visible = false
        return
    end if
    m.catsOverlay.visible = true
    shade = m.catsOverlay.CreateChild("Rectangle")
    shade.width = 1920
    shade.height = 1080
    shade.color = "0x00000099"
    panel = m.catsOverlay.CreateChild("Rectangle")
    panel.width = 470
    panel.height = 1080
    panel.color = "0x14151DFF"
    accent = m.catsOverlay.CreateChild("Rectangle")
    accent.translation = [30, 54]
    accent.width = 6
    accent.height = 54
    accent.color = m.accent
    heading = m.catsOverlay.CreateChild("Label")
    heading.text = "CATEGORÍAS DE TV"
    heading.font = Lv_Font(28, true)
    heading.color = "0xFFFFFFFF"
    heading.translation = [54, 54]
    heading.width = 370
    heading.height = 54
    help = m.catsOverlay.CreateChild("Label")
    help.text = "Selecciona una categoría"
    help.font = Lv_Font(16, false)
    help.color = "0xB9C4D8FF"
    help.translation = [30, 112]
    help.width = 400
    help.height = 32
    VISIBLE = 12
    n = m.categories.Count()
    startI = m.liveCatCursor - 6
    if startI < 0 then startI = 0
    maxStart = n - VISIBLE
    if maxStart < 0 then maxStart = 0
    if startI > maxStart then startI = maxStart
    lastI = startI + VISIBLE - 1
    if lastI > n - 1 then lastI = n - 1
    for i = startI to lastI
        y = 174 + (i - startI) * 68
        row = m.catsOverlay.CreateChild("Group")
        row.translation = [22, y]
        bg = row.CreateChild("Rectangle")
        bg.width = 426
        bg.height = 60
        if i = m.liveCatCursor
            bg.color = m.accent
        else if i = m.catIdx
            bg.color = "0x292A35B3"
        else
            bg.color = "0x00000000"
        end if
        bar = row.CreateChild("Rectangle")
        bar.width = 5
        bar.height = 60
        if i = m.catIdx and i <> m.liveCatCursor
            bar.color = m.accent
        else
            bar.color = "0x00000000"
        end if
        adult = Lv_IsAdultGroup(Lv_SafeStr(m.categories[i].name))
        lbl = row.CreateChild("Label")
        lbl.text = Str_Glyphs(Lv_SafeStr(m.categories[i].name))
        if i = m.catIdx then lbl.font = Lv_Font(19, true) else lbl.font = Lv_Font(19, false)
        lbl.color = "0xFFFFFFFF"
        lbl.translation = [18, 0]
        if adult then lbl.width = 342 else lbl.width = 388
        lbl.height = 60
        lbl.vertAlign = "center"
        lbl.ellipsisText = "..."
        if adult
            badge = row.CreateChild("Label")
            badge.text = "+18"
            badge.font = Lv_Font(15, true)
            badge.color = m.accent
            badge.translation = [370, 0]
            badge.width = 46
            badge.height = 60
            badge.horizAlign = "center"
            badge.vertAlign = "center"
        end if
    end for
end sub

' ---------------------------------------------------------------
' Render: panel a pantalla completa (RenderFullLivePanel del 4K)
' ---------------------------------------------------------------
sub Lv_CalcFullPanelWidth(mode as string)
    key = mode
    if mode = "channels"
        if m.catIdx >= 0 and m.catIdx < m.categories.Count()
            key = "channels:" + Lv_SafeStr(m.categories[m.catIdx].name)
        end if
    else
        key = "sections"
    end if
    if key = m.fullPanelWidthKey then return
    if mode = "channels"
        widest = 0
        for each ch in m.items
            w = Lv_TextW(UCase(Lv_SafeStr(ch.name)), 40)
            if w > widest then widest = w
        end for
        width = widest + 270
        if m.catIdx >= 0 and m.catIdx < m.categories.Count()
            headingW = Lv_TextW(UCase(Lv_SafeStr(m.categories[m.catIdx].name)), 25) + 40
            if headingW > width then width = headingW
        end if
        if width < 500 then width = 500
        if width > 1200 then width = 1200
    else
        widest = 0
        for each cat in m.categories
            w = Lv_TextW(Lv_SafeStr(cat.name), 40)
            if w > widest then widest = w
        end for
        width = widest + 140
        if width < 500 then width = 500
        if width > 900 then width = 900
    end if
    m.fullPanelWidth = width
    m.fullPanelWidthKey = key
end sub

sub Lv_RenderFullPanel()
    if m.fullPanel = invalid then return
    Lv_PWReset()
    m.fullPanel.RemoveChildren(m.fullPanel.GetChildren(-1, 0))
    if m.fullPanelMode = ""
        m.fullPanel.visible = false
        return
    end if
    m.fullPanel.visible = true
    PANEL_Y = 90
    PANEL_H = 900
    PANEL_W = m.fullPanelWidth
    ROW_X = 20
    ROW_W = PANEL_W - 40
    if m.fullPanelMode = "channels"
        ROW_H = 130
        ROW_STEP = 140
        FONT_SZ = 40
        VISIBLE = 5
    else
        ROW_H = 124
        ROW_STEP = 144
        FONT_SZ = 40
        VISIBLE = 5
    end if
    shade = m.fullPanel.CreateChild("Rectangle")
    shade.width = 1920
    shade.height = 1080
    shade.color = "0x00000000"
    accent = m.fullPanel.CreateChild("Rectangle")
    accent.translation = [0, PANEL_Y]
    accent.width = 6
    accent.height = PANEL_H
    accent.color = m.accent
    eyebrow = m.fullPanel.CreateChild("Label")
    eyebrow.text = "NOVA TV  ·  TV EN VIVO"
    eyebrow.font = Lv_Font(14, true)
    eyebrow.color = m.accent
    eyebrow.translation = [20, 114]
    eyebrow.width = ROW_W
    eyebrow.height = 26
    title = m.fullPanel.CreateChild("Label")
    if m.fullPanelMode = "loading"
        title.text = "CARGANDO CANALES..."
    else if m.fullPanelMode = "channels"
        if m.catIdx >= 0 and m.catIdx < m.categories.Count()
            title.text = UCase(Lv_SafeStr(m.categories[m.catIdx].name))
        else
            title.text = "TV EN VIVO"
        end if
    else
        title.text = "SECCIONES"
    end if
    title.font = Lv_Font(25, true)
    title.color = "0xFFFFFFFF"
    title.translation = [20, 143]
    title.width = ROW_W
    title.height = 46
    title.ellipsisText = "..."
    if m.fullPanelMode = "loading" then return
    if m.fullPanelMode = "channels"
        count = m.items.Count()
    else
        count = m.categories.Count()
    end if
    if count = 0 then return
    Lv_PWBuild(count, ROW_W, ROW_H, FONT_SZ)
    help = m.fullPanel.CreateChild("Label")
    if m.fullPanelMode = "channels"
        help.text = "OK Reproducir  ·  Derecha ★ Favorito  ·  Atrás Secciones"
    else
        help.text = "OK Abrir  ·  Atrás Cerrar"
    end if
    help.font = Lv_Font(14, false)
    help.color = "0xB9C4D8FF"
    help.translation = [20, 948]
    help.width = ROW_W
    help.height = 26
end sub


' ---------------------------------------------------------------
' Rueda del panel de canales/secciones en pantalla completa:
' mismo efecto que la lista principal (filas que se deslizan y se
' achican según la distancia al renglón enfocado). El renglón
' enfocado es un recuadro redondeado y transparente.
' ---------------------------------------------------------------
sub Lv_PWReset()
    if m.pwTimer <> invalid then m.pwTimer.control = "stop"
    m.pw = invalid
end sub

sub Lv_PWBuild(count as integer, rowW as integer, rowH as integer, fontSz as integer)
    ' Misma idea que la lista principal (el renglón enfocado grande al centro y los
    ' demás se achican y se apagan con la distancia), con un toque propio: la
    ' columna se curva hacia la izquierda y el enfocado "sale" a la derecha.
    scales = [1.0, 0.8, 0.64, 0.5]
    opac = [1.0, 0.8, 0.5, 0.0]
    xoff = [36, 20, 8, 0]
    gap = 8
    pad = 14
    yC = 500
    rowStep = rowH + 10
    tbl = []
    for d = -3 to 3
        a = Abs(d)
        sc = scales[a]
        if d = 0
            y = yC
        else if d > 0
            y = yC + rowH + gap + pad
            for k = 1 to d - 1
                y = y + rowH * scales[k] + gap
            end for
        else
            y = yC - gap - pad - rowH * sc
            for k = 1 to a - 1
                y = y - (rowH * scales[k] + gap)
            end for
        end if
        tbl.Push({ x: xoff[a], y: y, s: sc, o: opac[a] })
    end for
    layer = m.fullPanel.CreateChild("Group")
    m.pw = { layer: layer, rows: {}, pos: tbl, rstep: rowStep, mode: m.fullPanelMode, count: count, rowW: rowW, rowH: rowH, fontSz: fontSz, last: m.fullPanelCursor, p: 1.0, stp: 0.25 }
    for d = -3 to 3
        idx = m.fullPanelCursor + d
        if idx >= 0 and idx < count
            r = Lv_PWMakeRow(idx)
            Lv_PWPlace(r, tbl[d + 3])
            m.pw.rows[idx.ToStr()] = r
        end if
    end for
end sub

function Lv_PWMakeRow(idx as integer) as object
    node = m.pw.layer.CreateChild("Group")
    r = { idx: idx, node: node, foc: false, cx: 0.0, cy: 0.0, cs: 1.0, co: 1.0, x0: 0.0, y0: 0.0, s0: 1.0, o0: 1.0, x1: 0.0, y1: 0.0, s1: 1.0, o1: 1.0 }
    Lv_PWFill(r)
    return r
end function

sub Lv_PWPlace(r as object, wpos as object)
    r.cx = wpos.x
    r.cy = wpos.y
    r.cs = wpos.s
    r.co = wpos.o
    r.x0 = wpos.x
    r.y0 = wpos.y
    r.s0 = wpos.s
    r.o0 = wpos.o
    r.x1 = wpos.x
    r.y1 = wpos.y
    r.s1 = wpos.s
    r.o1 = wpos.o
    r.node.translation = [wpos.x, wpos.y]
    r.node.scale = [wpos.s, wpos.s]
    r.node.opacity = wpos.o
end sub

' Dibuja el contenido de una fila (se diseña a tamaño completo; el escalado la achica).
sub Lv_PWFill(r as object)
    pw = m.pw
    node = r.node
    node.RemoveChildren(node.GetChildren(-1, 0))
    i = r.idx
    focused = (i = m.fullPanelCursor)
    r.foc = focused
    ROW_W = pw.rowW
    ROW_H = pw.rowH
    FONT_SZ = pw.fontSz
    if focused
        fill = node.CreateChild("Poster")
        fill.uri = "pkg:/images/row.9.png"
        fill.width = ROW_W
        fill.height = ROW_H
        fill.blendColor = m.accent
        fill.opacity = 0.35
        ring = node.CreateChild("Poster")
        ring.uri = "pkg:/images/row_ring.9.png"
        ring.width = ROW_W
        ring.height = ROW_H
        ring.blendColor = m.accent
        ring.opacity = 0.9
    end if
    if pw.mode = "channels"
        entry = m.items[i]
        displayName = UCase(Lv_SafeStr(entry.name))
        active = (i = m.gridIdx)
        if active and not focused
            marker = node.CreateChild("Rectangle")
            marker.translation = [0, 24]
            marker.width = 5
            marker.height = ROW_H - 48
            marker.color = m.accent
        end if
        logo = node.CreateChild("Poster")
        logoUri = Lv_SafeStr(entry.logo)
        if logoUri <> "" then logo.uri = logoUri else logo.uri = "pkg:/images/logo_mark.png"
        logo.translation = [18, 8]
        logo.width = 140
        logo.height = 115
        logo.loadDisplayMode = "scaleToFit"
        xText = 172
        textWidth = ROW_W - xText - 14 - 48
    else
        entry = m.categories[i]
        displayName = Lv_SafeStr(entry.name)
        dot = node.CreateChild("Rectangle")
        dot.translation = [26, 53]
        dot.width = 18
        dot.height = 18
        if focused then dot.color = "0xFFFFFFFF" else dot.color = m.accent
        xText = 56
        textWidth = ROW_W - xText - 14 - 42
    end if
    if pw.mode = "channels" and focused and Lv_TextW(displayName, FONT_SZ) > textWidth
        scroll = node.CreateChild("ScrollingLabel")
        scroll.text = Str_Glyphs(displayName)
        scroll.translation = [xText, 0]
        scroll.maxWidth = textWidth
        scroll.height = ROW_H
        scroll.vertAlign = "center"
        scroll.scrollSpeed = 48
        scroll.repeatCount = -1
        scroll.font = Lv_Font(FONT_SZ, true)
        scroll.color = "0xFFFFFFFF"
    else
        sh = node.CreateChild("Label")
        sh.text = Str_Glyphs(displayName)
        sh.font = Lv_Font(FONT_SZ, focused)
        sh.color = "0x000000CC"
        sh.translation = [xText + 2, 2]
        sh.width = textWidth
        sh.height = ROW_H
        sh.vertAlign = "center"
        nm = node.CreateChild("Label")
        nm.text = Str_Glyphs(displayName)
        nm.font = Lv_Font(FONT_SZ, focused)
        nm.color = "0xFFFFFFFF"
        nm.translation = [xText, 0]
        nm.width = textWidth
        nm.height = ROW_H
        nm.vertAlign = "center"
        nm.ellipsisText = "..."
    end if
    if pw.mode = "channels"
        starFocused = m.fullPanelStarFocus and focused
        starArmed = m.fullPanelStarArm and focused
        Lv_RenderStar(node, ROW_W - 56, 42, Lv_IsFav(entry), starFocused, starArmed, focused, false, true)
    else
        if Lv_IsAdultGroup(displayName)
            lockBadge = node.CreateChild("Label")
            lockBadge.text = "+18"
            lockBadge.font = Lv_Font(30, true)
            lockBadge.color = "0xFFFFFFFF"
            lockBadge.translation = [ROW_W - 58, 0]
            lockBadge.width = 48
            lockBadge.height = ROW_H
            lockBadge.horizAlign = "center"
            lockBadge.vertAlign = "center"
        else
            arrow = node.CreateChild("Label")
            arrow.text = ">"
            arrow.font = Lv_Font(36, true)
            if focused then arrow.color = "0xFFFFFFFF" else arrow.color = "0xA9A9B8FF"
            arrow.translation = [ROW_W - 40, 0]
            arrow.width = 28
            arrow.height = ROW_H
            arrow.horizAlign = "center"
            arrow.vertAlign = "center"
        end if
    end if
end sub

' El cursor cambió: las filas se deslizan (y cambian de tamaño) a su nuevo lugar.
sub Lv_PWMove()
    pw = m.pw
    if pw = invalid then return
    n = pw.count
    drop = []
    for each k in pw.rows
        if Abs(pw.rows[k].idx - m.fullPanelCursor) > 3 then drop.Push(k)
    end for
    for each k in drop
        pw.layer.RemoveChild(pw.rows[k].node)
        pw.rows.Delete(k)
    end for
    animate = (Abs(m.fullPanelCursor - pw.last) = 1)
    dir = m.fullPanelCursor - pw.last
    for d = -3 to 3
        idx = m.fullPanelCursor + d
        if idx >= 0 and idx < n
            key = idx.ToStr()
            wpos = pw.pos[d + 3]
            if pw.rows.DoesExist(key)
                r = pw.rows[key]
                r.x0 = r.cx
                r.y0 = r.cy
                r.s0 = r.cs
                r.o0 = r.co
                r.x1 = wpos.x
                r.y1 = wpos.y
                r.s1 = wpos.s
                r.o1 = wpos.o
                if r.foc <> (idx = m.fullPanelCursor) or idx = m.fullPanelCursor then Lv_PWFill(r)
            else
                r = Lv_PWMakeRow(idx)
                Lv_PWPlace(r, wpos)
                pw.rows[key] = r
                if animate
                    r.y0 = wpos.y + dir * pw.rstep
                    r.cy = r.y0
                    r.o0 = 0.0
                    r.co = 0.0
                    r.node.translation = [r.cx, r.cy]
                    r.node.opacity = 0.0
                end if
            end if
        end if
    end for
    pw.last = m.fullPanelCursor
    if animate and m.pwTimer <> invalid
        pw.p = 0.0
        if m.holdRepeat then pw.stp = 0.34 else pw.stp = 0.16
        m.pwTimer.control = "stop"
        m.pwTimer.control = "start"
    else
        pw.p = 1.0
        Lv_PWApply(1.0)
        if m.pwTimer <> invalid then m.pwTimer.control = "stop"
    end if
end sub

sub Lv_PWApply(e as float)
    pw = m.pw
    if pw = invalid then return
    for each k in pw.rows
        r = pw.rows[k]
        r.cx = r.x0 + (r.x1 - r.x0) * e
        r.cy = r.y0 + (r.y1 - r.y0) * e
        r.cs = r.s0 + (r.s1 - r.s0) * e
        r.co = r.o0 + (r.o1 - r.o0) * e
        if r.co > 1.0 then r.co = 1.0
        if r.co < 0.0 then r.co = 0.0
        r.node.translation = [r.cx, r.cy]
        r.node.scale = [r.cs, r.cs]
        r.node.opacity = r.co
    end for
end sub

sub Lv_OnPwTick()
    pw = m.pw
    if pw = invalid
        if m.pwTimer <> invalid then m.pwTimer.control = "stop"
        return
    end if
    pw.p = pw.p + pw.stp
    if pw.p >= 1.0
        pw.p = 1.0
        Lv_PWApply(1.0)
        m.pwTimer.control = "stop"
        return
    end if
    ' Curva "ease-out" con un pequeño rebote al final.
    t = pw.p - 1.0
    Lv_PWApply(1.0 + 2.2 * t * t * t + 1.2 * t * t)
end sub

' ---------------------------------------------------------------
' OSD en vivo (solo pantalla completa; se oculta a los 4 s)
' ---------------------------------------------------------------
sub Lv_ShowOsd()
    if m.items.Count() = 0 or m.gridIdx < 0 or m.gridIdx >= m.items.Count() then return
    ch = m.items[m.gridIdx]
    logo = Lv_SafeStr(ch.logo)
    if logo = "" then logo = "pkg:/images/logo_mark.png"
    m.osdLogo.uri = logo
    m.osdName.text = Str_Glyphs(Lv_SafeStr(ch.name))
    catName = Lv_SafeStr(ch.group)
    if m.liveFavsOnly then catName = "Favoritos"
    m.osdInfo.text = Str_Glyphs(catName) + "  ·  " + (m.gridIdx + 1).ToStr() + " / " + m.items.Count().ToStr()
    m.osdHint.text = "Arriba / Abajo: cambiar canal   ·   OK: opciones   ·   Atrás: regresar"
    m.osd.visible = true
    m.osdTimer.control = "stop"
    m.osdTimer.control = "start"
end sub

sub Lv_OnOsdTimer()
    m.osd.visible = false
end sub

sub Lv_ShowError(title as string, text as string)
    m.loading.visible = false
    m.errTitle.text = title
    m.errText.text = text
    m.errorBox.visible = true
end sub

' ---------------------------------------------------------------
' Selección de categoría (ChooseCat del 4K)
' ---------------------------------------------------------------
' Devuelve true si la categoría quedó cargada; false si quedó
' bloqueada (+18 sin desbloquear) y se pidió el PIN.

' ---------------------------------------------------------------
' Reproducción directa (sin API ni proxy)
' ---------------------------------------------------------------
sub Lv_PlayChannel(idx as integer, fullscreen as boolean)
    if idx < 0 or idx >= m.items.Count() then return
    if not m.recoveryInternal
        Lv_RecoveryCancel()
        m.recoveryTried = {}
        m.recoveryRetryUsed = false
    end if
    m.gridIdx = idx
    m.livePlayingIdx = idx
    m.playing = m.items[idx]
    ' Que la lista se desplace hasta el canal que suena (al cambiar con
    ' canal arriba/abajo o al saltar sola la recuperación).
    Lv_EnsureVisible()
    m.formats = Iptv_Formats(Lv_SafeStr(m.playing.url))
    if m.formats.Count() = 0 then m.formats = ["hls"]
    m.fmtAttempt = 0
    m.liveFullscreen = fullscreen
    m.switchingLive = true
    m.recoveryState = "LOADING"
    m.recoveryWasPlaying = false
    if fullscreen
        m.browse.visible = false
        if m.liveBanner <> invalid then m.liveBanner.visible = false
        m.catsOverlay.visible = false
        m.video.translation = [0, 0]
        m.video.width = 1920
        m.video.height = 1080
    else
        m.browse.visible = true
        if m.liveBanner <> invalid then m.liveBanner.visible = true
        m.video.translation = [80, 82]
        m.video.width = 1280
        m.video.height = 720
        ' Solo actualizar el foco: no recrear los logos ni reiniciar el stream.
        Lv_UpdateFocusOnly()
    end if
    m.errorBox.visible = false
    Lv_StartStream()
    Lv_RecoveryWatch("startup", 15)
    if fullscreen then Lv_ShowOsd()
end sub

sub Lv_PositionLoading()
    ' Centrar el indicador dentro del rectángulo de video activo.
    ' Preview: video [80,82] de 1280x720; fullscreen: 1920x1080.
    if m.loadSpin = invalid or m.loadText = invalid then return
    if m.liveFullscreen
        m.loadSpin.translation = [932, 470]
        m.loadText.translation = [160, 570]
        m.loadText.width = 1600
    else
        m.loadSpin.translation = [692, 372]
        m.loadText.translation = [80, 472]
        m.loadText.width = 1280
    end if
end sub

sub Lv_StartStream()
    ch = m.playing
    if ch = invalid then return
    c = CreateObject("roSGNode", "ContentNode")
    c.url = Lv_SafeStr(ch.url)
    c.title = Lv_SafeStr(ch.name)
    c.live = true
    fmt = m.formats[m.fmtAttempt]
    if fmt <> "" then c.streamFormat = fmt
    ua = Lv_SafeStr(ch.ua)
    if ua = "" then ua = Iptv_UserAgent()
    heads = ["User-Agent: " + ua]
    if Lv_SafeStr(ch.referer) <> "" then heads.Push("Referer: " + Lv_SafeStr(ch.referer))
    c.HttpHeaders = heads
    m.video.control = "stop"
    m.video.visible = true
    m.video.content = c
    m.video.control = "play"
    Lv_PositionLoading()
    m.loadText.text = L("Cargando canal...")
    m.loading.visible = true
    m.top.setFocus(true)
end sub

sub Lv_StopVideo()
    m.recTimer.control = "stop"
    m.osdTimer.control = "stop"
    m.zapTimer.control = "stop"
    m.zapping = false
    m.playing = invalid
    m.livePlayingIdx = -1
    m.switchingLive = false
    if m.video <> invalid and m.video.state <> "stopped" and m.video.state <> "none"
        m.video.control = "stop"
    end if
    m.video.visible = false
    m.loading.visible = false
    m.errorBox.visible = false
    m.osd.visible = false
end sub

' Cierra el reproductor por completo (al salir de la pantalla).
' Resetea el desbloqueo +18, como el ClosePlayer del 4K.
sub Lv_ClosePlayer()
    Lv_StopVideo()
    Lv_RecoveryCancel()
    Lv_CancelListFetch()
    m.listRow = 1
    m.addBtnIdx = 0
    m.liveFullscreen = false
    m.fullPanelMode = ""
    m.fullPanelStarFocus = false
    m.fullPanelStarArm = false
    m.adultUnlocked = false
    if m.catIdx >= 0 and m.catIdx < m.categories.Count()
        if Lv_IsAdultGroup(Lv_SafeStr(m.categories[m.catIdx].name))
            m.gridState = "locked"
        end if
    end if
    m.video.translation = [80, 82]
    m.video.width = 1280
    m.video.height = 720
    m.browse.visible = true
    if m.liveBanner <> invalid then m.liveBanner.visible = true
    Lv_RenderFullPanel()
end sub

sub Lv_GoFullscreen()
    if m.playing = invalid then return
    m.liveFullscreen = true
    m.fullPanelMode = ""
    m.video.translation = [0, 0]
    m.video.width = 1920
    m.video.height = 1080
    Lv_PositionLoading()
    m.browse.visible = false
    if m.liveBanner <> invalid then m.liveBanner.visible = false
    m.catsOverlay.visible = false
    m.region = "preview"
    Lv_RenderFullPanel()
    Lv_ShowOsd()
    m.top.setFocus(true)
end sub

sub Lv_ExitFullscreen()
    if not m.liveFullscreen then return
    m.liveFullscreen = false
    m.fullPanelMode = ""
    m.fullPanelStarFocus = false
    m.fullPanelStarArm = false
    m.zapping = false
    m.zapTimer.control = "stop"
    m.video.translation = [80, 82]
    m.video.width = 1280
    m.video.height = 720
    Lv_PositionLoading()
    m.browse.visible = true
    if m.liveBanner <> invalid then m.liveBanner.visible = true
    m.osd.visible = false
    m.osdTimer.control = "stop"
    m.region = "grid"
    Lv_RenderBrowser()
    Lv_RenderFullPanel()
    m.top.setFocus(true)
end sub

sub Lv_OnVideoState()
    if m.playing = invalid then return
    state = m.video.state
    if state = "playing"
        m.recTimer.control = "stop"
        m.recoveryState = "PLAYING"
        m.recoveryWasPlaying = true
        m.recoveryTried = {}
        m.switchingLive = false
        m.loading.visible = false
        m.errorBox.visible = false
        Lv_SaveLastLive()
        if m.liveFullscreen then Lv_ShowOsd()
    else if state = "buffering" or state = "connecting"
        m.loading.visible = true
        m.loadText.text = L("Cargando canal...")
        if m.recoveryWasPlaying and m.recoveryState = "PLAYING"
            Lv_RecoveryWatch("buffering", 20)
        end if
    else if state = "paused"
        m.loading.visible = false
    else if state = "error"
        m.switchingLive = false
        Lv_HandleFail()
    else if state = "finished"
        m.switchingLive = false
        Lv_RecoveryQueue("interrupted")
    else if state = "stopped"
        if not m.switchingLive and m.recoveryState <> "FAILED" and m.recoveryState <> "IDLE" and m.video.visible
            Lv_RecoveryQueue("interrupted")
        end if
    end if
end sub

sub Lv_HandleFail()
    if m.playing = invalid then return
    if m.fmtAttempt < m.formats.Count() - 1
        m.fmtAttempt = m.fmtAttempt + 1
        Lv_StartStream()
        m.loadText.text = L("Probando otro formato...")
    else
        Lv_RecoveryQueue("error")
    end if
end sub

' ---------------------------------------------------------------
' Recuperación (estilo 4K, sin límite del proveedor):
' al fallar un canal, avisa y avanza al siguiente elegible
' (circular, saltando los ya intentados). Si no queda ninguno,
' muestra "No hay canales disponibles".
' ---------------------------------------------------------------
sub Lv_RecoveryWatch(kind as string, seconds as integer)
    m.recTimerKind = kind
    m.recTimerGen = m.recoveryGeneration
    m.recTimer.duration = seconds
    m.recTimer.control = "stop"
    m.recTimer.control = "start"
end sub

sub Lv_RecoveryCancel()
    m.recTimer.control = "stop"
    m.recoveryGeneration = m.recoveryGeneration + 1
    m.recoveryState = "IDLE"
end sub

sub Lv_RecoveryQueue(reason as string)
    if m.playing = invalid then return
    if m.recoveryState = "RECOVERING" or m.recoveryState = "FAILED" then return
    m.recTimer.control = "stop"
    m.recoveryTried[Lv_RecoveryKey(m.gridIdx)] = true
    m.recoveryState = "RECOVERING"
    m.loading.visible = true
    m.loadText.text = L("Canal no disponible · Probando siguiente")
    m.recTimerKind = "transition"
    m.recTimerGen = m.recoveryGeneration
    m.recTimer.duration = 0.05
    m.recTimer.control = "start"
end sub

sub Lv_OnRecTimer()
    if m.recTimerGen <> m.recoveryGeneration then return
    if m.recTimerKind = "transition"
        Lv_OnRecoveryTransition()
    else
        if m.recoveryState = "LOADING" or m.recoveryState = "PLAYING"
            Lv_RecoveryQueue("timeout_" + m.recTimerKind)
        end if
    end if
end sub

sub Lv_OnRecoveryTransition()
    if m.recoveryState <> "RECOVERING" then return
    if m.items.Count() = 0
        Lv_RecoveryFailed()
        return
    end if
    current = m.gridIdx
    if m.recoveryWasPlaying and not m.recoveryRetryUsed
        m.recoveryRetryUsed = true
        m.recoveryInternal = true
        Lv_PlayChannel(current, m.liveFullscreen)
        m.recoveryInternal = false
        return
    end if
    for offset = 1 to m.items.Count()
        idx = (current + offset) mod m.items.Count()
        if Lv_RecoveryEligible(idx)
            m.recoveryRetryUsed = false
            m.recoveryInternal = true
            Lv_PlayChannel(idx, m.liveFullscreen)
            m.recoveryInternal = false
            return
        end if
    end for
    Lv_RecoveryFailed()
end sub

sub Lv_RecoveryFailed()
    m.recoveryState = "FAILED"
    m.switchingLive = false
    Lv_StopVideo()
    m.loading.visible = false
    Lv_ShowError(L("No hay canales disponibles"), L("Ningún canal de esta categoría está disponible en este momento."))
end sub

function Lv_RecoveryKey(idx as integer) as string
    if idx < 0 or idx >= m.items.Count() then return "i" + idx.ToStr()
    key = Lv_ChanKey(m.items[idx])
    if key = "" then return "i" + idx.ToStr()
    return key
end function

function Lv_RecoveryEligible(idx as integer) as boolean
    if idx < 0 or idx >= m.items.Count() then return false
    if m.recoveryTried.DoesExist(Lv_RecoveryKey(idx)) then return false
    ch = m.items[idx]
    if Lv_SafeStr(ch.url) = "" then return false
    if Lv_IsLocked(ch) and not m.adultUnlocked then return false
    return true
end function

' Cambio de canal a pantalla completa con debounce (0.45 s):
' al pulsar arriba/abajo se actualiza el OSD al instante y el
' stream cambia al dejar de pulsar.
sub Lv_RequestFullLiveChannel(idx as integer)
    n = m.items.Count()
    if n = 0 then return
    if idx < 0 then idx = n - 1
    if idx >= n then idx = 0
    if Lv_IsLocked(m.items[idx]) and not m.adultUnlocked
        m.adultPendingIdx = idx
        m.adultPendingCat = m.catIdx
        m.pinContext = "fullchannel"
        Lv_PinDispatch()
        return
    end if
    m.gridIdx = idx
    Lv_ShowOsd()
    m.zapping = true
    m.zapTimer.control = "stop"
    m.zapTimer.control = "start"
end sub

sub Lv_OnZapTimer()
    if not m.zapping then return
    m.zapping = false
    if m.liveFullscreen then Lv_PlayChannel(m.gridIdx, true)
end sub

' ---------------------------------------------------------------
' Favoritos
' ---------------------------------------------------------------
sub Lv_SyncPlayingIdx()
    m.livePlayingIdx = -1
    if m.playing = invalid then return
    for i = 0 to m.items.Count() - 1
        if Lv_SafeStr(m.items[i].url) = Lv_SafeStr(m.playing.url) then m.livePlayingIdx = i
    end for
end sub

sub Lv_ToggleFav()
    if m.region <> "grid" then return
    if m.gridIdx < 0 or m.gridIdx >= m.items.Count() then return
    it = m.items[m.gridIdx]
    if Lv_IsLocked(it) then return
    code = Lv_ChanKey(it)
    if code = "" then return
    if m.favs.DoesExist(code)
        m.favs.Delete(code)
        idx = -1
        for i = 0 to m.favOrder.Count() - 1
            if m.favOrder[i] = code then idx = i
        end for
        if idx >= 0 then m.favOrder.Delete(idx)
        if m.liveFavFocus
            m.liveFavFocus = false
            m.liveFavJustRemoved = true
        end if
        if m.liveFavsOnly
            m.items = Lv_FavItems()
            if m.gridIdx > m.items.Count() - 1 then m.gridIdx = m.items.Count() - 1
            if m.gridIdx < 0 then m.gridIdx = 0
            if m.items.Count() = 0 then m.gridState = "empty" else m.gridState = "ready"
            Lv_SyncPlayingIdx()
        end if
    else
        m.favs[code] = it
        m.favOrder.Push(code)
        m.liveFavJustRemoved = false
    end if
    Lv_SaveFavs()
    Lv_RenderBrowser()
end sub

sub Lv_ToggleLiveFavs()
    if m.liveAllItems <> invalid
        m.items = m.liveAllItems
        m.liveAllItems = invalid
        m.searchTerm = ""
    end if
    if m.liveFavsOnly
        if m.liveFavsSaved <> invalid then m.items = m.liveFavsSaved
        m.liveFavsSaved = invalid
        m.liveFavsOnly = false
    else
        m.liveFavsSaved = m.items
        m.items = Lv_FavItems()
        m.liveFavsOnly = true
    end if
    m.liveFavFocus = false
    m.liveFavArm = false
    m.liveFavJustRemoved = false
    m.gridIdx = 0
    m.rowOffset = 0
    if m.items.Count() = 0 then m.gridState = "empty" else m.gridState = "ready"
    m.region = "grid"
    Lv_SyncPlayingIdx()
    Lv_RenderBrowser()
end sub

sub Lv_ToggleFullPanelFav()
    if m.fullPanelMode <> "channels" then return
    if m.fullPanelCursor < 0 or m.fullPanelCursor >= m.items.Count() then return
    it = m.items[m.fullPanelCursor]
    if Lv_IsLocked(it) then return
    code = Lv_ChanKey(it)
    if code = "" then return
    if m.favs.DoesExist(code)
        m.favs.Delete(code)
        idx = -1
        for i = 0 to m.favOrder.Count() - 1
            if m.favOrder[i] = code then idx = i
        end for
        if idx >= 0 then m.favOrder.Delete(idx)
        m.fullPanelStarFocus = false
        m.fullPanelStarArm = false
    else
        m.favs[code] = it
        m.favOrder.Push(code)
    end if
    Lv_SaveFavs()
    Lv_RenderFullPanel()
end sub

' ---------------------------------------------------------------
' Buscar canal (AlexKeyboard, como el 4K)
' ---------------------------------------------------------------
sub Lv_ShowChannelSearchDialog()
    if m.items.Count() = 0 and m.liveAllItems = invalid then return
    Lv_ShowKeyboard("search", "Buscar canal...", "", ["Buscar", "Cancelar"], m.lastChanSearch)
end sub

function Lv_QuickSearch(ch as string) as boolean
    if m.kbDlg <> invalid or m.liveFullscreen then return false
    if m.region <> "grid" and m.region <> "catsbar" and m.region <> "preview" then return false
    if m.items.Count() = 0 and m.liveAllItems = invalid then return false
    if Len(ch) > 1 and Left(ch, 1) = "%" then ch = ch.DecodeUri()
    if Len(ch) <> 1 then return false
    if Asc(ch) <= 32 then return false
    Lv_ShowKeyboard("search", "Buscar canal...", "", ["Buscar", "Cancelar"], ch)
    return true
end function

sub Lv_RunChannelSearch(term as string)
    m.lastChanSearch = term
    if m.liveFavsOnly
        if m.liveFavsSaved <> invalid then m.items = m.liveFavsSaved
        m.liveFavsSaved = invalid
        m.liveFavsOnly = false
    end if
    if m.liveAllItems <> invalid
        base = m.liveAllItems
    else
        base = m.items
    end if
    needle = Iptv_Fold(term)
    hits = []
    for each ch in base
        if Instr(1, Iptv_Fold(Lv_SafeStr(ch.name)), needle) > 0 then hits.Push(ch)
    end for
    if hits.Count() = 0
        Lv_Message(L("Sin resultados"), L("Ningún canal de esta categoría coincide con ") + Chr(34) + term + Chr(34) + ".")
        return
    end if
    if m.liveAllItems = invalid then m.liveAllItems = m.items
    m.items = hits
    m.searchTerm = term
    m.liveFavFocus = false
    m.liveFavArm = false
    m.gridIdx = 0
    m.rowOffset = 0
    m.gridState = "ready"
    m.region = "grid"
    Lv_SyncPlayingIdx()
    Lv_RenderBrowser()
end sub

' ---------------------------------------------------------------
' Teclado (AlexKeyboard) compartido por buscar y PIN
' ---------------------------------------------------------------
sub Lv_ShowKeyboard(kind as string, title as string, message as string, buttons as object, text as string)
    if m.kbDlg <> invalid then return
    m.kbKind = kind
    m.kbText = text
    m.kbCancel = false
    m.kbHandled = false
    dlg = CreateObject("roSGNode", "AlexKeyboard")
    dlg.title = title
    if message <> "" then dlg.message = message
    dlg.buttons = buttons
    dlg.text = text
    m.kbDlg = dlg
    dlg.ObserveField("text", "Lv_OnKbText")
    dlg.ObserveField("buttonSelected", "Lv_OnKbButton")
    dlg.ObserveField("wasClosed", "Lv_OnKbClosed")
    dlg.returnFocus = m.top
    m.top.GetScene().AppendChild(dlg)
    dlg.SetFocus(true)
end sub

sub Lv_OnKbText(event as object)
    m.kbText = Lv_SafeStr(event.GetData())
end sub

sub Lv_OnKbButton(event as object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.kbDlg = invalid then return
    if not dlg.isSameNode(m.kbDlg) then return
    choice = event.GetData()
    typed = Lv_SafeStr(dlg.text).Trim()
    m.kbHandled = true
    kind = m.kbKind
    dlg.close = true
    m.kbDlg = invalid
    m.top.SetFocus(true)
    if kind = "search"
        if choice = 0 and typed <> "" then Lv_RunChannelSearch(typed)
    else if kind = "pin_create" or kind = "pin_create_confirm" or kind = "pin_verify"
        if choice = 0
            if kind = "pin_create" then Lv_PinCreateNext(typed)
            if kind = "pin_create_confirm" then Lv_PinConfirmNext(typed)
            if kind = "pin_verify" then Lv_PinVerifyNext(typed)
        else
            Lv_PinCancel()
        end if
    else if kind = "addUrl" or kind = "addName" or kind = "xtServer" or kind = "xtUser" or kind = "xtPass"
        if choice = 0
            if kind = "addUrl" then Lv_AddUrlNext(typed)
            if kind = "addName" then Lv_AddNameNext(typed)
            if kind = "xtServer" then Lv_XtServerNext(typed)
            if kind = "xtUser" then Lv_XtUserNext(typed)
            if kind = "xtPass" then Lv_XtPassNext(typed)
        else
            ' Cancelar: limpiar lo pendiente del flujo de agregar.
            m.pendingAddUrl = ""
            m.pendingAddName = ""
            m.pendingAddType = ""
            m.xtServer = ""
            m.xtUser = ""
            m.xtPass = ""
        end if
    end if
end sub

sub Lv_OnKbClosed(event as object)
    if m.kbDlg = invalid then return
    closed = event.GetRoSGNode()
    if closed = invalid or not closed.isSameNode(m.kbDlg) then return
    kind = m.kbKind
    typed = Lv_SafeStr(closed.text).Trim()
    if typed = "" then typed = m.kbText.Trim()
    m.kbDlg = invalid
    m.top.SetFocus(true)
    if kind = "search"
        if typed <> "" then Lv_RunChannelSearch(typed)
    else if kind = "pin_create" or kind = "pin_create_confirm" or kind = "pin_verify"
        Lv_PinCancel()
    else if kind = "addUrl" or kind = "addName" or kind = "xtServer" or kind = "xtUser" or kind = "xtPass"
        ' Flujo de agregar cancelado (teclado cerrado con Atrás): limpiar lo pendiente.
        m.pendingAddUrl = ""
        m.pendingAddName = ""
        m.pendingAddType = ""
        m.xtServer = ""
        m.xtUser = ""
        m.xtPass = ""
    end if
end sub

' ---------------------------------------------------------------
' PIN +18 (4 dígitos, registro nuviotv_iptv_live, clave "pin";
' 5 fallos -> bloqueo 30 s). Sin PinDialog propio: se usa
' AlexKeyboard, que sí sirve para teclear 4 dígitos.
' ---------------------------------------------------------------
function Lv_IsPinText(t as string) as boolean
    if Len(t) <> 4 then return false
    for i = 1 to 4
        c = Mid(t, i, 1)
        if Instr(1, "0123456789", c) = 0 then return false
    end for
    return true
end function

function Lv_PinConfigured() as boolean
    reg = Lv_Reg()
    return reg.Exists("pin")
end function

sub Lv_PinDispatch()
    if m.kbDlg <> invalid then return
    if m.adultPendingCat < 0 then m.adultPendingCat = m.catIdx
    if not Lv_PinConfigured()
        Lv_PinShowCreate("")
    else
        Lv_PinShowVerify("")
    end if
end sub

sub Lv_PinShowCreate(msg as string)
    m.pinMode = "create"
    text = "Escribe un PIN de 4 dígitos para proteger este contenido."
    if msg <> "" then text = msg
    Lv_ShowKeyboard("pin_create", "Contenido +18 — Crear PIN", text, ["Aceptar", "Cancelar"], "")
end sub

sub Lv_PinShowCreateConfirm(msg as string)
    m.pinMode = "create_confirm"
    text = "Repite el PIN de 4 dígitos."
    if msg <> "" then text = msg
    Lv_ShowKeyboard("pin_create_confirm", "Contenido +18 — Confirmar PIN", text, ["Aceptar", "Cancelar"], "")
end sub

sub Lv_PinShowVerify(msg as string)
    remain = Lv_PinLockRemaining()
    if remain > 0
        Lv_Message(L("PIN bloqueado"), L("Demasiados intentos. Espera ") + remain.ToStr() + L(" segundos."))
        return
    end if
    m.pinMode = "verify"
    text = "Ingresa tu PIN de 4 dígitos."
    if msg <> "" then text = msg
    Lv_ShowKeyboard("pin_verify", "Contenido +18", text, ["Aceptar", "Cancelar"], "")
end sub

sub Lv_PinCreateNext(typed as string)
    if not Lv_IsPinText(typed)
        Lv_PinShowCreate("El PIN debe tener 4 dígitos.")
        return
    end if
    m.pinEntry1 = typed
    Lv_PinShowCreateConfirm("")
end sub

sub Lv_PinConfirmNext(typed as string)
    if not Lv_IsPinText(typed)
        Lv_PinShowCreateConfirm("El PIN debe tener 4 dígitos.")
        return
    end if
    if typed <> m.pinEntry1
        m.pinEntry1 = ""
        Lv_PinShowCreate("Los PIN no coinciden. Crea el PIN de nuevo.")
        return
    end if
    reg = Lv_Reg()
    reg.Write("pin", typed)
    reg.Flush()
    m.pinEntry1 = ""
    Lv_PinClearFails()
    Lv_UnlockAndOpenPending()
end sub

sub Lv_PinVerifyNext(typed as string)
    if not Lv_IsPinText(typed)
        Lv_PinShowVerify("El PIN debe tener 4 dígitos.")
        return
    end if
    if Lv_PinLockRemaining() > 0
        Lv_PinShowVerify("")
        return
    end if
    reg = Lv_Reg()
    saved = Lv_SafeStr(reg.Read("pin"))
    if typed = saved
        Lv_PinClearFails()
        Lv_UnlockAndOpenPending()
    else
        remain = Lv_PinFail()
        if remain > 0
            Lv_Message(L("PIN bloqueado"), L("Demasiados intentos. Espera ") + remain.ToStr() + L(" segundos."))
        else
            Lv_PinShowVerify("PIN incorrecto. Inténtalo nuevamente.")
        end if
    end if
end sub

function Lv_PinLockRemaining() as integer
    reg = Lv_Reg()
    raw = Lv_SafeStr(reg.Read("lock_until"))
    if raw = "" then return 0
    lockUntil = raw.ToInt()
    if lockUntil <= 0 then return 0
    remain = lockUntil - Lv_NowSeconds()
    if remain <= 0
        reg.Delete("lock_until")
        reg.Delete("failed_count")
        reg.Flush()
        return 0
    end if
    return remain
end function

function Lv_PinFail() as integer
    reg = Lv_Reg()
    fails = Lv_SafeStr(reg.Read("failed_count")).ToInt()
    fails = fails + 1
    if fails >= 5
        reg.Write("lock_until", (Lv_NowSeconds() + 30).ToStr())
        reg.Write("failed_count", "0")
        reg.Flush()
        return Lv_PinLockRemaining()
    end if
    reg.Write("failed_count", fails.ToStr())
    reg.Flush()
    return 0
end function

sub Lv_PinClearFails()
    reg = Lv_Reg()
    reg.Delete("failed_count")
    reg.Delete("lock_until")
    reg.Flush()
end sub

sub Lv_UnlockAndOpenPending()
    m.adultUnlocked = true
    idx = m.adultPendingIdx
    cat = m.adultPendingCat
    context = m.pinContext
    m.pinContext = ""
    m.adultPendingIdx = -1
    m.adultPendingCat = -1
    m.pinMode = ""
    m.top.SetFocus(true)
    if context = "fullchannel"
        if idx >= 0 and idx < m.items.Count()
            Lv_PlayChannel(idx, true)
        end if
        return
    end if
    if context = "fullcategory"
        if cat >= 0 and cat < m.categories.Count()
            m.catIdx = cat
            m.savedLiveCatIdx = cat
            Lv_LoadCategoryItems()
            m.fullPanelMode = "channels"
            m.fullPanelWaiting = false
            if m.fullPanelPositions.DoesExist(cat.ToStr())
                m.fullPanelCursor = m.fullPanelPositions[cat.ToStr()]
            else
                m.fullPanelCursor = 0
            end if
            if m.fullPanelCursor < 0 then m.fullPanelCursor = 0
            if m.fullPanelCursor > m.items.Count() - 1 then m.fullPanelCursor = m.items.Count() - 1
            Lv_CalcFullPanelWidth("channels")
            Lv_RenderFullPanel()
        end if
        return
    end if
    if cat < 0 then cat = m.catIdx
    if cat >= 0 and cat < m.categories.Count()
        m.catIdx = cat
        m.savedLiveCatIdx = cat
        m.gridState = "ready"
        m.region = "grid"
        m.gridIdx = 0
        m.rowOffset = 0
        Lv_LoadCategoryItems()
        Lv_SyncPlayingIdx()
        Lv_RenderBrowser()
        Lv_RenderCats()
    end if
end sub

sub Lv_PinCancel()
    m.pinContext = ""
    m.adultPendingIdx = -1
    m.adultPendingCat = -1
    m.pinMode = ""
    m.pinEntry1 = ""
    m.top.SetFocus(true)
    if m.liveFullscreen
        if m.fullPanelMode = "loading"
            m.fullPanelMode = "channels"
            m.fullPanelCursor = m.gridIdx
            Lv_CalcFullPanelWidth("channels")
        end if
        Lv_RenderFullPanel()
        return
    end if
    if m.gridState = "locked"
        m.catIdx = m.savedLiveCatIdx
        m.liveCatCursor = m.catIdx
        m.region = "grid"
        m.gridIdx = 0
        m.rowOffset = 0
        Lv_LoadCategoryItems()
        Lv_SyncPlayingIdx()
    end if
    Lv_RenderBrowser()
    Lv_RenderCats()
end sub

' ---------------------------------------------------------------
' Panel a pantalla completa: abrir / cerrar / elegir sección
' ---------------------------------------------------------------
sub Lv_OpenFullPanel()
    m.fullPanelStarFocus = false
    m.fullPanelStarArm = false
    if m.items.Count() > 0
        m.fullPanelMode = "channels"
        Lv_CalcFullPanelWidth("channels")
        m.fullPanelCursor = m.gridIdx
        if m.fullPanelCursor < 0 then m.fullPanelCursor = 0
        if m.fullPanelCursor > m.items.Count() - 1 then m.fullPanelCursor = m.items.Count() - 1
    else
        ' Sin canales no hay panel de categorías: se queda en canales (vacío).
        m.fullPanelMode = "channels"
        Lv_CalcFullPanelWidth("channels")
        m.fullPanelCursor = 0
    end if
    Lv_RenderFullPanel()
end sub

sub Lv_CloseFullPanel()
    m.fullPanelMode = ""
    m.fullPanelStarFocus = false
    m.fullPanelStarArm = false
    Lv_RenderFullPanel()
end sub


sub Lv_MoveFullPanelCursor(key as string)
    if m.fullPanelMode = "channels"
        n = m.items.Count()
    else
        n = m.categories.Count()
    end if
    if n = 0 then return
    m.fullPanelStarFocus = false
    m.fullPanelStarArm = false
    if key = "up"
        m.fullPanelCursor = m.fullPanelCursor - 1
        if m.fullPanelCursor < 0
            if m.holdRepeat then m.fullPanelCursor = 0 else m.fullPanelCursor = n - 1
        end if
    else
        m.fullPanelCursor = m.fullPanelCursor + 1
        if m.fullPanelCursor >= n
            if m.holdRepeat then m.fullPanelCursor = n - 1 else m.fullPanelCursor = 0
        end if
    end if
    if m.pw <> invalid and m.pw.mode = m.fullPanelMode and m.pw.count = n
        Lv_PWMove()
    else
        Lv_RenderFullPanel()
    end if
end sub

sub Lv_FullPanelRight()
    if m.fullPanelMode <> "channels" then return
    if not m.fullPanelStarArm and not m.fullPanelStarFocus
        m.fullPanelStarArm = true
    else if m.fullPanelStarArm
        m.fullPanelStarArm = false
        m.fullPanelStarFocus = true
    end if
    Lv_RenderFullPanel()
end sub

' ---------------------------------------------------------------
' Teclas
' ---------------------------------------------------------------
function onKeyEvent(key as string, press as boolean) as boolean
    if key = "up" or key = "down"
        if not press
            Lv_HoldStop()
            return true
        end if
        if m.holdActive and m.holdKey = key then return true
        if m.global <> invalid and m.global.hasField("activity") then m.global.activity = true
        handled = Lv_HandleVertical(key)
        if Lv_HoldEligible() then Lv_HoldStart(key)
        return handled
    end if
    if not press then return false
    Lv_HoldStop()
    if m.global <> invalid and m.global.hasField("activity") then m.global.activity = true
    ' Teclado externo / app Roku del celular: al escribir una letra se abre "Buscar canal" con ese caracter.
    if Left(LCase(key), 4) = "lit_"
        if Lv_QuickSearch(Mid(key, 5)) then return true
    end if
    if key = "back"
        return Lv_HandleBack()
    end if
    if key = "OK"
        return Lv_HandleOK()
    end if
    if key = "left" or key = "right"
        return Lv_HandleHorizontal(key)
    end if
    if key = "options"
        if m.liveFullscreen and m.fullPanelMode = "channels"
            Lv_ToggleFullPanelFav()
            return true
        end if
        if m.region = "grid"
            Lv_ToggleFav()
            return true
        end if
        return true
    end if
    if key = "play"
        if m.liveFullscreen then Lv_ShowOsd()
        return true
    end if
    if key = "channelup"
        if m.items.Count() > 1
            idx = m.gridIdx + 1
            if idx >= m.items.Count() then idx = 0
            Lv_PlayChannel(idx, m.liveFullscreen)
        end if
        return true
    end if
    if key = "channeldown"
        if m.items.Count() > 1
            idx = m.gridIdx - 1
            if idx < 0 then idx = m.items.Count() - 1
            Lv_PlayChannel(idx, m.liveFullscreen)
        end if
        return true
    end if
    return false
end function

function Lv_HandleVertical(key as string) as boolean
    if m.liveFullscreen
        if m.fullPanelMode <> ""
            Lv_MoveFullPanelCursor(key)
            return true
        end if
        if key = "up"
            Lv_RequestFullLiveChannel(m.gridIdx - 1)
        else
            Lv_RequestFullLiveChannel(m.gridIdx + 1)
        end if
        return true
    end if
    if m.region = "grid"
        m.liveFavFocus = false
        m.liveFavArm = false
        m.liveFavJustRemoved = false
        if m.items.Count() = 0 then return true
        if key = "up"
            m.gridIdx = m.gridIdx - 1
            if m.gridIdx < 0
                if m.holdRepeat then m.gridIdx = 0 else m.gridIdx = m.items.Count() - 1
            end if
        else
            m.gridIdx = m.gridIdx + 1
            if m.gridIdx >= m.items.Count()
                if m.holdRepeat then m.gridIdx = m.items.Count() - 1 else m.gridIdx = 0
            end if
        end if
        Lv_EnsureVisible()
        ' Solo mover el foco: no recrear los logos ni tocar el Video.
        Lv_UpdateFocusOnly()
        return true
    end if
    if m.region = "catsbar"
        if key = "down"
            ' Bajar a la sección inferior (agregar listas / renglón de listas).
            m.region = "lists"
            m.listRow = 1
            m.addBtnIdx = 0
            Lv_RenderBrowser()
        else
            m.region = "preview"
            Lv_RenderBrowser()
        end if
        return true
    end if
    if m.region = "lists"
        if key = "up"
            if m.listRow = 1
                ' Carrusel vertical: ARRIBA da la vuelta (del primero al último).
                if m.playlists <> invalid and m.playlists.Count() > 0
                    if m.listCursor > 0
                        m.listCursor = m.listCursor - 1
                    else
                        m.listCursor = m.playlists.Count() - 1
                    end if
                    Lv_EnsureListVisible()
                end if
            else
                m.region = "catsbar"
                m.catBtnIdx = 0
                m.stripCursor = m.catIdx
            end if
        else
            if m.listRow = 0
                m.listRow = 1
                if m.playlists <> invalid and m.listCursor > m.playlists.Count() - 1 then m.listCursor = m.playlists.Count() - 1
                if m.listCursor < 0 then m.listCursor = 0
            else
                ' Carrusel vertical: ABAJO da la vuelta (del último al primero).
                if m.playlists <> invalid and m.playlists.Count() > 0
                    if m.listCursor < m.playlists.Count() - 1
                        m.listCursor = m.listCursor + 1
                    else
                        m.listCursor = 0
                    end if
                    Lv_EnsureListVisible()
                end if
            end if
        end if
        Lv_RenderBrowser()
        return true
    end if
    if m.region = "preview"
        if key = "down"
            m.region = "catsbar"
            m.catBtnIdx = 0
            m.stripCursor = m.catIdx
            Lv_RenderBrowser()
        end if
        return true
    end if
    return false
end function

function Lv_HandleHorizontal(key as string) as boolean
    if m.liveFullscreen then return Lv_HandleFullscreenKey(key)
    if m.region = "grid"
        if key = "right"
            if not m.liveFavArm and not m.liveFavFocus
                m.liveFavArm = true
                m.liveFavJustRemoved = false
            else if m.liveFavArm
                m.liveFavArm = false
                m.liveFavFocus = true
            end if
            Lv_RenderBrowser()
        else
            ' IZQUIERDA: de la lista de canales al botón con el nombre de la lista.
            m.liveFavArm = false
            m.liveFavFocus = false
            m.region = "lists"
            m.listRow = 1
            idx = Lv_PlaylistIndexById(m.currentListId)
            if idx >= 0 then m.listCursor = idx
            Lv_RenderBrowser()
        end if
        return true
    end if
    if m.region = "catsbar"
        ' Solo 2 botones: 0 = FAVORITOS, 1 = BUSCAR CANAL.
        ' Izquierda en FAVORITOS vuelve a la lista de canales.
        if key = "left"
            if m.catBtnIdx > 0
                m.catBtnIdx = m.catBtnIdx - 1
                Lv_RenderBrowser()
            else
                m.region = "grid"
                Lv_RenderBrowser()
            end if
        else
            if m.catBtnIdx < 1 then m.catBtnIdx = m.catBtnIdx + 1
            Lv_RenderBrowser()
        end if
        return true
    end if
    if m.region = "preview"
        if key = "left"
            m.top.back = true
        else
            m.region = "grid"
            Lv_RenderBrowser()
        end if
        return true
    end if
    if m.region = "lists"
        if m.listRow = 0
            if key = "left"
                if m.addBtnIdx > 0 then m.addBtnIdx = m.addBtnIdx - 1
            else
                if m.addBtnIdx < 1 then m.addBtnIdx = m.addBtnIdx + 1
            end if
        else
            ' Botón de la lista: DERECHA pasa a la lista de canales; IZQ sube a los
            ' botones de agregar (ARRIBA/ABAJO da la vuelta en carrusel).
            if key = "left"
                m.region = "catsbar"
                m.catBtnIdx = 0
                m.stripCursor = m.catIdx
            else
                m.liveFavArm = false
                m.liveFavFocus = false
                m.region = "grid"
            end if
        end if
        Lv_RenderBrowser()
        return true
    end if
    return false
end function


function Lv_HandleOK() as boolean
    if m.liveFullscreen then return Lv_HandleFullscreenKey("OK")
    if m.region = "grid"
        if m.gridState = "locked"
            if m.adultUnlocked
                Lv_LoadCategoryItems()
                Lv_RenderBrowser()
            else
                m.adultPendingCat = m.catIdx
                m.adultPendingIdx = -1
                m.pinContext = ""
                Lv_PinDispatch()
            end if
            return true
        end if
        if m.gridState = "error"
            Lv_ResumeLastLive()
            return true
        end if
        if m.items.Count() = 0 then return true
        if m.liveFavFocus
            Lv_ToggleFav()
            return true
        end if
        if m.playing <> invalid and m.livePlayingIdx = m.gridIdx
            Lv_GoFullscreen()
            return true
        end if
        Lv_PlayChannel(m.gridIdx, false)
        return true
    end if
    if m.region = "catsbar"
        ' Solo 2 botones: 0 = FAVORITOS, 1 = BUSCAR CANAL.
        if m.catBtnIdx = 0
            Lv_ToggleLiveFavs()
        else
            Lv_ShowChannelSearchDialog()
        end if
        return true
    end if
    if m.region = "preview"
        if m.playing <> invalid
            Lv_GoFullscreen()
        else if m.items.Count() > 0
            Lv_PlayChannel(m.gridIdx, false)
        end if
        return true
    end if
    if m.region = "lists"
        if m.listRow = 0
            if m.addBtnIdx = 0
                Lv_AddListByUrl()
            else
                Lv_AddUserXtream()
            end if
        else
            if m.playlists <> invalid and m.listCursor >= 0 and m.listCursor < m.playlists.Count()
                m.autoPlayAfterLoad = true
                Lv_LoadPlaylist(m.playlists[m.listCursor])
            end if
        end if
        return true
    end if
    return false
end function

function Lv_HandleBack() as boolean
    ' ATRÁS sale del aviso de lista vacía / error (y de cualquier mensaje).
    if m.errorBox <> invalid and m.errorBox.visible
        m.errorBox.visible = false
        return true
    end if
    if m.liveFullscreen then return Lv_HandleFullscreenKey("back")
    if m.region = "grid"
        if m.liveFavsOnly
            Lv_ToggleLiveFavs()
            return true
        end if
        if m.liveAllItems <> invalid
            m.items = m.liveAllItems
            m.liveAllItems = invalid
            m.searchTerm = ""
            m.gridIdx = 0
            m.rowOffset = 0
            if m.items.Count() = 0 then m.gridState = "empty" else m.gridState = "ready"
            Lv_SyncPlayingIdx()
            Lv_RenderBrowser()
            return true
        end if
        ' ATRÁS desde la lista de canales: a la pantalla del canal que suena.
        m.liveFavArm = false
        m.liveFavFocus = false
        m.region = "preview"
        Lv_RenderBrowser()
        return true
    end if
    if m.region = "catsbar"
        m.top.back = true
        return true
    end if
    if m.region = "lists"
        ' Sin lista por defecto: ATRÁS vuelve directo a los botones.
        m.region = "catsbar"
        m.catBtnIdx = 0
        m.stripCursor = m.catIdx
        Lv_RenderBrowser()
        return true
    end if
    if m.region = "preview"
        m.top.back = true
        return true
    end if
    return false
end function

function Lv_HandleFullscreenKey(key as string) as boolean
    if m.fullPanelMode <> ""
        if key = "back"
            m.fullPanelStarFocus = false
            m.fullPanelStarArm = false
            ' Sin categorías: ATRÁS desde canales cierra el panel directo.
            Lv_CloseFullPanel()
            return true
        end if
        if m.fullPanelMode = "loading" then return true
        if m.fullPanelMode = "channels" and m.fullPanelStarFocus
            if key = "left"
                m.fullPanelStarFocus = false
                m.fullPanelStarArm = false
                Lv_RenderFullPanel()
            else if key = "up" or key = "down"
                m.fullPanelStarFocus = false
                m.fullPanelStarArm = false
                Lv_MoveFullPanelCursor(key)
            else if key = "OK" or key = "options"
                Lv_ToggleFullPanelFav()
            end if
            return true
        end if
        if key = "up" or key = "down"
            Lv_MoveFullPanelCursor(key)
            return true
        end if
        if key = "right" and m.fullPanelMode = "channels"
            Lv_FullPanelRight()
            return true
        end if
        if key = "left"
            m.fullPanelStarArm = false
            m.fullPanelStarFocus = false
            Lv_RenderFullPanel()
            return true
        end if
        if key = "options" and m.fullPanelMode = "channels"
            Lv_ToggleFullPanelFav()
            return true
        end if
        if key = "OK"
            if m.catIdx >= 0 then m.fullPanelPositions[m.catIdx.ToStr()] = m.fullPanelCursor
            Lv_CloseFullPanel()
            Lv_PlayChannel(m.fullPanelCursor, true)
            return true
        end if
        return true
    end if
    if key = "up"
        Lv_RequestFullLiveChannel(m.gridIdx - 1)
    else if key = "down"
        Lv_RequestFullLiveChannel(m.gridIdx + 1)
    else if key = "OK"
        Lv_OpenFullPanel()
    else if key = "back"
        Lv_ExitFullscreen()
    else
        Lv_ShowOsd()
    end if
    return true
end function

' ---------------------------------------------------------------
' Mantener pulsado arriba/abajo (primer repeat a los 380 ms,
' luego cada 60 ms; sin wrap circular mientras se mantiene)
' ---------------------------------------------------------------
sub Lv_HoldStart(key as string)
    if m.holdTimer = invalid then return
    m.holdKey = key
    m.holdActive = true
    m.holdSpan.Mark()
    m.holdTimer.control = "stop"
    m.holdTimer.control = "start"
end sub

sub Lv_HoldStop()
    m.holdActive = false
    m.holdKey = ""
    m.holdRepeat = false
    if m.holdTimer <> invalid then m.holdTimer.control = "stop"
end sub

function Lv_HoldEligible() as boolean
    if m.liveFullscreen then return m.fullPanelMode <> ""
    if m.region = "grid" or m.region = "cats" or m.region = "catsbar" or m.region = "preview" then return true
    return false
end function

sub Lv_OnHoldTick()
    if not m.holdActive or not Lv_HoldEligible() or not m.top.IsInFocusChain()
        Lv_HoldStop()
        return
    end if
    elapsed = m.holdSpan.TotalMilliseconds()
    if elapsed > 60000
        Lv_HoldStop()
        return
    end if
    if elapsed < 380 then return
    m.holdRepeat = true
    Lv_HandleVertical(m.holdKey)
    m.holdRepeat = false
end sub

' ---------------------------------------------------------------
' Diálogos de mensaje
' ---------------------------------------------------------------
sub Lv_Message(title as string, text as string)
    scene = m.top.getScene()
    if scene = invalid then return
    if scene.dialog <> invalid then return
    m.dlgKind = "message"
    dlg = CreateObject("roSGNode", "Dialog")
    dlg.title = title
    dlg.message = [text]
    dlg.buttons = [L("Aceptar")]
    dlg.observeFieldScoped("buttonSelected", "Lv_OnDlgButton")
    dlg.observeFieldScoped("wasClosed", "Lv_OnDlgClosed")
    scene.dialog = dlg
end sub

sub Lv_OnDlgButton()
    scene = m.top.getScene()
    if scene = invalid then return
    dlg = scene.dialog
    if dlg = invalid then return
    dlg.close = true
end sub

sub Lv_OnDlgClosed(event as object)
    closed = event.getRoSGNode()
    scene = m.top.getScene()
    if scene = invalid then return
    current = scene.dialog
    if current <> invalid and closed <> invalid and not current.isSameNode(closed) then return
    scene.dialog = invalid
    m.top.setFocus(true)
end sub

' ---------------------------------------------------------------
' Apagado (al salir de TV en vivo)
' ---------------------------------------------------------------
sub Lv_StopAll()
    m.holdTimer.control = "stop"
    m.holdActive = false
    m.osdTimer.control = "stop"
    m.recTimer.control = "stop"
    m.zapTimer.control = "stop"
    m.zapping = false
    Lv_StopVideo()
    Lv_RecoveryCancel()
    Lv_CancelListFetch()
    m.listRow = 1
    m.addBtnIdx = 0
    m.liveFullscreen = false
    m.fullPanelMode = ""
    m.fullPanelStarFocus = false
    m.fullPanelStarArm = false
    m.adultUnlocked = false
    m.region = "grid"
    m.osd.visible = false
    m.loading.visible = false
    m.errorBox.visible = false
    m.catsOverlay.visible = false
    m.fullPanel.visible = false
    if m.kbDlg <> invalid
        m.kbDlg.close = true
        m.kbDlg = invalid
    end if
end sub
