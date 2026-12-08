sub init()
    m.title = m.top.FindNode("m3uTitle")
    m.hint = m.top.FindNode("m3uHint")
    m.hintBottom = m.top.FindNode("m3uHintBottom")
    m.hintLine = m.top.FindNode("m3uHintLine")
    m.rows = m.top.FindNode("m3uRows")
    m.playlists = M3uLoadSaved()
    m.favorites = M3uLoadFavorites()
    m.channels = []
    m.region = "lists"
    m.focus = 0
    m.offset = 0
    m.showingFavorites = false
    m.playlistName = ""
    m.task = invalid
    m.taskMode = ""
    m.pendingUrl = ""
    m.selectedPlaylist = -1
    m.lastUrl = ""
    m.listUa = ""
    m.starFocus = false
    m.trashFocus = false
    m.rightCount = 0
    m.justRemoved = false
    m.searchFocus = false
    m.searchQuery = ""
    m.searchOrigin = ""
    m.gridMode = false
    m.gridRow0 = 0
    m.fontCache = {}
    m.baseChannels = []
    m.rowY0 = 0
    m.allChannels = []
    m.sections = []
    m.cats = []
    m.curKind = ""
    m.curKindLabel = ""
    m.catTitle = ""
    m.lastKindIdx = 0
    m.lastCatIdx = 0
    m.kindsSkipped = true
    m.catsSkipped = true
    m.showGroup = false
    m.serverFocus = false
    m.formOpen = false
    m.formIdx = 0
    m.srvServer = ""
    m.srvUser = ""
    m.srvPass = ""
    m.fieldDialog = invalid
    m.fieldIdx = 0
    m.nonAscii = CreateObject("roRegex", "[^\x00-\x7F]", "")
    m.accFrom = ["á","à","ä","â","ã","Á","À","Ä","Â","Ã","é","è","ë","ê","É","È","Ë","Ê","í","ì","ï","î","Í","Ì","Ï","Î","ó","ò","ö","ô","õ","Ó","Ò","Ö","Ô","Õ","ú","ù","ü","û","Ú","Ù","Ü","Û","ñ","Ñ"]
    m.accTo   = ["a","a","a","a","a","a","a","a","a","a","e","e","e","e","e","e","e","e","i","i","i","i","i","i","i","i","o","o","o","o","o","o","o","o","o","o","u","u","u","u","u","u","u","u","n","n"]
    m.railW = 1450
    m.watchdog = m.top.FindNode("m3uWatchdog")
    if m.watchdog <> invalid then m.watchdog.ObserveField("fire", "OnM3uWatchdog")
    bgInit = m.top.FindNode("m3uBg")
    if bgInit <> invalid then bgInit.uri = "pkg:/images/bg_live_dark.jpg"
    m.liveIcon = m.top.FindNode("m3uLiveIcon")
    m.iconBlink = m.top.FindNode("m3uIconBlink")
    m.iconBlinkOn = true
    if m.liveIcon <> invalid then m.liveIcon.blendColor = "0x00D95AFF"
    if m.iconBlink <> invalid then
        m.iconBlink.ObserveField("fire", "M3uBlinkLiveIcon")
        m.iconBlink.control = "start"
    end if
    M3uApplyColors()
    RenderM3u()
end sub

sub M3uBlinkLiveIcon()
    if m.liveIcon = invalid then return
    m.iconBlinkOn = not m.iconBlinkOn
    if m.iconBlinkOn then
        m.liveIcon.opacity = 1.0
    else
        m.liveIcon.opacity = 0.2
    end if
end sub

sub ApplyTheme()
    bg = m.top.FindNode("m3uBg")
    if bg <> invalid then bg.uri = "pkg:/images/bg_live_dark.jpg"
    M3uApplyColors()
    RenderM3u()
end sub

' Letras y capa de sombra del apartado según el tema.
sub M3uApplyColors()
    if m.title <> invalid then m.title.color = ThemeTextRgb() + "FF"
    if m.hint <> invalid then m.hint.color = ThemeTextSoftRgb() + "FF"
    if m.hintBottom <> invalid then m.hintBottom.color = ThemeTextSoftRgb() + "FF"
    if m.hintLine <> invalid then m.hintLine.color = ThemeAccentRgb() + "FF"
    shade = m.top.FindNode("m3uShade")
    if shade <> invalid then shade.color = ThemeShadeColor()
end sub

function HandleKey(key as String) as Boolean
    noWrap = false
    if key = "upHold"
        key = "up"
        noWrap = true
    else if key = "downHold"
        key = "down"
        noWrap = true
    end if
    if m.task <> invalid
        ' Mientras se descarga la lista solo se permite cancelar.
        if key = "back"
            M3uCancelFetch()
            RenderM3u()
        end if
        return true
    end if

    if m.formOpen then return M3uFormKey(key)
    if M3uIsGrid() and key <> "back"
        if M3uGridKey(key) then return true
    end if

    if key = "up" or key = "down"
        m.serverFocus = false
        m.starFocus = false
        m.trashFocus = false
        m.rightCount = 0
        if key = "up"
            if M3uHasSearch() and m.searchFocus
                ' Desde el botón Buscar, arriba salta al último elemento.
                if not noWrap and M3uMaxIndex() >= 0
                    m.searchFocus = false
                    m.focus = M3uMaxIndex()
                end if
            else if M3uHasSearch() and m.focus = 0
                ' Un clic hacia arriba en el primer elemento sube al botón Buscar.
                m.searchFocus = true
            else if m.focus > 0
                m.focus = m.focus - 1
            else if not noWrap
                ' Primera fila: arriba salta a la última.
                m.focus = M3uMaxIndex()
            end if
        else
            if m.searchFocus
                if M3uMaxIndex() >= 0
                    m.searchFocus = false
                    m.focus = 0
                    m.offset = 0
                end if
            else
                maxIndex = M3uMaxIndex()
                if m.focus < maxIndex
                    m.focus = m.focus + 1
                else if not noWrap
                    ' Última fila: abajo vuelve a la primera (en canales, el botón Buscar canal).
                    m.focus = 0
                    m.offset = 0
                    if M3uHasSearch() then m.searchFocus = true
                end if
            end if
        end if
        m.justRemoved = false
        RenderM3u()
        return true
    else if key = "right"
        ' Igual que TV en vivo: dos clics a la derecha llegan al icono del final de la fila.
        if m.region = "channels"
            if m.focus >= 0 and m.focus < m.channels.Count() and not m.starFocus and not m.searchFocus
                m.rightCount = m.rightCount + 1
                if m.rightCount >= 2
                    m.starFocus = true
                    m.justRemoved = false
                    m.rightCount = 0
                    RenderM3u()
                end if
            end if
        else if m.region <> "lists"
            m.rightCount = 0
        else if m.focus = 0
            ' Primer renglón dividido: derecha pasa de "Agregar lista por URL" a "Agregar servidor".
            if not m.serverFocus
                m.serverFocus = true
                RenderM3u()
            end if
        else if m.focus >= 2 and m.focus <= m.playlists.Count() + 1 and not m.trashFocus
            m.rightCount = m.rightCount + 1
            if m.rightCount >= 2
                m.trashFocus = true
                m.rightCount = 0
                RenderM3u()
            end if
        end if
        return true
    else if key = "back" or key = "left"
        if m.starFocus or m.trashFocus or m.serverFocus
            m.starFocus = false
            m.trashFocus = false
            m.serverFocus = false
            m.rightCount = 0
            RenderM3u()
            return true
        end if
        m.rightCount = 0
        if m.region = "channels"
            m.searchFocus = false
            m.searchQuery = ""
            if m.searchOrigin = "sections"
                m.searchOrigin = ""
                M3uGoSections()
            else if m.searchOrigin = "categories"
                m.searchOrigin = ""
                m.region = "categories"
                m.focus = m.lastCatIdx
                m.offset = 0
                m.channels = []
                m.baseChannels = []
                RenderM3u()
            else if m.showingFavorites
                M3uGoLists()
                m.focus = 1
                RenderM3u()
            else if not m.catsSkipped and m.cats.Count() > 0
                m.region = "categories"
                m.focus = m.lastCatIdx
                m.offset = 0
                m.channels = []
                m.baseChannels = []
                RenderM3u()
            else if not m.kindsSkipped
                M3uGoSections()
            else
                M3uGoLists()
            end if
            return true
        else if m.region = "categories"
            if not m.kindsSkipped
                M3uGoSections()
            else
                M3uGoLists()
            end if
            return true
        else if m.region = "sections"
            M3uGoLists()
            return true
        end if
        return false
    else if key = "options"
        ' Tecla * sobre una lista guardada: menu para cambiar el apodo o borrarla.
        if m.region = "lists" and m.focus >= 2 and m.focus <= m.playlists.Count() + 1
            M3uAskListOptions(m.focus - 2)
        end if
        return true
    else if key = "OK" or key = "play"
        m.rightCount = 0
        if m.region = "channels"
            if m.searchFocus
                M3uAskSearch()
            else if m.starFocus
                M3uToggleFavorite(m.focus)
            else
                M3uPlayChannel(m.focus)
            end if
        else if m.region = "sections"
            if m.searchFocus then M3uAskSearch() else M3uOpenKind(m.focus)
        else if m.region = "categories"
            if m.searchFocus then M3uAskSearch() else M3uOpenCategory(m.focus)
        else if m.trashFocus
            M3uDeletePlaylist(m.focus - 2)
        else if m.focus = 0
            if m.serverFocus
                M3uOpenForm()
            else
                M3uAskUrl()
            end if
        else if m.focus = 1
            M3uShowFavorites()
        else
            index = m.focus - 2
            if index >= 0 and index < m.playlists.Count()
                m.selectedPlaylist = index
                M3uStartFetch(SafeStr(m.playlists[index].url), "open")
            end if
        end if
        return true
    end if
    return true
end function

sub M3uDeletePlaylist(index as Integer)
    m.trashFocus = false
    m.rightCount = 0
    if index < 0 or index >= m.playlists.Count() then return
    m.playlists.Delete(index)
    M3uSaveSaved()
    m.focus = index + 1
    if m.focus > m.playlists.Count() + 1 then m.focus = m.playlists.Count() + 1
    if m.focus < 0 then m.focus = 0
    RenderM3u()
end sub

function M3uLoadSaved() as Object
    ' TV en vivo inicia sin listas precargadas.
    ' Se conserva la función de agregar listas manualmente.
    list = []
    reg = CreateObject("roRegistrySection", "alexuper_m3u")
    reg.Write("playlists", FormatJson(list))
    reg.Write("nuvioM3uOnlyMexicoLists", "1")
    reg.Flush()
    return list
end function

sub M3uSaveSaved()
    reg = CreateObject("roRegistrySection", "alexuper_m3u")
    reg.Write("playlists", FormatJson(m.playlists))
    reg.Flush()
end sub

function M3uLoadFavorites() as Object
    reg = CreateObject("roRegistrySection", "alexuper_m3u")
    ' Retirar los canales favoritos precargados junto con las listas M3U del paquete.
    if reg.Read("mexicoFavoritesSeeded") <> "2"
        reg.Write("favorites", "[]")
        reg.Write("mexicoFavoritesSeeded", "2")
        reg.Flush()
    end if
    raw = reg.Read("favorites")
    data = []
    if raw <> invalid and raw <> ""
        parsed = ParseJson(raw)
        if parsed <> invalid and Type(parsed) = "roArray"
            for each oldFavorite in parsed
                root = M3uCopyFavorite(oldFavorite)
                if SafeStr(root.url) <> "" then data.Push(root)
                oldBackups = oldFavorite.backups
                if oldBackups <> invalid
                    for each oldBackup in oldBackups
                        backupRow = M3uCopyFavorite(oldBackup)
                        if SafeStr(backupRow.url) <> "" then data.Push(backupRow)
                    end for
                end if
            end for
        end if
    end if
    return data
end function

function M3uCopyFavorite(source as Object) as Object
    row = { name: SafeStr(source.name), url: SafeStr(source.url), logo: SafeStr(source.logo), group: SafeStr(source.group), playlistName: SafeStr(source.playlistName) }
    if SafeStr(source.ua) <> "" then row.ua = SafeStr(source.ua)
    if SafeStr(source.referer) <> "" then row.referer = SafeStr(source.referer)
    return row
end function

sub M3uSaveFavorites()
    reg = CreateObject("roRegistrySection", "alexuper_m3u")
    reg.Write("favorites", FormatJson(m.favorites))
    reg.Flush()
end sub

sub RenderM3u()
    if m.rows = invalid then return
    m.rows.RemoveChildren(m.rows.GetChildren(-1, 0))
    m.railW = 1450

    if m.region = "channels"
        if m.showingFavorites
            m.title.text = "MIS CANALES FAVORITOS"
            m.hint.text = "OK: reproducir   ·   Derecha x2 + OK: quitar favorito   ·   BACK: listas"
        else
            m.title.text = m.catTitle
            m.hint.text = "OK: reproducir   ·   Derecha x2 + OK: favorito   ·   BACK: listas"
        end if
        total = m.channels.Count()
        m.hint.text = "ARRIBA: buscar   ·   OK: reproducir   ·   Derecha x2 + OK: favorito   ·   BACK: volver"
        if m.showingFavorites then m.hint.text = "ARRIBA: buscar   ·   OK: reproducir   ·   Derecha x2 + OK: quitar favorito   ·   BACK: listas"
        if M3uIsGrid() then m.hint.text = "ARRIBA: buscar   ·   OK: reproducir   ·   Tecla *: favorito   ·   BACK: volver"
    else if m.region = "sections"
        m.title.text = UCase(m.playlistName)
        m.hint.text = "ARRIBA: buscar   ·   Elige qué quieres ver   ·   OK: abrir   ·   BACK: listas"
        total = m.sections.Count()
    else if m.region = "categories"
        m.title.text = m.curKindLabel + "   ·   " + UCase(m.playlistName)
        m.hint.text = "ARRIBA: buscar   ·   Categorías del servidor   ·   OK: abrir   ·   BACK: volver"
        total = m.cats.Count()
    else
        m.title.text = "LISTAS M3U"
        m.hint.text = "OK: abrir   ·   Atrás: salir"
        total = m.playlists.Count() + 2
    end if

    if m.hintBottom <> invalid then m.hintBottom.text = M3uBottomText()

    visibleCount = 7
    m.rowY0 = 0
    if M3uHasSearch()
        visibleCount = 6
        m.rowY0 = 96
        M3uRenderSearchButton()
        if M3uIsGrid()
            M3uRenderGrid()
            return
        end if
    end if
    if m.focus < m.offset then m.offset = m.focus
    if m.focus >= m.offset + visibleCount then m.offset = m.focus - visibleCount + 1

    for row = 0 to visibleCount - 1
        index = m.offset + row
        if index >= total then exit for
        focused = (index = m.focus)
        if M3uHasSearch() and m.searchFocus then focused = false

        bg = m.rows.CreateChild("Rectangle")
        bg.translation = [0, M3uRowY(row)]
        bg.width = m.railW
        bg.height = 96
        if focused
            bg.color = (ThemeRowFocusRgb() + "FF")
        else
            bg.color = "0x00000000"
        end if

        label = m.rows.CreateChild("Label")
        label.translation = [28, M3uRowY(row)]
        label.width = 1330
        label.height = 96
        label.vertAlign = "center"
        label.ellipsisText = "..."
        label.color = (ThemeTextRgb() + "FF")
        label.font = M3uFont(42, focused)

        if m.region = "channels"
            channel = m.channels[index]
            text = SafeStr(channel.name)
            groupName = SafeStr(channel.group)
            if groupName <> "" and (m.showGroup or m.showingFavorites) then text = text + "    ·    " + groupName
            label.text = text
            label.translation = [116, M3uRowY(row)]
            label.width = m.railW - 220
            slot = m.rows.CreateChild("Rectangle")
            slot.translation = [16, M3uRowY(row) + 4]
            slot.width = 84
            slot.height = 88
            slot.color = "0x00000055"
            poster = m.rows.CreateChild("Poster")
            poster.translation = [16, M3uRowY(row) + 4]
            poster.width = 84
            poster.height = 88
            poster.loadDisplayMode = "scaleToFit"
            logo = SafeStr(channel.logo)
            if logo <> "" then poster.uri = logo else poster.uri = "pkg:/images/logo_mark.png"
            M3uRenderStar(row, focused, M3uIsFavorite(SafeStr(channel.url)))
        else if m.region = "sections"
            section = m.sections[index]
            label.text = SafeStr(section.label) + "    ·    " + SafeStr(section.count) + " elementos"
            label.width = 1390
        else if m.region = "categories"
            cat = m.cats[index]
            label.text = SafeStr(cat.name) + "    ·    " + SafeStr(cat.count)
            label.width = 1390
        else if index = 0
            leftFocused = focused and not m.serverFocus
            rightFocused = focused and m.serverFocus
            bg.width = 712
            if leftFocused
                bg.color = (ThemeRowFocusRgb() + "FF")
            else
                bg.color = ThemeRowIdleColor()
            end if
            label.text = "+    AGREGAR LISTA POR URL"
            label.width = 660
            label.font = M3uFont(34, leftFocused)
            bg2 = m.rows.CreateChild("Rectangle")
            bg2.translation = [738, M3uRowY(row)]
            bg2.width = 712
            bg2.height = 96
            if rightFocused
                bg2.color = (ThemeRowFocusRgb() + "FF")
            else
                bg2.color = ThemeRowIdleColor()
            end if
            label2 = m.rows.CreateChild("Label")
            label2.translation = [766, M3uRowY(row)]
            label2.width = 660
            label2.height = 96
            label2.vertAlign = "center"
            label2.ellipsisText = "..."
            label2.color = (ThemeTextRgb() + "FF")
            label2.font = M3uFont(34, rightFocused)
            label2.text = "+    AGREGAR SERVIDOR"
        else if index = 1
            label.text = "★    MIS FAVORITOS    ·    " + m.favorites.Count().ToStr() + " canales"
            label.width = 1390
        else
            playlist = m.playlists[index - 2]
            label.text = SafeStr(playlist.name)
            M3uRenderTrash(row, focused)
        end if
    end for
end sub

' Estrella al final de la fila, con el mismo aspecto que la lista de TV en vivo.
' Instrucciones fijas de la parte inferior: como agregar canales a favoritos.
function M3uBottomText() as String
    if m.region = "channels"
        if m.showingFavorites then return "QUITAR DE FAVORITOS: Derecha x2 + OK sobre el canal   ·   BACK: volver a las listas"
        if M3uIsGrid() then return "AGREGAR A FAVORITOS: tecla * sobre la portada   ·   Los verás en ★ MIS FAVORITOS"
        return "AGREGAR A FAVORITOS: Derecha x2 + OK sobre el canal   ·   Los verás en ★ MIS FAVORITOS"
    end if
    return "AGREGAR CANALES A FAVORITOS: abre una lista y en el canal pulsa Derecha x2 + OK   ·   Tecla * en películas"
end function

sub M3uRenderStar(row as Integer, focused as Boolean, isFav as Boolean)
    y = M3uRowY(row) + 25
    if isFav
        star = M3uStarLabel(y, 30, "0xFFD700FF")
        if m.starFocus and focused then star.font = M3uFont(36, true)
    else if m.starFocus and focused
        M3uStarLabel(y, 36, (ThemeIconRgb() + "FF"))
    else if focused and not m.justRemoved
        M3uStarLabel(y, 38, (ThemeIconRgb() + "FF"))
        M3uStarLabel(y, 26, (ThemeAccentRgb() + "FF"))
    end if
end sub

function M3uStarLabel(y as Integer, size as Integer, color as String) as Object
    star = m.rows.CreateChild("Label")
    star.text = "★"
    star.font = M3uFont(size, true)
    star.color = color
    star.translation = [1376 - (1450 - m.railW), y]
    star.width = 56
    star.height = 46
    star.horizAlign = "center"
    star.vertAlign = "center"
    return star
end function

' Papelera aqua al final de la fila de cada lista.
sub M3uRenderTrash(row as Integer, focused as Boolean)
    y = M3uRowY(row)
    if m.trashFocus and focused
        ring = m.rows.CreateChild("Rectangle")
        ring.translation = [1364, y + 16]
        ring.width = 80
        ring.height = 64
        ring.color = (ThemeIconRgb() + "55")
        icon = m.rows.CreateChild("Poster")
        icon.translation = [1374, y + 20]
        icon.width = 60
        icon.height = 56
    else
        icon = m.rows.CreateChild("Poster")
        icon.translation = [1380, y + 26]
        icon.width = 48
        icon.height = 44
    end if
    icon.uri = ThemeTrashUri()
    icon.loadDisplayMode = "scaleToFit"
end sub

function M3uFont(size as Integer, bold as Boolean) as Object
    ckey = size.ToStr() + "r"
    if bold then ckey = size.ToStr() + "b"
    if m.fontCache[ckey] <> invalid then return m.fontCache[ckey]
    font = CreateObject("roSGNode", "Font")
    if bold
        font.uri = "font:BoldSystemFontFile"
    else
        font.uri = "font:SystemFontFile"
    end if
    font.size = size
    m.fontCache[ckey] = font
    return font
end function

function M3uDefaultUa() as String
    return "VLC/3.0.18 LibVLC/3.0.18"
end function

sub M3uAskUrl()
    dialog = CreateObject("roSGNode", "AlexKeyboard")
    dialog.title = "Pega la URL de tu lista M3U / M3U8"
    dialog.buttons = ["Continuar", "Cancelar"]
    if m.lastUrl <> invalid and m.lastUrl <> ""
        dialog.text = m.lastUrl
    else
        dialog.text = "http://"
    end if
    m.urlDialog = dialog
    dialog.ObserveField("buttonSelected", "OnM3uUrlButton")
    dialog.returnFocus = m.top
    m.top.GetScene().AppendChild(dialog)
    dialog.SetFocus(true)
end sub

function M3uNormalizeUrl(text as String) as String
    url = text.Trim()
    ' Quitar espacios y saltos de línea internos (típico al pegar).
    url = url.Replace(" ", "").Replace(Chr(10), "").Replace(Chr(13), "").Replace(Chr(9), "")
    lower = LCase(url)
    ' Prefijo duplicado: "http://https://sitio..."
    if Left(lower, 15) = "http://https://" or Left(lower, 14) = "http://http://"
        url = Mid(url, 8)
        lower = LCase(url)
    end if
    if lower = "" or lower = "http://" or lower = "https://" then return ""
    if Left(lower, 9) = "webcal://" then url = "http://" + Mid(url, 10) : lower = LCase(url)
    if Left(lower, 7) <> "http://" and Left(lower, 8) <> "https://"
        if Instr(1, lower, "://") > 0 then return ""
        url = "http://" + url
    end if
    return url
end function

sub OnM3uUrlButton(event as Object)
    dialog = event.GetRoSGNode()
    if dialog = invalid or m.urlDialog = invalid then return
    typed = SafeStr(dialog.text)
    accepted = (event.GetData() = 0)
    dialog.close = true
    m.urlDialog = invalid
    if not accepted then return

    m.lastUrl = typed.Trim()
    url = M3uNormalizeUrl(typed)
    if url = ""
        M3uShowMessage("URL no válida", "Escribe una dirección completa, por ejemplo http://servidor.com/lista.m3u8")
        return
    end if
    M3uStartFetch(url, "add")
end sub

sub M3uStartFetch(url as String, mode as String)
    M3uCancelFetch()
    task = CreateObject("roSGNode", "M3uTask")
    if task = invalid
        M3uShowMessage("Error", "No se pudo iniciar la descarga.")
        return
    end if
    m.task = task
    m.pendingUrl = url
    m.taskMode = mode
    task.ObserveField("channels", "OnM3uTaskResult")
    task.ObserveField("error", "OnM3uTaskError")
    task.ObserveField("status", "OnM3uTaskStatus")
    task.ObserveField("state", "OnM3uTaskState")
    task.url = url
    task.control = "RUN"
    m.hint.text = "Descargando y leyendo la lista...   (BACK para cancelar)"
    if m.watchdog <> invalid
        m.watchdog.control = "stop"
        m.watchdog.control = "start"
    end if
end sub

sub M3uCancelFetch()
    if m.watchdog <> invalid then m.watchdog.control = "stop"
    if m.stopTimer <> invalid then m.stopTimer.control = "stop"
    if m.task <> invalid
        m.task.UnobserveField("channels")
        m.task.UnobserveField("error")
        m.task.UnobserveField("status")
        m.task.UnobserveField("state")
        m.task.control = "STOP"
        m.task = invalid
    end if
end sub

sub OnM3uWatchdog()
    ' Red de seguridad: si la tarea no responde nunca, no dejar la pantalla congelada.
    if m.task = invalid then return
    M3uCancelFetch()
    RenderM3u()
    M3uFailMessage("Tiempo agotado", "La lista tardó demasiado en cargar. Verifica que el enlace funcione e inténtalo de nuevo.")
end sub

sub OnM3uTaskStatus(event as Object)
    if m.task = invalid then return
    text = SafeStr(event.GetData())
    if text <> "" then m.hint.text = text + "   (BACK para cancelar)"
end sub

sub OnM3uTaskState(event as Object)
    ' Si la tarea termina sin entregar canales ni error (fallo interno), avisar.
    if m.task = invalid then return
    if SafeStr(event.GetData()) = "stop"
        m.pendingStopCheck = true
        M3uCheckTaskStopped()
    end if
end sub

sub M3uCheckTaskStopped()
    ' Dar un instante para que lleguen los campos result/error antes de dar fallo.
    if m.task = invalid then return
    if m.stopTimer = invalid
        m.stopTimer = m.top.CreateChild("Timer")
        m.stopTimer.duration = 1.5
        m.stopTimer.repeat = false
        m.stopTimer.ObserveField("fire", "OnM3uStopTimer")
    end if
    m.stopTimer.control = "stop"
    m.stopTimer.control = "start"
end sub

sub OnM3uStopTimer()
    if m.task = invalid then return
    M3uCancelFetch()
    RenderM3u()
    M3uFailMessage("No se pudo leer la lista", "La lectura terminó de forma inesperada. Revisa que el enlace sea una lista M3U/M3U8 válida.")
end sub

sub OnM3uTaskError(event as Object)
    if m.task = invalid then return
    message = SafeStr(event.GetData())
    if message = "" then return
    M3uCancelFetch()
    RenderM3u()
    M3uFailMessage("No se pudo leer la lista", message)
end sub

sub OnM3uTaskResult(event as Object)
    if m.task = invalid then return
    channels = event.GetData()
    listUa = SafeStr(m.task.userAgent)
    skippedVod = 0
    if m.task.skipped <> invalid then skippedVod = m.task.skipped
    completedUrl = m.pendingUrl
    M3uCancelFetch()

    if channels = invalid or Type(channels) <> "roArray" or channels.Count() = 0
        RenderM3u()
        M3uFailMessage("Lista no compatible", "La respuesta no contiene canales M3U ni un manifiesto HLS reproducible. Comprueba que el enlace sea público y directo.")
        return
    end if
    if listUa <> "" then m.listUa = listUa

    if m.taskMode = "add"
        url = completedUrl
        ' Evitar duplicados: si ya existe, solo se informa.
        exists = false
        for each saved in m.playlists
            if SafeStr(saved.url) = url then exists = true
        end for
        if not exists
            host = url.Replace("https://", "").Replace("http://", "")
            slash = Instr(1, host, "/")
            if slash > 0 then host = Left(host, slash - 1)
            name = "Lista " + (m.playlists.Count() + 1).ToStr()
            if host <> "" then name = host
            sameName = 0
            for each saved in m.playlists
                if Left(SafeStr(saved.name), Len(name)) = name then sameName = sameName + 1
            end for
            if sameName > 0 then name = name + " (" + (sameName + 1).ToStr() + ")"
            m.playlists.Push({ name: name, url: url })
            M3uSaveSaved()
        end if
        m.region = "lists"
        m.trashFocus = false
        m.focus = m.playlists.Count() + 1
        m.offset = 0
        RenderM3u()
        note = ""
        if skippedVod > 0 then note = " (se omitieron " + skippedVod.ToStr() + " películas/series; solo se cargan canales)"
        M3uShowMessage("Lista agregada", channels.Count().ToStr() + " elementos detectados" + note + ". La lista quedó guardada; ábrela con OK.")
    else
        m.playlistName = "Lista"
        if m.selectedPlaylist >= 0 and m.selectedPlaylist < m.playlists.Count()
            m.playlistName = SafeStr(m.playlists[m.selectedPlaylist].name)
        end if
        for each channel in channels
            channel.playlistName = m.playlistName
        end for
        m.allChannels = channels
        m.channels = []
        m.baseChannels = []
        m.searchOrigin = ""
        m.gridMode = false
        m.searchQuery = ""
        m.searchFocus = false
        m.showingFavorites = false
        m.starFocus = false
        m.trashFocus = false
        m.justRemoved = false
        M3uAfterLoad()
    end if
end sub

sub M3uShowMessage(title as String, message as String)
    dialog = CreateObject("roSGNode", "StandardMessageDialog")
    dialog.title = title
    dialog.message = message
    dialog.buttons = ["Aceptar"]
    m.msgDialog = dialog
    dialog.ObserveField("buttonSelected", "OnM3uMessageButton")
    m.top.GetScene().dialog = dialog
end sub

sub OnM3uMessageButton(event as Object)
    dialog = event.GetRoSGNode()
    if dialog <> invalid then dialog.close = true
    m.msgDialog = invalid
end sub

sub M3uShowFavorites()
    m.channels = []
    for each favorite in m.favorites
        m.channels.Push(favorite)
    end for
    m.showingFavorites = true
    m.searchQuery = ""
    m.searchOrigin = ""
    m.gridMode = false
    m.searchFocus = false
    m.starFocus = false
    m.justRemoved = false
    m.playlistName = "Favoritos"
    m.region = "channels"
    m.focus = 0
    m.offset = 0
    RenderM3u()
end sub

function M3uFavoriteIndex(url as String) as Integer
    for i = 0 to m.favorites.Count() - 1
        favorite = m.favorites[i]
        if SafeStr(favorite.url) = url then return i
        backups = favorite.backups
        if backups <> invalid
            for each backup in backups
                if SafeStr(backup.url) = url then return i
            end for
        end if
    end for
    return -1
end function

function M3uFavoriteNameIndex(name as String) as Integer
    wanted = M3uNorm(name)
    for i = 0 to m.favorites.Count() - 1
        if M3uNorm(SafeStr(m.favorites[i].name)) = wanted then return i
    end for
    return -1
end function

function M3uFavoriteStreams(favorite as Object) as Object
    ' El reproductor recibe la lista completa para mostrar el carrusel lateral.
    return m.favorites
end function

function M3uIsFavorite(url as String) as Boolean
    return M3uFavoriteIndex(url) >= 0
end function

sub M3uToggleFavorite(position as Integer)
    if position < 0 or position >= m.channels.Count() then return
    channel = m.channels[position]
    url = SafeStr(channel.url)
    if url = "" then return
    index = M3uFavoriteIndex(url)
    if index >= 0
        favorite = m.favorites[index]
        if SafeStr(favorite.url) = url
            ' Si se quita el enlace principal, promover el primer respaldo.
            backups = favorite.backups
            if backups <> invalid and backups.Count() > 0
                promoted = backups[0]
                favorite.url = promoted.url
                favorite.logo = promoted.logo
                favorite.group = promoted.group
                favorite.playlistName = promoted.playlistName
                favorite.ua = promoted.ua
                favorite.referer = promoted.referer
                backups.Delete(0)
                favorite.backups = backups
            else
                m.favorites.Delete(index)
            end if
        else
            backups = favorite.backups
            if backups <> invalid
                for j = backups.Count() - 1 to 0 step -1
                    if SafeStr(backups[j].url) = url then backups.Delete(j)
                end for
                favorite.backups = backups
            end if
        end if
        M3uSaveFavorites()
        m.starFocus = false
        m.justRemoved = true
        if m.showingFavorites
            m.channels = m.favorites
            if m.focus >= m.channels.Count() and m.focus > 0 then m.focus = m.focus - 1
        end if
    else
        saved = {
            name: SafeStr(channel.name),
            url: url,
            logo: SafeStr(channel.logo),
            group: SafeStr(channel.group),
            playlistName: SafeStr(channel.playlistName)
        }
        if SafeStr(channel.ua) <> "" then saved.ua = SafeStr(channel.ua)
        if SafeStr(channel.referer) <> "" then saved.referer = SafeStr(channel.referer)
        saved.backups = []
        m.favorites.Push(saved)
        M3uSaveFavorites()
        m.justRemoved = false
    end if
    RenderM3u()
end sub

sub M3uPlayChannel(index as Integer)
    if index < 0 or index >= m.channels.Count() then return
    source = m.channels[index]
    if SafeStr(source.url) = "" then return
    channel = {
        name: SafeStr(source.name),
        url: SafeStr(source.url),
        logo: SafeStr(source.logo),
        group: SafeStr(source.group),
        playlistName: SafeStr(source.playlistName),
        ua: SafeStr(source.ua),
        referer: SafeStr(source.referer)
    }
    if channel.ua = ""
        if m.listUa <> "" then channel.ua = m.listUa else channel.ua = M3uDefaultUa()
    end if
    ' La lista en uso se entrega al reproductor para cambiar de canal y armar su menú.
    playQueue = []
    if m.showingFavorites
        playQueue = M3uFavoriteStreams(source)
    else
        playQueue = m.channels
    end if
    m.top.queueUa = channel.ua
    m.top.queueTitle = m.title.text
    m.top.queue = playQueue
    queueIndex = index
    if m.showingFavorites
        favoriteIndex = M3uFavoriteIndex(SafeStr(source.url))
        if favoriteIndex >= 0 then queueIndex = favoriteIndex
    end if
    m.top.queueIndex = queueIndex
    m.top.selectedChannel = channel
end sub

function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function

function ReloadFavorites() as Boolean
    m.favorites = M3uLoadFavorites()
    if m.showingFavorites
        M3uApplyFilter()
        if m.focus >= m.channels.Count() then m.focus = m.channels.Count() - 1
        if m.focus < 0 then m.focus = 0
    end if
    RenderM3u()
    return true
end function

function M3uRowY(row as Integer) as Integer
    return row * 112 + m.rowY0
end function

' Botón "Buscar canal" en la parte superior de la lista abierta.
sub M3uRenderSearchButton()
    if m.searchFocus
        border = m.rows.CreateChild("Rectangle")
        border.translation = [-4, -4]
        border.width = m.railW + 8
        border.height = 80
        border.color = (ThemeIconRgb() + "FF")
    end if
    bg = m.rows.CreateChild("Rectangle")
    bg.translation = [0, 0]
    bg.width = m.railW
    bg.height = 72
    if m.searchFocus
        bg.color = (ThemeRowFocusRgb() + "FF")
    else
        bg.color = ThemeRowIdleColor()
        bar = m.rows.CreateChild("Rectangle")
        bar.translation = [0, 0]
        bar.width = 6
        bar.height = 72
        bar.color = (ThemeIconRgb() + "FF")
    end if
    label = m.rows.CreateChild("Label")
    label.translation = [28, 0]
    label.width = m.railW - 60
    label.height = 72
    label.vertAlign = "center"
    label.ellipsisText = "..."
    label.color = (ThemeTextRgb() + "FF")
    label.font = M3uFont(32, true)
    text = M3uSearchLabel()
    if m.searchQuery <> ""
        text = text + "    ·    Filtro: " + Chr(34) + m.searchQuery + Chr(34) + "  (" + m.channels.Count().ToStr() + " de " + M3uBase().Count().ToStr() + ")"
    end if
    label.text = text
end sub

' Lista completa sobre la que se busca (la de la lista abierta, o los favoritos).
function M3uBase() as Object
    if m.showingFavorites then return m.favorites
    return m.baseChannels
end function

function M3uNorm(text as String) as String
    t = text
    if m.nonAscii.IsMatch(t)
        for i = 0 to m.accFrom.Count() - 1
            t = t.Replace(m.accFrom[i], m.accTo[i])
        end for
    end if
    return LCase(t)
end function

function M3uChannelNorm(channel as Object) as String
    if m.showingFavorites then return M3uNorm(SafeStr(channel.name))
    cached = channel["nrm"]
    if cached = invalid
        cached = M3uNorm(SafeStr(channel.name))
        channel["nrm"] = cached
    end if
    return cached
end function

' Reconstruye m.channels aplicando el texto de búsqueda actual (todas las palabras deben coincidir con el nombre).
sub M3uApplyFilter()
    base = M3uBase()
    result = []
    tokens = []
    if m.searchQuery <> ""
        normQuery = M3uNorm(m.searchQuery)
        for each part in normQuery.Split(" ")
            if part <> "" then tokens.Push(part)
        end for
    end if
    if tokens.Count() = 0
        for each channel in base
            result.Push(channel)
        end for
    else
        for each channel in base
            name = M3uChannelNorm(channel)
            ok = true
            for each token in tokens
                if Instr(1, name, token) = 0
                    ok = false
                    exit for
                end if
            end for
            if ok then result.Push(channel)
        end for
    end if
    m.channels = result
end sub

sub M3uAskSearch()
    dialog = CreateObject("roSGNode", "AlexKeyboard")
    dialog.title = "Buscar por nombre"
    dialog.autoCap = true
    if m.region = "channels"
        dialog.buttons = ["Buscar", "Mostrar todos", "Cancelar"]
        dialog.text = m.searchQuery
    else
        dialog.buttons = ["Buscar", "Cancelar"]
        dialog.text = ""
    end if
    m.searchDialog = dialog
    dialog.ObserveField("buttonSelected", "OnM3uSearchButton")
    dialog.returnFocus = m.top
    m.top.GetScene().AppendChild(dialog)
    dialog.SetFocus(true)
end sub

sub OnM3uSearchButton(event as Object)
    dialog = event.GetRoSGNode()
    if dialog = invalid or m.searchDialog = invalid then return
    typed = SafeStr(dialog.text).Trim()
    choice = event.GetData()
    dialog.close = true
    m.searchDialog = invalid
    if m.region <> "channels"
        ' Búsqueda desde secciones o categorías: abre los resultados.
        if choice = 0 and typed <> "" then M3uRunScopeSearch(typed)
        return
    end if
    if choice = 2 then return
    if choice = 1 then typed = ""
    M3uRunSearch(typed)
end sub

sub M3uRunSearch(query as String)
    previous = m.searchQuery
    m.searchQuery = query
    M3uApplyFilter()
    if query <> "" and m.channels.Count() = 0
        ' Sin resultados: se conserva la lista anterior y se avisa.
        m.searchQuery = previous
        M3uApplyFilter()
        RenderM3u()
        M3uShowMessage("Sin resultados", "Ningún canal de esta lista coincide con " + Chr(34) + query + Chr(34) + ".")
        return
    end if
    m.focus = 0
    m.offset = 0
    m.gridRow0 = 0
    m.gridMode = M3uComputeGrid(m.channels)
    m.starFocus = false
    m.rightCount = 0
    m.justRemoved = false
    m.searchFocus = (m.channels.Count() = 0)
    RenderM3u()
end sub

' ----------------------------------------------------------------------------
' Agregar servidor: servidor, usuario y clave -> arma la lista M3U automáticamente
' ----------------------------------------------------------------------------
sub M3uOpenForm()
    m.formOpen = true
    m.formIdx = 0
    M3uRenderForm()
end sub

sub M3uCloseForm()
    m.formOpen = false
    f = m.top.FindNode("srvForm")
    if f <> invalid then f.visible = false
    RenderM3u()
end sub

sub M3uRenderForm()
    f = m.top.FindNode("srvForm")
    if f = invalid then return
    f.visible = true
    vals = [m.srvServer, m.srvUser, m.srvPass]
    holders = ["Pulsa OK para escribir  (ej. servidor.com:8080)", "Pulsa OK para escribir", "Pulsa OK para escribir"]
    for i = 0 to 2
        id = i.ToStr()
        bg = m.top.FindNode("srvBg" + id)
        val = m.top.FindNode("srvVal" + id)
        cap = m.top.FindNode("srvCap" + id)
        text = vals[i]
        if i = 2 and text <> "" then text = String(Len(text), "*")
        if text = ""
            val.text = holders[i]
            val.color = "0x8A93A6FF"
        else
            val.text = text
            val.color = "0xFFFFFFFF"
        end if
        cap.color = "0xFFFFFFFF"
        if i = m.formIdx
            bg.color = (ThemeRowFocusRgb() + "FF")
        else
            bg.color = "0x1A221AFF"
        end if
    end for
    btnBg = m.top.FindNode("srvBg3")
    if m.formIdx = 3
        btnBg.color = (ThemeRowFocusRgb() + "FF")
    else
        btnBg.color = "0x1A221AFF"
    end if
end sub

function M3uFormKey(key as String) as Boolean
    if key = "back"
        M3uCloseForm()
    else if key = "up"
        if m.formIdx > 0 then m.formIdx = m.formIdx - 1
        M3uRenderForm()
    else if key = "down"
        if m.formIdx < 3 then m.formIdx = m.formIdx + 1
        M3uRenderForm()
    else if key = "OK" or key = "play"
        if m.formIdx < 3
            M3uEditField(m.formIdx)
        else
            M3uSubmitServer()
        end if
    end if
    return true
end function

sub M3uEditField(i as Integer)
    titles = ["Servidor  (ej. servidor.com:8080)", "Usuario", "Clave (contraseña)"]
    current = [m.srvServer, m.srvUser, m.srvPass]
    dialog = CreateObject("roSGNode", "AlexKeyboard")
    dialog.title = titles[i]
    dialog.buttons = ["Aceptar", "Cancelar"]
    text = current[i]
    if i = 0 and text = "" then text = "http://"
    dialog.text = text
    m.fieldDialog = dialog
    m.fieldIdx = i
    dialog.ObserveField("buttonSelected", "OnM3uFieldButton")
    dialog.returnFocus = m.top
    m.top.GetScene().AppendChild(dialog)
    dialog.SetFocus(true)
end sub

sub OnM3uFieldButton(event as Object)
    dialog = event.GetRoSGNode()
    if dialog = invalid or m.fieldDialog = invalid then return
    typed = SafeStr(dialog.text).Trim()
    accepted = (event.GetData() = 0)
    dialog.close = true
    m.fieldDialog = invalid
    if not accepted then return
    if m.fieldIdx = 0
        low = LCase(typed)
        if low = "http://" or low = "https://" then typed = ""
        m.srvServer = typed
    else if m.fieldIdx = 1
        m.srvUser = typed
    else
        m.srvPass = typed
    end if
    ' Pasar al siguiente renglón para llenar el formulario más rápido.
    if m.fieldIdx < 2 then m.formIdx = m.fieldIdx + 1
    M3uRenderForm()
end sub

' Deja el servidor como http(s)://host[:puerto][/ruta] sin barra final ni get.php.
function M3uServerBase(text as String) as String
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

sub M3uSubmitServer()
    base = M3uServerBase(m.srvServer)
    if base = ""
        m.formIdx = 0
        M3uRenderForm()
        M3uShowMessage("Falta el servidor", "Escribe la dirección del servidor, por ejemplo servidor.com:8080")
        return
    end if
    if m.srvUser = ""
        m.formIdx = 1
        M3uRenderForm()
        M3uShowMessage("Falta el usuario", "Escribe el usuario de tu servidor.")
        return
    end if
    if m.srvPass = ""
        m.formIdx = 2
        M3uRenderForm()
        M3uShowMessage("Falta la clave", "Escribe la clave (contraseña) de tu servidor.")
        return
    end if
    url = base + "/get.php?username=" + M3uUrlEncode(m.srvUser) + "&password=" + M3uUrlEncode(m.srvPass) + "&type=m3u_plus&output=ts"
    M3uCloseForm()
    ' Se descarga y valida primero; solo si trae canales queda guardada en Listas M3U.
    M3uStartFetch(url, "add")
end sub

' Codifica texto para usarlo dentro de una URL. Se hace a mano porque roUrlTransfer
' no se puede crear fuera de una Task (en la interfaz hace que la app se cierre).
function M3uUrlEncode(text as String) as String
    keep = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.~"
    out = ""
    for i = 1 to Len(text)
        ch = Mid(text, i, 1)
        if Instr(1, keep, ch) > 0
            out = out + ch
        else
            code = Asc(ch)
            if code < 128
                out = out + M3uPct(code)
            else if code < 2048
                out = out + M3uPct(192 + Int(code / 64)) + M3uPct(128 + (code mod 64))
            else
                out = out + M3uPct(224 + Int(code / 4096)) + M3uPct(128 + (Int(code / 64) mod 64)) + M3uPct(128 + (code mod 64))
            end if
        end if
    end for
    return out
end function

function M3uPct(b as Integer) as String
    digits = "0123456789ABCDEF"
    return "%" + Mid(digits, Int(b / 16) + 1, 1) + Mid(digits, (b mod 16) + 1, 1)
end function

' Si una lista guardada no abre, el aviso ofrece borrarla ahí mismo.
sub M3uFailMessage(title as String, message as String)
    if m.taskMode = "open" and m.selectedPlaylist >= 0 and m.selectedPlaylist < m.playlists.Count()
        dialog = CreateObject("roSGNode", "StandardMessageDialog")
        dialog.title = title
        dialog.message = message
        dialog.buttons = ["Aceptar", "Borrar esta lista"]
        m.failIndex = m.selectedPlaylist
        m.failDialog = dialog
        dialog.ObserveField("buttonSelected", "OnM3uFailButton")
        m.top.GetScene().dialog = dialog
    else
        M3uShowMessage(title, message)
    end if
end sub

sub OnM3uFailButton(event as Object)
    dialog = event.GetRoSGNode()
    choice = event.GetData()
    if dialog <> invalid then dialog.close = true
    m.failDialog = invalid
    if choice = 1 then M3uDeletePlaylist(m.failIndex)
end sub

sub M3uAskListOptions(index as Integer)
    if index < 0 or index >= m.playlists.Count() then return
    dialog = CreateObject("roSGNode", "StandardMessageDialog")
    dialog.title = "Opciones de la lista"
    dialog.message = SafeStr(m.playlists[index].name)
    dialog.buttons = ["Cambiar apodo", "Borrar lista", "Cancelar"]
    m.optIndex = index
    m.optDialog = dialog
    dialog.ObserveField("buttonSelected", "OnM3uOptionsButton")
    m.top.GetScene().dialog = dialog
end sub

sub OnM3uOptionsButton(event as Object)
    dialog = event.GetRoSGNode()
    choice = event.GetData()
    if dialog <> invalid then dialog.close = true
    m.optDialog = invalid
    if choice = 0
        M3uAskNickname(m.optIndex)
    else if choice = 1
        M3uAskDelete(m.optIndex)
    end if
end sub

sub M3uAskNickname(index as Integer)
    if index < 0 or index >= m.playlists.Count() then return
    dialog = CreateObject("roSGNode", "AlexKeyboard")
    dialog.title = "Apodo de la lista"
    dialog.message = "Escribe el nombre con el que quieres ver esta lista."
    dialog.buttons = ["Guardar", "Cancelar"]
    dialog.text = SafeStr(m.playlists[index].name)
    m.nickIndex = index
    m.nickDialog = dialog
    dialog.ObserveField("buttonSelected", "OnM3uNickButton")
    dialog.returnFocus = m.top
    m.top.GetScene().AppendChild(dialog)
    dialog.SetFocus(true)
end sub

sub OnM3uNickButton(event as Object)
    dialog = event.GetRoSGNode()
    if dialog = invalid or m.nickDialog = invalid then return
    typed = SafeStr(dialog.text).Trim()
    accepted = (event.GetData() = 0)
    dialog.close = true
    m.nickDialog = invalid
    if not accepted or typed = "" then return
    index = m.nickIndex
    if index < 0 or index >= m.playlists.Count() then return
    m.playlists[index].name = typed
    M3uSaveSaved()
    RenderM3u()
end sub

sub M3uAskDelete(index as Integer)
    if index < 0 or index >= m.playlists.Count() then return
    dialog = CreateObject("roSGNode", "StandardMessageDialog")
    dialog.title = "Borrar lista"
    dialog.message = SafeStr(m.playlists[index].name)
    dialog.buttons = ["Cancelar", "Borrar"]
    m.delIndex = index
    m.delDialog = dialog
    dialog.ObserveField("buttonSelected", "OnM3uDeleteButton")
    m.top.GetScene().dialog = dialog
end sub

sub OnM3uDeleteButton(event as Object)
    dialog = event.GetRoSGNode()
    choice = event.GetData()
    if dialog <> invalid then dialog.close = true
    m.delDialog = invalid
    if choice = 1 then M3uDeletePlaylist(m.delIndex)
end sub

' ----------------------------------------------------------------------------
' Navegación por secciones y categorías (igual que vienen en el servidor)
' ----------------------------------------------------------------------------
function M3uMaxIndex() as Integer
    if m.region = "channels"
        return m.channels.Count() - 1
    else if m.region = "sections"
        return m.sections.Count() - 1
    else if m.region = "categories"
        return m.cats.Count() - 1
    end if
    return m.playlists.Count() + 1
end function

function M3uKindOf(channel as Object) as String
    k = SafeStr(channel.kind)
    if k = "" then k = "live"
    return k
end function

sub M3uGoLists()
    m.region = "lists"
    m.searchOrigin = ""
    m.gridMode = false
    m.showingFavorites = false
    m.searchFocus = false
    m.searchQuery = ""
    m.channels = []
    m.baseChannels = []
    m.allChannels = []
    m.sections = []
    m.cats = []
    m.focus = 0
    if m.selectedPlaylist >= 0 and m.selectedPlaylist < m.playlists.Count() then m.focus = m.selectedPlaylist + 2
    m.offset = 0
    RenderM3u()
end sub

sub M3uGoSections()
    m.region = "sections"
    m.searchFocus = false
    m.searchQuery = ""
    m.channels = []
    m.baseChannels = []
    m.focus = m.lastKindIdx
    m.offset = 0
    RenderM3u()
end sub

' Se llama al terminar de leer una lista: arma las secciones (en vivo / películas / series).
sub M3uAfterLoad()
    nLive = 0
    nMovie = 0
    nSeries = 0
    for each channel in m.allChannels
        k = M3uKindOf(channel)
        if k = "movie"
            nMovie = nMovie + 1
        else if k = "series"
            nSeries = nSeries + 1
        else
            nLive = nLive + 1
        end if
    end for
    m.sections = []
    if nLive > 0 then m.sections.Push({ id: "live", label: "TV EN VIVO", count: nLive })
    if nMovie > 0 then m.sections.Push({ id: "movie", label: "PELÍCULAS", count: nMovie })
    if nSeries > 0 then m.sections.Push({ id: "series", label: "SERIES", count: nSeries })
    m.kindsSkipped = (m.sections.Count() <= 1)
    m.lastKindIdx = 0
    if m.kindsSkipped
        M3uOpenKind(0)
    else
        m.region = "sections"
        m.focus = 0
        m.offset = 0
        RenderM3u()
    end if
end sub

' Abre una sección y lista sus categorías en el orden del servidor.
sub M3uOpenKind(index as Integer)
    if index < 0 or index >= m.sections.Count() then return
    m.lastKindIdx = index
    section = m.sections[index]
    m.curKind = SafeStr(section.id)
    m.curKindLabel = SafeStr(section.label)

    cats = []
    seen = {}
    total = 0
    for each channel in m.allChannels
        if M3uKindOf(channel) = m.curKind
            g = SafeStr(channel.group)
            if g = "" then g = "SIN CATEGORÍA"
            gk = LCase(g)
            ci = seen[gk]
            if ci = invalid
                seen[gk] = cats.Count()
                cats.Push({ name: g, key: gk, count: 1 })
            else
                cats[ci].count = cats[ci].count + 1
            end if
            total = total + 1
        end if
    end for

    m.cats = [{ name: "TODOS", key: "", count: total }]
    for each c in cats
        m.cats.Push(c)
    end for
    m.catsSkipped = (cats.Count() <= 1)
    m.lastCatIdx = 0
    if m.catsSkipped
        M3uOpenCategory(0)
    else
        m.region = "categories"
        m.focus = 0
        m.offset = 0
        m.channels = []
        m.baseChannels = []
        RenderM3u()
    end if
end sub

' Abre una categoría (0 = todos) y muestra sus canales/películas con su carátula.
sub M3uOpenCategory(index as Integer)
    if index < 0 or index >= m.cats.Count() then return
    m.lastCatIdx = index
    cat = m.cats[index]
    items = []
    for each channel in m.allChannels
        if M3uKindOf(channel) = m.curKind
            if index = 0
                items.Push(channel)
            else
                g = SafeStr(channel.group)
                if g = "" then g = "SIN CATEGORÍA"
                if LCase(g) = SafeStr(cat.key) then items.Push(channel)
            end if
        end if
    end for

    if m.catsSkipped
        m.catTitle = m.curKindLabel + "   ·   " + UCase(m.playlistName)
    else if index = 0
        m.catTitle = "TODOS   ·   " + m.curKindLabel
    else
        m.catTitle = SafeStr(cat.name)
    end if
    m.showGroup = (index = 0 and not m.catsSkipped)

    m.channels = items
    m.baseChannels = items
    m.searchQuery = ""
    m.searchOrigin = ""
    m.gridMode = M3uComputeGrid(items)
    m.gridRow0 = 0
    m.searchFocus = false
    m.showingFavorites = false
    m.region = "channels"
    m.starFocus = false
    m.trashFocus = false
    m.justRemoved = false
    m.focus = 0
    m.offset = 0
    RenderM3u()
end sub


' ----------------------------------------------------------------------------
' Buscar en todos los niveles + portadas en cuadrícula para películas y series
' ----------------------------------------------------------------------------
function M3uHasSearch() as Boolean
    return m.region = "channels" or m.region = "sections" or m.region = "categories"
end function

function M3uKindNoun(kind as String) as String
    if kind = "movie" then return "película"
    if kind = "series" then return "serie"
    return "canal"
end function

function M3uSearchLabel() as String
    if m.region = "sections" then return "Buscar"
    if m.region = "categories" then return "Buscar " + M3uKindNoun(m.curKind)
    if m.showingFavorites then return "Buscar canal"
    if m.searchOrigin = "sections" then return "Buscar"
    return "Buscar " + M3uKindNoun(m.curKind)
end function

' Cuadrícula solo si todo lo mostrado es película o serie (nunca TV en vivo).
function M3uComputeGrid(items as Object) as Boolean
    if items = invalid or items.Count() = 0 then return false
    for each ch in items
        if M3uKindOf(ch) = "live" then return false
    end for
    return true
end function

function M3uIsGrid() as Boolean
    return m.region = "channels" and m.gridMode = true and not m.showingFavorites
end function

' Búsqueda desde secciones (todo el contenido) o categorías (todo el tipo abierto).
sub M3uRunScopeSearch(query as String)
    origin = m.region
    scope = []
    if origin = "sections"
        scope = m.allChannels
    else
        for each ch in m.allChannels
            if M3uKindOf(ch) = m.curKind then scope.Push(ch)
        end for
    end if
    prevBase = m.baseChannels
    m.baseChannels = scope
    m.showingFavorites = false
    m.searchQuery = query
    M3uApplyFilter()
    if m.channels.Count() = 0
        m.baseChannels = prevBase
        m.searchQuery = ""
        m.channels = []
        RenderM3u()
        M3uShowMessage("Sin resultados", "Nada coincide con " + Chr(34) + query + Chr(34) + ".")
        return
    end if
    m.searchOrigin = origin
    if origin = "sections"
        m.catTitle = "RESULTADOS   ·   " + UCase(m.playlistName)
    else
        m.catTitle = m.curKindLabel + "   ·   BÚSQUEDA"
    end if
    m.showGroup = true
    m.gridMode = M3uComputeGrid(m.channels)
    m.gridRow0 = 0
    m.region = "channels"
    m.searchFocus = false
    m.starFocus = false
    m.trashFocus = false
    m.justRemoved = false
    m.rightCount = 0
    m.focus = 0
    m.offset = 0
    RenderM3u()
end sub

' Separa "Título (2026)" en título y año.
function M3uSplitYear(name as String) as Object
    n = Len(name)
    if n > 7 and Right(name, 1) = ")" and Mid(name, n - 5, 1) = "("
        y = Mid(name, n - 4, 4)
        v = Val(y)
        if v >= 1900 and v <= 2100 then return { title: Left(name, n - 6).Trim(), year: y }
    end if
    return { title: name, year: "" }
end function

' Teclas en la cuadrícula de portadas. Devuelve false para que el código normal haga "volver".
function M3uGridKey(key as String) as Boolean
    cols = 5
    total = m.channels.Count()
    if key = "up"
        if m.searchFocus then return true
        if m.focus < cols
            m.searchFocus = true
        else
            m.focus = m.focus - cols
        end if
    else if key = "down"
        if m.searchFocus
            if total > 0
                m.searchFocus = false
                m.focus = 0
            end if
        else if m.focus + cols < total
            m.focus = m.focus + cols
        else if (m.focus \ cols) < ((total - 1) \ cols)
            m.focus = total - 1
        end if
    else if key = "left"
        if m.searchFocus then return false
        if (m.focus mod cols) = 0 then return false
        m.focus = m.focus - 1
    else if key = "right"
        if not m.searchFocus and (m.focus mod cols) < cols - 1 and m.focus + 1 < total then m.focus = m.focus + 1
    else if key = "OK" or key = "play"
        if m.searchFocus
            M3uAskSearch()
        else
            M3uPlayChannel(m.focus)
        end if
        return true
    else if key = "options"
        if not m.searchFocus then M3uToggleFavorite(m.focus)
        return true
    else
        return false
    end if
    m.justRemoved = false
    RenderM3u()
    return true
end function

' Portadas en cuadrícula: estrella (favorito), nota, título y año.
sub M3uRenderGrid()
    cols = 5
    cardW = 228
    posterH = 262
    cardH = 334
    pitchX = 305
    pitchY = 352
    total = m.channels.Count()
    frow = m.focus \ cols
    if frow < m.gridRow0 then m.gridRow0 = frow
    if frow > m.gridRow0 + 1 then m.gridRow0 = frow - 1
    firstIdx = m.gridRow0 * cols
    for n = 0 to cols * 2 - 1
        index = firstIdx + n
        if index >= total then exit for
        x = (n mod cols) * pitchX
        y = 96 + (n \ cols) * pitchY
        focused = (index = m.focus and not m.searchFocus)
        ch = m.channels[index]
        if focused
            ring = m.rows.CreateChild("Rectangle")
            ring.translation = [x - 5, y - 5]
            ring.width = cardW + 10
            ring.height = cardH + 10
            ring.color = (ThemeIconRgb() + "FF")
        end if
        bg = m.rows.CreateChild("Rectangle")
        bg.translation = [x, y]
        bg.width = cardW
        bg.height = cardH
        if focused
            bg.color = (ThemeRowFocusRgb() + "F0")
        else
            bg.color = ThemeRowIdleColor()
        end if
        slot = m.rows.CreateChild("Rectangle")
        slot.translation = [x, y]
        slot.width = cardW
        slot.height = posterH
        slot.color = "0x00000066"
        poster = m.rows.CreateChild("Poster")
        poster.translation = [x, y]
        poster.width = cardW
        poster.height = posterH
        poster.loadDisplayMode = "scaleToFill"
        poster.loadWidth = cardW
        poster.loadHeight = posterH
        logo = SafeStr(ch.logo)
        if logo <> "" then poster.uri = logo else poster.uri = "pkg:/images/logo_mark.png"
        ' Estrella de favorito (arriba a la izquierda)
        sbg = m.rows.CreateChild("Rectangle")
        sbg.translation = [x + 10, y + 10]
        sbg.width = 48
        sbg.height = 48
        sbg.color = "0x000000B8"
        star = m.rows.CreateChild("Label")
        star.translation = [x + 10, y + 10]
        star.width = 48
        star.height = 48
        star.horizAlign = "center"
        star.vertAlign = "center"
        star.font = M3uFont(30, true)
        star.text = "★"
        if M3uIsFavorite(SafeStr(ch.url))
            star.color = "0xFFD700FF"
        else
            star.color = "0xFFFFFFB0"
        end if
        ' Nota (arriba a la derecha), solo si la lista la trae
        rating = SafeStr(ch.rating)
        if rating <> ""
            rbg = m.rows.CreateChild("Rectangle")
            rbg.translation = [x + cardW - 78, y + 10]
            rbg.width = 68
            rbg.height = 40
            rbg.color = "0x1DB520F0"
            rl = m.rows.CreateChild("Label")
            rl.translation = [x + cardW - 78, y + 10]
            rl.width = 68
            rl.height = 40
            rl.horizAlign = "center"
            rl.vertAlign = "center"
            rl.font = M3uFont(24, true)
            rl.color = "0xFFFFFFFF"
            rl.text = Left(rating, 3)
        end if
        parts = M3uSplitYear(SafeStr(ch.name))
        tl = m.rows.CreateChild("Label")
        tl.translation = [x + 10, y + posterH + 4]
        tl.width = cardW - 20
        tl.height = 34
        tl.vertAlign = "center"
        tl.ellipsisText = "..."
        tl.font = M3uFont(22, true)
        tl.color = (ThemeTextRgb() + "FF")
        tl.text = parts.title
        if parts.year <> ""
            yl = m.rows.CreateChild("Label")
            yl.translation = [x + 10, y + posterH + 38]
            yl.width = cardW - 20
            yl.height = 28
            yl.vertAlign = "center"
            yl.font = M3uFont(20, false)
            yl.color = (ThemeTextSoftRgb() + "FF")
            yl.text = "(" + parts.year + ")"
        end if
    end for
end sub
