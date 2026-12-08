' ---------------------------------------------------------------------------
' Logos de plataformas EN LUGAR del nombre de los carriles (Inicio, Películas
' y Series). Solo Netflix, Disney, HBO/Max, Prime, Paramount y Apple TV.
' Los logos son archivos locales (pkg:/images/logos), ya redimensionados para
' caber en el espacio del nombre; no dependen de TMDB ni de internet.
' El nombre de texto de esos carriles se oculta; el resto de carriles no cambia.
' Solo dibuja encima: no cambia contenido, addons ni enlaces.
' ---------------------------------------------------------------------------

function Logos_Key(title as string) as string
    t = LCase(title.Trim())
    ' Carriles "Trending Movies" (Inicio y Películas) y "Trending Series" (Series).
    if Left(t, 15) = "trending movies" then return "trendmovies"
    if Left(t, 15) = "trending series" then return "trendseries"
    ' En Series los carriles se llaman "Series Netflix", "Series Disney+", etc.
    if Left(t, 7) = "series " then t = Mid(t, 8).Trim()
    if Left(t, 7) = "netflix" then return "netflix"
    if Left(t, 6) = "disney" then return "disney"
    if Left(t, 3) = "hbo" or Left(t, 3) = "max" then return "max"
    if Left(t, 5) = "prime" or Left(t, 6) = "amazon" then return "prime"
    if Left(t, 9) = "paramount" then return "paramount"
    if Left(t, 8) = "apple tv" or Left(t, 7) = "appletv" then return "apple"
    if Left(t, 4) = "hulu" then return "hulu"
    if Left(t, 11) = "crunchyroll" then return "crunchyroll"
    if Left(t, 5) = "starz" then return "starz"
    return ""
end function

' Tamaño (px, pantalla FHD) de cada logo: igual al del archivo, para que se vea nítido.
function Logos_Info(key as string) as object
    if key = "trendmovies" then return { w: 270, h: 52 }
    if key = "trendseries" then return { w: 253, h: 52 }
    if key = "netflix" then return { w: 159, h: 44 }
    if key = "disney" then return { w: 160, h: 88 }
    if key = "max" then return { w: 239, h: 42 }
    if key = "prime" then return { w: 248, h: 76 }
    if key = "paramount" then return { w: 148, h: 88 }
    if key = "apple" then return { w: 151, h: 76 }
    if key = "hulu" then return { w: 125, h: 50 }
    if key = "crunchyroll" then return { w: 273, h: 50 }
    if key = "starz" then return { w: 211, h: 48 }
    return { w: 0, h: 0 }
end function

function Logos_Active() as boolean
    if m.homeRows = invalid then return false
    if m.page <> "home" then return false
    if not m.homeRows.visible then return false
    return Home_Mode() <> "grid"
end function

function Logos_Pool() as object
    if m.logoPool = invalid
        layer = m.top.findNode("homePage").createChild("Group")
        layer.id = "logoLayer"
        m.logoPool = []
        for i = 0 to 11
            p = layer.createChild("Poster")
            p.width = 40
            p.height = 40
            p.loadDisplayMode = "scaleToFit"
            p.visible = false
            m.logoPool.Push(p)
        end for
    end if
    return m.logoPool
end function

' Se llama cada vez que cambian las filas del Inicio/Películas/Series.
sub Logos_Labels(rows as object)
    offsets = []
    m.logoRows = []
    root = rows.content
    m.logoContent = root
    active = Logos_Active() and root <> invalid
    if active
        for i = 0 to root.getChildCount() - 1
            k = Logos_Key(Str_Of(root.getChild(i).title))
            if k <> ""
                ' El nombre de texto se manda fuera de pantalla; el logo ocupa su lugar.
                offsets.Push([2400, 18])
                m.logoRows.Push({ idx: i, key: k })
            else
                offsets.Push([8, 18])
            end if
        end for
    end if
    if offsets.Count() = 0 then offsets.Push([8, 18])
    rows.rowLabelOffset = offsets
    Logos_Position()
end sub

function Logos_H(heights as object, i as integer) as integer
    if i < heights.Count() then return heights[i]
    return heights[heights.Count() - 1]
end function

function Logos_Off(heights as object, idx as integer) as float
    total = 0.0
    for k = 0 to idx - 1
        total = total + Logos_H(heights, k) + 10
    end for
    return total
end function

sub Logos_Position()
    pool = Logos_Pool()
    for each p in pool
        p.visible = false
    end for
    if m.logoRows = invalid or m.logoRows.Count() = 0 or not Logos_Active() then return
    rows = m.homeRows
    if m.logoContent = invalid or rows.content = invalid or not rows.content.isSameNode(m.logoContent) then return
    heights = rows.rowHeights
    if type(heights) <> "roArray" or heights.Count() = 0 then return
    cur = rows.currFocusRow
    if cur < 0 then cur = 0
    base = Int(cur)
    frac = cur - base
    offCur = Logos_Off(heights, base) + frac * (Logos_H(heights, base) + 10)
    top = rows.translation[1]
    limit = top + rows.numRows * 390
    n = 0
    for each e in m.logoRows
        if n >= pool.Count() then exit for
        y = top + Logos_Off(heights, e.idx) - offCur
        if y >= top - 8 and y + 60 <= limit
            p = pool[n]
            info = Logos_Info(e.key)
            p.width = info.w
            p.height = info.h
            p.uri = "pkg:/images/logos/" + e.key + ".png"
            p.translation = [160, y - 13 - Int(info.h / 2)]
            p.visible = true
            n = n + 1
        end if
    end for
end sub
