' Tarjeta "Más" al final de cada carril + pantalla completa con todas las portadas.
' Al bajar en la pantalla se piden más portadas al catálogo (paginación con skip).

sub More_Decorate(root as object)
    if root = invalid then return
    for i = 0 to root.getChildCount() - 1
        More_AddCard(root.getChild(i))
    end for
end sub

function More_Type(item as dynamic) as string
    if item = invalid or not item.hasField("itemType") then return ""
    return Str_Of(item.itemType)
end function

function More_Key(item as object) as string
    id = ""
    if item.hasField("metaId") then id = Str_Of(item.metaId)
    if id = "" then return "t:" + Str_Of(item.title)
    return More_Type(item) + ":" + id
end function

sub More_AddCard(row as object)
    if row = invalid or row.getChildCount() = 0 then return
    if Cw_IsRow(row) or row.id = "herocar" then return
    shape = "poster"
    if row.hasField("shape") and Str_Of(row.shape) <> "" then shape = Str_Of(row.shape)
    if shape = "hero" then return
    if row.hasField("gridPart") and row.gridPart > 0 then return
    first = row.getChild(0)
    if More_Type(first) = "folder" or Cloud_IsItem(first) then return
    last = row.getChild(row.getChildCount() - 1)
    if More_Type(last) = "seeall" then return
    card = row.createChild("ContentNode")
    card.title = L("Más")
    card.addFields({
        itemType: "seeall"
        metaId: ""
        videoId: ""
        background: ""
        metaLine: ""
        episodeLabel: ""
        progress: 0.0
        altIds: ""
        logo: ""
        rating: ""
        fallback: ""
        idx: row.getChildCount() - 1
        badge: ""
        kicker: ""
        subtitle: ""
        watched: false
        portrait: ""
    })
end sub

function More_Catalog(row as object) as dynamic
    key = Home_RowKey(row)
    if key = "" then return invalid
    if type(m.catalogs) = "roArray"
        for each c in m.catalogs
            if type(c) = "roAssociativeArray" and Str_Of(c.key) = key then return c
        end for
    end if
    return More_TmdbCatalog(key)
end function

' Carriles de plataforma (Netflix, Disney+, HBO/Max, Prime, Paramount+, Apple TV, Hulu, Crunchyroll):
' no vienen de un addon, así que se paginan directo con TMDB discover por plataforma.
function More_TmdbCatalog(key as string) as dynamic
    parts = key.Split(":")
    if parts.Count() < 3 or parts[0] <> "tmdb-provider" then return invalid
    ids = { netflix: "8", disney: "337", max: "1899", prime: "119", paramount: "531", apple: "350", hulu: "15", crunchyroll: "283" }
    pk = LCase(parts[1])
    if not ids.DoesExist(pk) then return invalid
    media = "movie"
    if parts[2] = "series" then media = "tv"
    return { tmdb: true, provider: ids[pk], media: media, skip: true }
end function

function More_Info(count as integer) as string
    return count.ToStr() + " " + L("títulos")
end function

sub More_Open(rows as object, focus as dynamic)
    if rows = invalid or rows.content = invalid then return
    if type(focus) <> "roArray" or focus.Count() < 1 then return
    row = rows.content.getChild(focus[0])
    if row = invalid then return
    hideExpanded()
    Gif_Hide()
    shape = "poster"
    if row.hasField("shape") and Str_Of(row.shape) <> "" then shape = Str_Of(row.shape)
    root = CreateObject("roSGNode", "ContentNode")
    root.addFields({ shape: shape })
    seen = {}
    for i = 0 to row.getChildCount() - 1
        item = row.getChild(i)
        if More_Type(item) <> "seeall"
            root.appendChild(Grid_Copy(item))
            seen[More_Key(item)] = true
        end if
    end for
    cat = More_Catalog(row)
    canPage = cat <> invalid and Bool_Of(cat.skip, false)
    m.moreState = { cat: cat, skip: 0, pages: 0, idle: 0, loading: false, more: canPage, seen: seen, task: invalid }
    title = Str_Of(row.title)
    m.moreScreen.shape = shape
    m.moreScreen.title = title
    m.moreScreen.accent = m.accent
    m.moreScreen.content = root
    m.moreScreen.info = More_Info(root.getChildCount())
    m.moreScreen.loading = false
    m.moreOpen = true
    m.moreScreen.visible = true
    m.moreScreen.active = true
    m.moreScreen.setFocus(true)
    if canPage then More_Load()
end sub

sub More_Load()
    st = m.moreState
    if st = invalid or st.cat = invalid or st.loading or not st.more then return
    cat = st.cat
    task = CreateObject("roSGNode", "DiscoverTask")
    if Bool_Of(cat.tmdb, false)
        task.tmdbProvider = Str_Of(cat.provider)
        task.tmdbMedia = Str_Of(cat.media)
        task.page = st.pages + 1
    else
        task.base = cat.base
        task.kind = cat.kind
        task.catalogId = cat.id
        task.filter = Str_Of(cat.filter)
        task.skip = st.skip
    end if
    task.screen = "home"
    task.observeField("result", "onMoreResult")
    st.loading = true
    st.task = task
    m.moreScreen.loading = true
    task.control = "RUN"
end sub

sub onMoreResult(event as object)
    task = event.getRoSGNode()
    st = m.moreState
    if st = invalid or st.task = invalid or not task.isSameNode(st.task) then return
    st.task = invalid
    st.loading = false
    m.moreScreen.loading = false
    r = task.result
    if type(r) <> "roAssociativeArray" or type(r.items) <> "roArray" then r = { items: [], count: 0 }
    root = m.moreScreen.content
    added = 0
    fresh = []
    if root <> invalid
        tmp = CreateObject("roSGNode", "ContentNode")
        for each it in r.items
            key = Str_Of(it.kind) + ":" + Str_Of(it.metaId)
            if not st.seen.DoesExist(key)
                st.seen[key] = true
                Content_Item(tmp, it)
                fresh.Push(tmp.getChild(tmp.getChildCount() - 1))
                added = added + 1
            end if
        end for
    end if
    count = ToInt(r.count, 0)
    st.skip = st.skip + count
    st.pages = st.pages + 1
    ' La primera página repite lo que ya mostraba el carril; desde la segunda, si no hay nada nuevo se detiene
    if st.cat <> invalid and Bool_Of(st.cat.tmdb, false)
        ' TMDB: sigue cargando mientras haya páginas; solo se detiene tras 4 páginas seguidas sin nada nuevo
        if added > 0 then st.idle = 0 else st.idle = st.idle + 1
        st.more = count > 0 and not Bool_Of(r.done, false) and st.idle < 4
    else
        st.more = count > 0 and (added > 0 or st.pages < 2)
    end if
    if root <> invalid
        if added > 0 then m.moreScreen.addItems = fresh
        m.moreScreen.info = More_Info(root.getChildCount())
        if st.more and root.getChildCount() < 40 then More_Load()
    end if
end sub

sub onMoreEvent(event as object)
    ev = event.getData()
    if type(ev) <> "roAssociativeArray" then return
    if ev.type = "back"
        More_Close()
    else if ev.type = "near"
        More_Load()
    else if ev.type = "select"
        More_Select(ToInt(ev.index, -1))
    end if
end sub

sub More_Select(index as integer)
    root = m.moreScreen.content
    if root = invalid or index < 0 or index >= root.getChildCount() then return
    item = root.getChild(index)
    if More_Type(item) = "folder" or More_Type(item) = "seeall" then return
    openDetails(item)
end sub

sub More_Close()
    if not m.moreOpen then return
    m.moreOpen = false
    if m.moreState <> invalid and m.moreState.task <> invalid then m.moreState.task.unobserveField("result")
    m.moreState = invalid
    m.moreScreen.active = false
    m.moreScreen.visible = false
    m.moreScreen.loading = false
    m.moreScreen.content = CreateObject("roSGNode", "ContentNode")
    focusCurrent()
end sub
