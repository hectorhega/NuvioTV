' Pantalla de modo ambiente: botones superiores y cuadrícula de portadas.
' Zonas del selector: barra superior y cuadrícula.
sub init()
    m.grid = m.top.findNode("grid")
    m.bg = m.top.findNode("bg")
    m.glowA = m.top.findNode("glowA")
    m.glowB = m.top.findNode("glowB")
    m.ambBack = m.top.findNode("ambBack")
    m.ambFront = m.top.findNode("ambFront")
    m.bgArt = m.top.findNode("bgArt")
    m.artMove = m.top.findNode("artMove")
    m.glowMoveA = m.top.findNode("glowMoveA")
    m.glowMoveB = m.top.findNode("glowMoveB")
    m.titleLabel = m.top.findNode("titleLabel")
    m.statusLabel = m.top.findNode("statusLabel")
    m.loadText = m.top.findNode("loadText")
    m.btnBg = [m.top.findNode("btn0bg"), m.top.findNode("btn1bg"), m.top.findNode("btn2bg")]
    m.btnTxt = [m.top.findNode("btn0txt"), m.top.findNode("btn1txt")]
    m.btnIcon = m.top.findNode("btn2ic")
    m.btnCross = m.top.findNode("btn2x")
    m.btnLvl = m.top.findNode("btn2lbl")
    m.btnTxt[0].text = L("Cambiar modo")
    m.btnTxt[1].text = L("Buscar películas")
    m.loadText.text = L("Cargando más...")
    onLevel()
    m.area = "bar"
    m.barIdx = 0
    m.cols = 6
    m.lastNear = -1
    m.guard = false
    m.keepIdx = 0
    m.guardTimer = m.top.findNode("guardTimer")
    m.guardTimer.observeField("fire", "onGuardEnd")
    ' Foco: el boton de la barra tiene su propio nodo de foco (barFocus), el carril y la cuadricula el suyo.
    ' m.area manda siempre; el vigilante (focusLoop) corrige cualquier foco que se desvie, pero solo
    ' mientras esta pantalla tiene el foco (nunca le quita el foco a un menu o a una ficha que este encima).
    m.barFocus = m.top.findNode("barFocus")
    m.focusLoop = m.top.findNode("focusLoop")
    m.focusLoop.observeField("fire", "onFocusLoop")
    m.barAt = CreateObject("roTimespan")
    m.barAt.Mark()
    m.selAt = CreateObject("roTimespan")
    m.selAt.Mark()
    m.okAt = CreateObject("roTimespan")
    m.okAt.Mark()
    m.refAt = CreateObject("roTimespan")
    m.refAt.Mark()
    m.backAt = CreateObject("roTimespan")
    m.backAt.Mark()
    m.grid.observeField("itemSelected", "onSelected")
    m.grid.observeField("itemFocused", "onItemFocused")
    m.focusGeneration = 0
    m.restoreFocusIndex = -1
    m.restoreFocusGeneration = -1
    m.restoreFocusTimer = m.top.createChild("Timer")
    m.restoreFocusTimer.duration = 0.08
    m.restoreFocusTimer.repeat = false
    m.restoreFocusTimer.observeField("fire", "onRestoreGridFocus")
    m.top.observeField("focusedChild", "onFocusChanged")
    m.spotlight = m.top.findNode("spotlight")
    m.spotlightTitle = m.top.findNode("spotlightTitle")
    m.spotlightDim = m.top.findNode("spotlightDim")
    m.spotlightTimer = m.top.findNode("spotlightTimer")
    m.spotlightAnimation = m.top.findNode("spotlightAnimation")
    m.spotlightTimer.observeField("fire", "onSpotlightDelay")
    m.spotlightTimer.control = "stop"
    m.theme = invalid
    paintBar()
end sub

sub onMood()
    id = m.top.mood
    if id = invalid or id = "" then id = "terror"
    theme = Mood_Theme(id)
    m.theme = theme
    m.bg.color = theme.bg
    m.bgArt.uri = theme.art
    m.glowA.blendColor = theme.ga
    m.glowB.blendColor = theme.gb
    dur = 26.0
    if theme.DoesExist("move") then dur = theme.move
    m.artMove.duration = dur
    m.ambBack.mood = id
    m.ambFront.mood = id
end sub

sub onTitle()
    t = m.top.title
    if m.top.info <> "" then t = t + "  ·  " + m.top.info
    m.titleLabel.text = t
end sub

sub onStatus()
    m.statusLabel.text = m.top.status
    m.statusLabel.visible = m.top.status <> ""
end sub

sub onLoading()
    m.loadText.visible = m.top.loading
end sub

sub onRailTitle()
    ' El titulo del Top 6 ya no se utiliza.
end sub

function RailCount() as integer
    return 0
end function

sub onTopContent()
    ' El Top 6 ya no se muestra en modo ambiente.
end sub

sub onAddTop()
    ' Se ignoran los resultados del carril Top 6; la pantalla usa solo la cuadrícula.
end sub

sub onContent()
    ' El contenido se asigna al abrir el modo. No reiniciar itemFocused aqui:
    ' el observer tambien puede dispararse durante cambios de contenido.
    m.lastNear = -1
    if m.top.content <> invalid
        if m.top.content.hasField("labels") then m.top.content.labels = true else m.top.content.addFields({ labels: true })
    end if
    oldIndex = 0
    if m.grid <> invalid then oldIndex = m.grid.itemFocused
    m.grid.content = m.top.content
    root = m.top.content
    if root <> invalid and root.getChildCount() > 0 and oldIndex > 0
        if oldIndex < root.getChildCount() then m.grid.jumpToItem = oldIndex
    end if
end sub

' Agrega portadas nuevas al final sin reiniciar la cuadricula.
sub onAddItems()
    nodes = m.top.addItems
    root = m.top.content
    if root = invalid or type(nodes) <> "roArray" or nodes.Count() = 0 then return

    if m.area = "grid" and m.grid.isInFocusChain()
        idx = m.grid.itemFocused
        if idx >= 0
            m.keepIdx = idx
            m.guard = true
            m.guardTimer.control = "stop"
            m.guardTimer.control = "start"
            m.restoreFocusIndex = idx
            m.restoreFocusGeneration = m.focusGeneration
            m.restoreFocusTimer.control = "stop"
        else
            m.restoreFocusIndex = -1
        end if
    else
        m.restoreFocusIndex = -1
    end if

    root.appendChildren(nodes)

    ' Restore after SceneGraph has processed appended children; never override new user input.
    if m.restoreFocusIndex >= 0 then m.restoreFocusTimer.control = "start"
end sub

sub onRestoreGridFocus()
    idx = m.restoreFocusIndex
    gen = m.restoreFocusGeneration
    m.restoreFocusIndex = -1
    if idx < 0 or gen <> m.focusGeneration then return
    if not m.top.visible or not m.top.active or m.area <> "grid" then return
    if not m.grid.isInFocusChain() then return
    root = m.top.content
    if root = invalid or idx >= root.getChildCount() then return
    if m.grid.itemFocused <> idx then m.grid.jumpToItem = idx
    m.keepIdx = idx
    m.guard = false
    m.guardTimer.control = "stop"
end sub

sub onGuardEnd()
    m.guard = false
end sub

sub onActive()
    if m.top.active
        m.barIdx = 0
        Mood_TakeBar()
        m.focusLoop.control = "start"
        m.ambBack.active = true
        m.ambFront.active = true
        m.artMove.control = "start"
        m.glowMoveA.control = "start"
        m.glowMoveB.control = "start"
    else
        hideSpotlight()
        m.focusLoop.control = "stop"
        m.guardTimer.control = "stop"
        m.guard = false
        m.ambBack.active = false
        m.ambFront.active = false
        m.artMove.control = "stop"
        m.glowMoveA.control = "stop"
        m.glowMoveB.control = "stop"
    end if
end sub

' Abre una ficha solo si el selector esta de verdad en la cuadricula y no justo despues de usar un boton, volver de una ficha o un doble OK.
sub onSelected()
    hideSpotlight()
    if m.area <> "grid" or not m.grid.isInFocusChain() then return
    if Mood_SelectBlocked() then return
    m.selAt.Mark()
    m.top.event = { type: "select", index: m.grid.itemSelected, rank: false }
end sub

function Mood_SelectBlocked() as boolean
    if m.barAt.TotalMilliseconds() < 900 then return true
    if m.refAt.TotalMilliseconds() < 650 then return true
    if m.selAt.TotalMilliseconds() < 800 then return true
    return false
end function

sub onItemFocused()
    hideSpotlight()
    m.spotlightTimer.control = "start"
    root = m.top.content
    if root = invalid then return
    n = root.getChildCount()
    idx = m.grid.itemFocused
    if idx < 0 then return
    if m.guard and idx = 0 and m.keepIdx > 0
        m.grid.jumpToItem = m.keepIdx
        return
    end if
    if m.guard then m.keepIdx = idx
    if idx >= n - m.cols * 2 and m.lastNear <> n
        m.lastNear = n
        m.top.event = { type: "near", count: n }
    end if
end sub

sub hideSpotlight()
    if m.spotlightTimer <> invalid then m.spotlightTimer.control = "stop"
    if m.spotlightAnimation <> invalid then m.spotlightAnimation.control = "stop"
    if m.spotlight <> invalid then m.spotlight.visible = false
    if m.spotlightTitle <> invalid
        m.spotlightTitle.visible = false
        m.spotlightTitle.text = ""
        m.spotlightTitle.opacity = 0.0
    end if
    if m.spotlightDim <> invalid
        m.spotlightDim.opacity = 0.0
        m.spotlightDim.visible = false
    end if
end sub

sub onSpotlightDelay()
    if not m.top.visible or not m.top.active or m.area <> "grid" then return
    idx = m.grid.itemFocused
    root = m.top.content
    if root = invalid or idx < 0 or idx >= root.getChildCount() then return
    item = root.getChild(idx)
    if item = invalid or not item.hasField("HDPosterUrl") then return
    uri = item.HDPosterUrl
    if uri = invalid or uri = "" then return
    titleText = ""
    if item.hasField("title") and item.title <> invalid then titleText = item.title

    ' Igual que Más: espera 3 segundos, oscurece el fondo y expande la portada al 100%.
    m.spotlightAnimation.control = "stop"
    m.spotlight.uri = uri
    m.spotlight.scale = [0.88, 0.88]
    m.spotlight.opacity = 0.0
    m.spotlightTitle.text = titleText
    m.spotlightTitle.opacity = 0.0
    m.spotlightTitle.visible = titleText <> ""
    m.spotlightDim.opacity = 0.0
    m.spotlightDim.visible = true
    m.spotlight.visible = true
    m.spotlightAnimation.control = "start"
end sub

' Si el foco real no coincide con la zona activa (barra o cuadricula), lo devuelve a su sitio.
sub onFocusChanged()
    Mood_FixFocus()
end sub

sub onFocusLoop()
    Mood_FixFocus()
end sub

sub Mood_FixFocus()
    if not m.top.visible or not m.top.active then return
    ' Si el foco esta en otro panel (menu de modos, ficha...) no se le quita.
    if not m.top.isInFocusChain() then return
    if m.area = "grid"
        root = m.top.content
        if root = invalid or root.getChildCount() = 0
            ' Durante una carga asincrona no mandar el foco a la barra.
            if not m.top.loading then return
        else if not m.grid.hasFocus()
            m.grid.setFocus(true)
        end if
    else if not m.barFocus.hasFocus()
        m.barFocus.setFocus(true)
    end if
end sub

' Cambia la zona activa entre la barra superior y la cuadricula.
sub Mood_SetArea(area as string)
    if area <> "grid" then hideSpotlight()
    m.area = area
    root = m.top.topContent
    if root <> invalid and root.hasField("hasFocus") then root.hasFocus = false
    paintBar()
end sub

' Lleva el selector (y el foco real) al boton de la barra.
sub Mood_TakeBar()
    Mood_SetArea("bar")
    m.barAt.Mark()
    m.barFocus.setFocus(true)
end sub

sub Mood_TakeGrid()
    root = m.top.content
    if root = invalid or root.getChildCount() = 0 then return
    Mood_SetArea("grid")
    m.grid.setFocus(true)
end sub

sub Mood_TakeRail()
    Mood_TakeGrid()
end sub

sub onFocusBar()
    Mood_TakeBar()
end sub

sub onMuted()
    onLevel()
end sub

' Boton de volumen: bocina + porcentaje (0, 25, 50, 75, 100). En 0 se ve una cruz roja y "Sin audio".
sub onLevel()
    lv = m.top.level
    bg = m.top.findNode("btn2bg")
    if lv <= 0
        ' En 0: cruz roja en lugar de la bocina y el texto "Sin audio".
        m.btnIcon.visible = false
        m.btnCross.translation = [860, 14]
        m.btnCross.width = 44
        m.btnCross.height = 44
        m.btnCross.visible = true
        m.btnLvl.translation = [916, 0]
        m.btnLvl.width = 200
        m.btnLvl.text = L("Sin audio")
        if bg <> invalid then bg.width = 290
    else
        m.btnIcon.uri = "pkg:/images/ic_vol_on.png"
        m.btnIcon.visible = true
        m.btnCross.visible = false
        m.btnLvl.translation = [908, 0]
        m.btnLvl.width = 120
        m.btnLvl.text = lv.ToStr() + "%"
        if bg <> invalid then bg.width = 176
    end if
end sub

sub paintBar()
    for i = 0 to 2
        on = m.area = "bar" and m.barIdx = i
        if on
            m.btnBg[i].blendColor = "0xFFFFFFFF"
        else
            m.btnBg[i].blendColor = "0x000000B0"
        end if
        if i < 2
            if on then m.btnTxt[i].color = "0x000000FF" else m.btnTxt[i].color = "0xFFFFFFFF"
        else
            if on then m.btnIcon.blendColor = "0x000000FF" else m.btnIcon.blendColor = "0xFFFFFFFF"
            if on then m.btnLvl.color = "0x000000FF" else m.btnLvl.color = "0xFFFFFFFF"
        end if
    end for
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if key = "up" or key = "down" or key = "left" or key = "right"
        m.focusGeneration = m.focusGeneration + 1
    end if
    if key = "back"
        ' Detener solicitudes pendientes inmediatamente; el contenido existente permanece navegable.
        m.top.event = { type: "pauseLoad" }
        if m.area <> "bar"
            ' Primer Atras: el selector sube al boton "Cambiar modo" desde cualquier portada.
            m.guard = false
            Mood_GoBar()
            m.backAt.Mark()
        else
            ' Segundo Atras (desde la barra): salir al inicio. Un Atras mantenido no se salta el paso intermedio.
            if m.backAt.TotalMilliseconds() < 400 then return true
            m.top.event = { type: "back" }
        end if
        return true
    end if
    if m.area = "bar"
        if key = "left"
            if m.barIdx > 0
                m.barIdx = m.barIdx - 1
                paintBar()
            end if
        else if key = "right"
            if m.barIdx < 2
                m.barIdx = m.barIdx + 1
                paintBar()
            end if
        else if key = "down"
            Mood_TakeRail()
        else if key = "OK"
            ' Un OK mantenido no repite el boton (evita abrir y cerrar el menu en bucle).
            if m.okAt.TotalMilliseconds() < 450 then return true
            m.okAt.Mark()
            if m.barIdx = 0
                m.top.event = { type: "mode" }
            else if m.barIdx = 1
                m.top.event = { type: "search" }
            else
                m.top.event = { type: "mute" }
            end if
        end if
        return true
    end if
    if key = "up"
        curPos = m.grid.itemFocused
        if curPos < 0 then curPos = 0
        ' Solo subir desde la primera fila lleva a la barra; las demás filas
        ' conservan la navegación vertical nativa del MarkupGrid.
        if curPos < m.cols
            Mood_GoBar()
            return true
        end if
        return false
    end if
    ' Atajo: Rebobinar / Repetir / Opciones llevan al boton "Cambiar modo" desde cualquier fila.
    if key = "rewind" or key = "replay" or key = "options"
        Mood_GoBar()
        return true
    end if
    ' La navegación de la cuadrícula la gestiona MarkupGrid; no consumir estas teclas.
    if key = "left" or key = "right" or key = "down" then return false
    return false
end function

' Lleva el selector al boton "Cambiar modo".
sub Mood_GoBar()
    m.barIdx = 0
    Mood_TakeBar()
end sub

' Devuelve el foco a donde estaba tras volver de la ficha o del menu de modos.
sub onRefocus()
    if not m.top.visible then return
    m.refAt.Mark()
    if m.area = "grid"
        Mood_TakeGrid()
        if m.area = "grid" then return
    end if
    Mood_TakeBar()
end sub
