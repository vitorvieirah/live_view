-- ==========================================================
-- MEM - MOTOR DE LETRAS (VERSÃO ESTÁVEL)
-- ==========================================================

local str_no_text = "--XR-NO-TEXT--"
local ext_name = "XR_Lyrics"
local track_alvo = "lyrics"

-- ------------------------------------------------------------
-- BUSCA TRACK DE LETRAS
-- ------------------------------------------------------------
function GetLyricsTrack()

    local count_tracks = reaper.CountTracks(0)

    for i = 0, count_tracks - 1 do

        local track = reaper.GetTrack(0, i)
        local _, track_name = reaper.GetTrackName(track)

        if track_name:lower() == track_alvo then
            return track
        end

    end

    return nil

end


-- ------------------------------------------------------------
-- ITEM NA POSIÇÃO DO PLAY
-- ------------------------------------------------------------
function GetTrackItemAtPos(track, pos)

    local count_items = reaper.GetTrackNumMediaItems(track)

    for i = 0, count_items - 1 do

        local item = reaper.GetTrackMediaItem(track, i)

        local item_pos = reaper.GetMediaItemInfo_Value(item, "D_POSITION")
        local item_len = reaper.GetMediaItemInfo_Value(item, "D_LENGTH")

        if pos >= item_pos and pos < (item_pos + item_len) then
            return item
        end

    end

    return nil

end


-- ------------------------------------------------------------
-- PRÓXIMO ITEM (PRÓXIMA FRASE)
-- ------------------------------------------------------------
function GetNextTrackItem(track, pos)

    local count_track_items = reaper.GetTrackNumMediaItems(track)

    local next_item = nil
    local next_pos = math.huge

    for i = 0, count_track_items - 1 do

        local item = reaper.GetTrackMediaItem(track, i)
        local item_pos = reaper.GetMediaItemInfo_Value(item, "D_POSITION")

        if item_pos > pos and item_pos < next_pos then

            next_pos = item_pos
            next_item = item

        end

    end

    return next_item

end


-- ------------------------------------------------------------
-- ENVIA TODAS AS REGIÕES DO PROJETO
-- ------------------------------------------------------------
function SendAllRegions()

    local retval, num_markers, num_regions = reaper.CountProjectMarkers(0)

    local list = {}

    for i = 0, num_markers + num_regions - 1 do

        local retval, isrgn, pos, rgnend, name =
        reaper.EnumProjectMarkers(i)

        if isrgn then
            table.insert(list, name or "")
        end

    end

    reaper.SetProjExtState(0, ext_name, "regions_all", table.concat(list,"|"))

end


-- ------------------------------------------------------------
-- PROCESSAMENTO DAS LETRAS
-- ------------------------------------------------------------
function ProcessItemNotes(item, ext_key, text_anterior)

    if not item then

        reaper.SetProjExtState(0, ext_name, ext_key, str_no_text)
        return nil

    end

    local item_notes = reaper.ULT_GetMediaItemNote(item):gsub("\r?\n", "<br>")

    if item_notes ~= text_anterior then

        local valor_final = (item_notes == "") and str_no_text or item_notes

        reaper.SetProjExtState(0, ext_name, ext_key, valor_final)

    end

    return item_notes

end


-- ------------------------------------------------------------
-- DADOS VISUAIS (REGIÕES)
-- ------------------------------------------------------------
function UpdateVisualData(cur_pos)

    local markeridx, regionidx = reaper.GetLastMarkerAndCurRegion(0, cur_pos)

    if regionidx ~= -1 then

        local retval, isrgn, rgnstart, rgnend, name =
        reaper.EnumProjectMarkers(regionidx)

        if isrgn then

            local progresso = ((cur_pos - rgnstart) / (rgnend - rgnstart)) * 100

            reaper.SetProjExtState(0, ext_name, "region_pct", tostring(progresso))

            reaper.SetProjExtState(0, ext_name, "region_name", name or "")

            local retval2, isrgn2, rgnstart2, rgnend2, name2 =
            reaper.EnumProjectMarkers(regionidx + 1)

            if isrgn2 then
                reaper.SetProjExtState(0, ext_name, "next_region", name2 or "")
            else
                reaper.SetProjExtState(0, ext_name, "next_region", "")
            end

        end

    else

        reaper.SetProjExtState(0, ext_name, "region_pct", "0")
        reaper.SetProjExtState(0, ext_name, "region_name", "")
        reaper.SetProjExtState(0, ext_name, "next_region", "")

    end

end


-- ------------------------------------------------------------
-- LOOP PRINCIPAL
-- ------------------------------------------------------------
function Main()

    local cur_pos = reaper.GetPlayState() > 0
        and reaper.GetPlayPosition()
        or reaper.GetCursorPosition()

    UpdateVisualData(cur_pos)

    if reaper.ValidatePtr(lyrics_track, 'MediaTrack*') then

        local item = GetTrackItemAtPos(lyrics_track, cur_pos)

        last_notes = ProcessItemNotes(item, "text", last_notes)

        local next_item = GetNextTrackItem(lyrics_track, cur_pos)

        last_next_notes = ProcessItemNotes(next_item, "next", last_next_notes)

    else

        lyrics_track = GetLyricsTrack()

    end

    reaper.defer(Main)

end


-- ------------------------------------------------------------
-- LIMPEZA AO ENCERRAR SCRIPT
-- ------------------------------------------------------------
function OnExit()

    reaper.SetProjExtState(0, ext_name, "text", "")
    reaper.SetProjExtState(0, ext_name, "next", "")
    reaper.SetProjExtState(0, ext_name, "region_pct", "0")
    reaper.SetProjExtState(0, ext_name, "region_name", "")
    reaper.SetProjExtState(0, ext_name, "next_region", "")
    reaper.SetProjExtState(0, ext_name, "regions_all", "")

end


-- ------------------------------------------------------------
-- INICIALIZAÇÃO
-- ------------------------------------------------------------

reaper.ClearConsole()

lyrics_track = GetLyricsTrack()

if lyrics_track then

    SendAllRegions()

    reaper.atexit(OnExit)

    Main()

else

    reaper.MB(
        'Track "'..track_alvo..'" não encontrada!',
        "MEM Lyrics Error",
        0
    )

end