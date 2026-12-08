' ---------------------------------------------------------------------------
' DEPORTES: carriles de los addons de deportes + botón "Buscar" (teclado).
' Usa la página de búsqueda en modo deportes (m.sportsMode).
' ---------------------------------------------------------------------------

sub Sports_Enter()
    m.sportsMode = true
    m.sportsSearching = false
    m.sportsFocus = "button"
    m.area = "page"
    showPage("search")
    m.nav.active = "sports"
end sub

sub Sports_Layout(list as boolean)
    if list
        m.searchRows.translation = [152, 280]
        m.searchRows.itemSize = [1760, 400]
        m.searchStatus.translation = [160, 420]
        m.searchStatus.width = 1600
    else
        m.searchRows.translation = [792, 80]
        m.searchRows.itemSize = [1100, 440]
        m.searchRows.rowItemSize = [[220, 330]]
        m.searchRows.rowHeights = []
        m.searchRows.showRowLabel = [true]
        m.searchStatus.translation = [800, 420]
        m.searchStatus.width = 1000
    end if
end sub

sub Sports_Apply()
    if m.searchGrid <> invalid then m.searchGrid.visible = false
    btn = m.top.findNode("sportsButton")
    heading = m.top.findNode("searchHeading")
    holder = m.top.findNode("keyboardHolder")
    hint = m.top.findNode("searchHint")
    if not Bool_Of(m.sportsMode, false)
        heading.text = L("Buscar")
        holder.visible = true
        hint.visible = true
        btn.visible = false
        Disc_Location()
        Sports_Layout(false)
        if Bool_Of(m.sportsShown, false)
            m.searchRows.content = CreateObject("roSGNode", "ContentNode")
            m.searchRows.visible = false
            m.sportsShown = false
            Search_Idle()
        end if
        return
    end if
    heading.text = L("Deportes")
    hint.visible = false
    m.discoverButton.visible = false
    m.recent.visible = false
    if Bool_Of(m.sportsSearching, false)
        holder.visible = true
        btn.visible = false
        Sports_Layout(false)
        if Bool_Of(m.sportsShown, false)
            m.searchRows.content = CreateObject("roSGNode", "ContentNode")
            m.searchRows.visible = false
            m.sportsShown = false
        end if
    else
        holder.visible = false
        btn.visible = true
        m.top.findNode("sportsButtonText").font.size = 28
        m.top.findNode("sportsButtonText").text = L("Buscar")
        Sports_ButtonPaint(false)
        Sports_Layout(true)
        Sports_ShowList(false)
    end if
end sub

sub Sports_ButtonPaint(on as boolean)
    bg = m.top.findNode("sportsButtonBg")
    tx = m.top.findNode("sportsButtonText")
    ic = m.top.findNode("sportsButtonIcon")
    if on
        bg.blendColor = "0xFFFFFFFF"
        tx.color = "0x000000FF"
        ic.blendColor = "0x000000FF"
    else
        bg.blendColor = "0x131813FF"
        tx.color = "0xF2F2F7FF"
        ic.blendColor = "0xD8D8E0FF"
    end if
end sub

sub Sports_ShowList(allowLoad as boolean)
    m.lastQuery = ""
    has = m.sportsRoot <> invalid and m.sportsRoot.getChildCount() > 0
    if has
        Sports_SetRows()
        m.searchRows.visible = true
        m.searchStatus.visible = false
        m.sportsShown = true
    else
        m.searchRows.visible = false
        if Bool_Of(m.sportsLoading, false)
            m.searchStatus.text = L("Cargando deportes...")
        else if Bool_Of(m.sportsLoaded, false)
            m.searchStatus.text = L("No se encontraron carriles de deportes en tus addons.")
        else
            m.searchStatus.text = L("Cargando deportes...")
        end if
        m.searchStatus.visible = true
    end if
    if not Bool_Of(m.sportsLoading, false) and not has and not Bool_Of(m.sportsLoaded, false) then Sports_Load()
    if allowLoad and not Bool_Of(m.sportsLoading, false) and not has then Sports_Load()
end sub

' Asigna los carriles de deportes SIN mandar el selector al primer carril.
' Los carriles llegan por tandas (early y content) y cada tanda es un nodo nuevo: reasignar
' el contenido reiniciaba el selector. Aqui se conserva el carril y la columna enfocados.
sub Sports_SetRows()
    root = m.sportsRoot
    cur = m.searchRows.content
    if cur <> invalid and cur.isSameNode(root)
        applyRowSizes(m.searchRows)
        return
    end if
    focusKey = ""
    focusCol = 0
    f = m.searchRows.rowItemFocused
    if cur <> invalid and cur.getChildCount() > 0 and type(f) = "roArray" and f.Count() > 1
        if f[0] >= 0 and f[0] < cur.getChildCount()
            focusKey = Home_RowKey(cur.getChild(f[0]))
            focusCol = f[1]
        end if
    end if
    hadFocus = m.searchRows.isInFocusChain()
    m.searchRows.content = root
    applyRowSizes(m.searchRows)
    if focusKey <> ""
        target = -1
        for i = 0 to root.getChildCount() - 1
            if Home_RowKey(root.getChild(i)) = focusKey then target = i
        end for
        if target >= 0
            last = root.getChild(target).getChildCount() - 1
            if focusCol > last then focusCol = last
            if focusCol < 0 then focusCol = 0
            m.searchRows.jumpToRowItem = [target, focusCol]
        end if
    end if
    if hadFocus then m.searchRows.setFocus(true)
end sub

sub Sports_Load()
    if m.sportsTask <> invalid
        m.sportsTask.unobserveField("content")
        m.sportsTask.unobserveField("early")
        m.sportsTask.control = "STOP"
    end if
    m.sportsLoading = true
    m.sportsTask = CreateObject("roSGNode", "CatalogTask")
    m.sportsTask.kindFilter = "sports"
    m.sportsTask.observeField("early", "onSportsContent")
    m.sportsTask.observeField("content", "onSportsContent")
    m.sportsTask.control = "RUN"
end sub

sub onSportsContent(event as object)
    task = event.getRoSGNode()
    if m.sportsTask = invalid or not task.isSameNode(m.sportsTask) then return
    content = event.getData()
    final = event.getField() = "content"
    if final
        m.sportsLoading = false
        m.sportsLoaded = true
    end if
    if content <> invalid and content.getChildCount() > 0 then m.sportsRoot = content
    if Bool_Of(m.sportsMode, false) and not Bool_Of(m.sportsSearching, false) and m.page = "search"
        Sports_ShowList(false)
    end if
end sub

sub Sports_StartSearch()
    m.sportsSearching = true
    Sports_ButtonPaint(false)
    m.keyboard.text = ""
    m.searchFocus = "keyboard"
    Sports_Apply()
    Recent_Refresh()
    Search_Idle()
    focusPage()
end sub

sub Sports_StopSearch()
    m.searchTimer.control = "stop"
    if m.searchTask <> invalid
        m.searchTask.unobserveField("row")
        m.searchTask.unobserveField("done")
        m.searchTask.control = "STOP"
        m.searchTask = invalid
    end if
    m.sportsSearching = false
    m.sportsFocus = "button"
    m.lastQuery = ""
    m.keyboard.text = ""
    Sports_Apply()
    focusPage()
end sub

' En deportes los carriles viven en searchRows (no en searchGrid): searchHasResults()
' mira la cuadrícula de búsqueda y siempre daba false, por eso no se podía bajar a los carriles.
function Sports_HasRows() as boolean
    root = m.searchRows.content
    return root <> invalid and root.getChildCount() > 0
end function

function Sports_Key(key as string) as boolean
    btn = m.top.findNode("sportsButton")
    if m.sportsFocus <> "rows" or not m.searchRows.isInFocusChain()
        if key = "OK"
            Sports_StartSearch()
            return true
        end if
        if key = "down" and Sports_HasRows() and m.searchRows.visible
            m.sportsFocus = "rows"
            Sports_ButtonPaint(false)
            m.searchRows.setFocus(true)
            return true
        end if
        if key = "left" or key = "back"
            Sports_ButtonPaint(false)
            focusNav()
            return true
        end if
        return true
    end if
    if key = "up"
        m.sportsFocus = "button"
        btn.setFocus(true)
        Sports_ButtonPaint(true)
        return true
    end if
    if key = "left" or key = "back"
        focusNav()
        return true
    end if
    return false
end function

' ---- orden de los carriles de deportes -------------------------------------
' 1) eventos/deportes en vivo (fútbol primero)  2) canales de fútbol en vivo
' 3) canales de fútbol  4) otros canales y deportes.
' Carriles de películas/series nunca entran (se filtran en CatalogTask).
