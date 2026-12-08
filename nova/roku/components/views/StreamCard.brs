sub init()
    m.bg = m.top.findNode("bg")
    m.name = m.top.findNode("name")
    m.desc = m.top.findNode("desc")
    m.addonLogo = m.top.findNode("addonLogo")
    m.addonName = m.top.findNode("addonName")
    m.badges = m.top.findNode("badges")
    m.name.font.size = 30
    m.desc.font.size = 24
    m.addonName.font.size = 24
    m.images = []
end sub

sub onContent()
    item = m.top.itemContent
    if item = invalid then return
    m.name.translation = [28, 14]
    m.name.text = item.sname
    m.name.maxLines = 1
    m.desc.translation = [28, 56]
    m.desc.maxLines = 2
    m.desc.height = 56
    m.desc.text = item.sdesc
    m.desc.visible = item.sdesc <> ""

    x = 720
    logo = CardText(item.slogo)
    m.addonLogo.visible = logo <> ""
    if logo <> ""
        m.addonLogo.uri = logo
        m.addonLogo.translation = [720, 14]
        x = 772
    end if
    m.addonName.text = item.saddon
    m.addonName.translation = [x, 14]
    buildBadges(item)
    m.badges.translation = [720, 66]
    onFocus()
end sub

function CardText(v as dynamic) as string
    if v = invalid then return ""
    if GetInterface(v, "ifString") <> invalid then return v
    return ""
end function

sub buildBadges(item as object)
    m.badges.removeChildrenIndex(m.badges.getChildCount(), 0)
    m.images = []
    m.cursor = 0
    hasImages = false
    if type(item.badges) = "roArray"
        for each b in item.badges
            if CardText(b.i) <> ""
                img = m.badges.createChild("Poster")
                img.height = 34
                img.width = 34
                img.loadDisplayMode = "scaleToFit"
                img.loadHeight = 68
                img.translation = [m.cursor, 0]
                img.observeField("loadStatus", "onBadgeLoaded")
                img.uri = b.i
                m.images.Push(img)
                m.cursor = m.cursor + 34 + 10
                hasImages = true
            else
                addChip(CardText(b.n), CardText(b.c), CardText(b.t))
            end if
        end for
    end if
    if type(item.chips) = "roArray" and not hasImages
        for each c in item.chips
            addChip(c, "", "")
        end for
    end if
end sub

sub addChip(text as string, color as string, textColor as string)
    if text = "" then return
    g = m.badges.createChild("Group")
    g.translation = [m.cursor, 0]
    pill = g.createChild("Poster")
    pill.uri = "pkg:/images/pill34.9.png"
    pill.height = 34
    if color <> "" then pill.blendColor = color else pill.blendColor = "0xFFFFFF26"
    label = g.createChild("Label")
    label.font = "font:SmallestBoldSystemFont"
    label.font.size = 20
    label.text = text
    label.height = 34
    label.vertAlign = "center"
    label.translation = [14, 0]
    if textColor <> "" then label.color = textColor else label.color = "0xFFFFFFFF"
    w = Int(label.boundingRect().width) + 28
    pill.width = w
    m.cursor = m.cursor + w + 10
end sub

sub onBadgeLoaded(event as object)
    img = event.getRoSGNode()
    if img.loadStatus <> "ready" or img.bitmapHeight <= 0 then return
    target = Int(img.bitmapWidth * 34 / img.bitmapHeight)
    if target < 20 then target = 20
    if target > 200 then target = 200
    img.width = target
    Badges_Layout()
end sub

sub Badges_Layout()
    x = 0
    for i = 0 to m.badges.getChildCount() - 1
        child = m.badges.getChild(i)
        child.translation = [x, 0]
        if child.subtype() = "Poster"
            w = child.width
        else
            w = child.getChild(0).width
        end if
        x = x + Int(w) + 10
    end for
    m.cursor = x
end sub

sub onFocus()
    m.bg.blendColor = "0xFFFFFF10"
    m.name.color = "0xFFFFFFFF"
    m.desc.color = "0xE8E8F0FF"
    m.addonName.color = "0xD8D8E2FF"
end sub
