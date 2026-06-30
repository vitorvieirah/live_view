-- ==========================================================
-- 🎧 MEM - MOTOR HÍBRIDO (V18.2 - TOTALMENTE PRESERVADO)
-- ==========================================================

local str_no_text = "--XR-NO-TEXT--"
local EXT_NAME = "XR_Lyrics"
local TRACK_LYRICS = "lyrics"
local TRACK_CHORDS = "chords"
local TRACK_DYN    = "dynamics"
local TRACK_CUES   = "cues"
local TRACK_NOTES = "notes"

-- 🔥 Antecipações:
local ANTECIPACAO_SEGUNDOS = 0.5
local ANTECIPACAO_LYRICS = 1

local last_notes = ""
local last_next_notes = ""

-- ==========================================================
-- 🔎 UTILITÁRIOS DE BUSCA E TRACKS
-- ==========================================================

function GetTrackByName(name)
    local count = reaper.CountTracks(0)
    for i = 0, count - 1 do
        local tr = reaper.GetTrack(0, i)
        local _, tr_name = reaper.GetTrackName(tr)
        if tr_name:lower() == name:lower() then return tr end
    end
    return nil
end

function GetSortedItems(track)
    local items = {}
    local count = reaper.GetTrackNumMediaItems(track)
    for i = 0, count - 1 do
        table.insert(items, reaper.GetTrackMediaItem(track, i))
    end
    table.sort(items, function(a, b)
        return reaper.GetMediaItemInfo_Value(a, "D_POSITION") <
               reaper.GetMediaItemInfo_Value(b, "D_POSITION")
    end)
    return items
end

function GetTrackItemAtPos(track, pos)
    if not track then return nil end
    local count_items = reaper.GetTrackNumMediaItems(track)
    for i = 0, count_items - 1 do
        local item = reaper.GetTrackMediaItem(track, i)
        local item_pos = reaper.GetMediaItemInfo_Value(item, "D_POSITION")
        local item_len = reaper.GetMediaItemInfo_Value(item, "D_LENGTH")
        if pos >= item_pos and pos < (item_pos + item_len) then return item end
    end
    return nil
end

function GetNextTrackItem(track, pos)
    if not track then return nil end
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

function GetCurrentAndNextChordItem(track, pos)
    local items = GetSortedItems(track)
    for i = 1, #items do
        local item = items[i]
        local start = reaper.GetMediaItemInfo_Value(item, "D_POSITION")
        local len   = reaper.GetMediaItemInfo_Value(item, "D_LENGTH")
        if pos >= start and pos < (start + len) then
            return item, items[i + 1]
        end
    end
    return nil, nil
end

-- ==========================================================
-- 🧠 LÓGICA DE CIFRAS (IGUAL AO V1 QUE FUNCIONA)
-- ==========================================================

function ParseChords(text)
    local chords = {}
    for chord in text:gmatch("([^|]+)") do
        chord = chord:gsub("^%s*(.-)%s*$", "%1") -- trim
        table.insert(chords, chord)
    end
    return chords
end

function SendChordsToViewer(chords, idx, progress, next_chords, trigger)
    local total = #chords
    for i = 0, total - 1 do
        reaper.SetProjExtState(0, EXT_NAME, "grid_chord_" .. i, chords[i + 1])
    end
    reaper.SetProjExtState(0, EXT_NAME, "cycle_count", tostring(total))
    reaper.SetProjExtState(0, EXT_NAME, "chord_active_idx", tostring(idx))
    
    -- ESTA LINHA ABAIXO É A CHAVE: dyn_progress enviando valor 0-100
    reaper.SetProjExtState(0, EXT_NAME, "dyn_progress", tostring(progress * 100))
    
    for i = 0, 11 do
        reaper.SetProjExtState(0, EXT_NAME, "next_chord_" .. i, next_chords[i + 1] or "")
    end
    reaper.SetProjExtState(0, EXT_NAME, "trigger_next", trigger and "1" or "0")
end

function ProcessChords(pos)
    local track = GetTrackByName(TRACK_CHORDS)
    if not track then return end

    local item, next_item = GetCurrentAndNextChordItem(track, pos)
    if not item then next_item = GetNextTrackItem(track, pos) end

    local ANTECIPACAO_PADRAO = 0.5 
    local ANTECIPACAO_AVISO_VAZIO = 2.0

    -- 🟡 ETAPA 1: CURSOR NO VAZIO
    if not item then
        if next_item then
            local next_start = reaper.GetMediaItemInfo_Value(next_item, "D_POSITION")
            local tempo_para_entrar = next_start - pos
            local next_text = reaper.ULT_GetMediaItemNote(next_item) or ""
            local next_chords = ParseChords(next_text)

            if #next_chords > 0 then
                if tempo_para_entrar > ANTECIPACAO_AVISO_VAZIO then
                    SendChordsToViewer(next_chords, -1, 0, next_chords, false)
                elseif tempo_para_entrar > ANTECIPACAO_PADRAO then
                    SendChordsToViewer(next_chords, -1, 0, next_chords, true)
                else
                    SendChordsToViewer(next_chords, 0, 0, next_chords, false)
                end
                return
            end
        end
        SendChordsToViewer({}, -1, 0, {}, false)
        return
    end

    -- 🟢 ETAPA 2: CICLO ATIVO
    local start = reaper.GetMediaItemInfo_Value(item, "D_POSITION")
    local len   = reaper.GetMediaItemInfo_Value(item, "D_LENGTH")
    local text = reaper.ULT_GetMediaItemNote(item) or ""
    local chords = ParseChords(text)
    local total = #chords
    if total == 0 then return end

    local tempo_restante = (start + len) - pos

    local next_chords = {}
    if next_item then
        local next_text = reaper.ULT_GetMediaItemNote(next_item) or ""
        next_chords = ParseChords(next_text)
    end

    -- 🔴 ETAPA 3: TRANSIÇÃO PADRONIZADA (V1)
    if tempo_restante <= ANTECIPACAO_PADRAO and #next_chords > 0 then
        SendChordsToViewer(next_chords, 0, 0, next_chords, true)
        return
    end

    local pos_shift = pos + ANTECIPACAO_PADRAO
    local progress = (pos_shift - start) / len
    
    if progress < 0 then progress = 0 end
    if progress > 1 then progress = 1 end

    local idx = math.floor(progress * total)
    if idx >= total then idx = total - 1 end

    local trigger = (idx == total - 1)
    SendChordsToViewer(chords, idx, progress, next_chords, trigger)
end

-- ==========================================================
-- 📊 LÓGICA DE DINÂMICA (PRESERVADO)
-- ==========================================================

function ProcessDynamics(pos)
    local tr = GetTrackByName(TRACK_DYN)
    local val = "0"
    local pos_antecipada = pos + 0.5 
    if tr then
        local item = GetTrackItemAtPos(tr, pos_antecipada)
        if item then
            local txt = reaper.ULT_GetMediaItemNote(item)
            val = txt:match("%d+") or "1"
        end
    end
    reaper.SetProjExtState(0, EXT_NAME, "dyn_value", val)
end

-- ==========================================================
-- 📢 LÓGICA DE CUES (PRESERVADO)
-- ==========================================================

function ProcessCues(pos)
    local tr = GetTrackByName(TRACK_CUES)
    local txt_cue = ""
    local is_cue_alert = "0" -- Criamos um alerta específico para Cue
    
    local item = tr and GetTrackItemAtPos(tr, pos)
    if item then
        txt_cue = reaper.ULT_GetMediaItemNote(item)
        is_cue_alert = "1" -- Se tem item na track de cue, ativa o alerta
    else
        local _, regionidx = reaper.GetLastMarkerAndCurRegion(0, pos)
        local retval, isrgn, rgnstart, rgnend, name = reaper.EnumProjectMarkers(regionidx + 1)
        if isrgn and name ~= "" then txt_cue = name end
        is_cue_alert = "0" -- Região não precisa piscar
    end
    
    reaper.SetProjExtState(0, EXT_NAME, "cue_display", txt_cue)
    reaper.SetProjExtState(0, EXT_NAME, "cue_alert", is_cue_alert) -- ENVIE ISSO
end

-- ==========================================================
-- 📝 LÓGICA DE NOTAS TÉCNICAS (POST-IT)
-- ==========================================================

function ProcessNotes(pos)
    local track = GetTrackByName(TRACK_NOTES)
    if not track then return end

    local item = GetTrackItemAtPos(track, pos)
    local note_text = ""
    local tags_on_radar = "" -- Nova variável para o radar
    local ANTECIPACAO_POSTIT = 2.0 

    if item then
        note_text = reaper.ULT_GetMediaItemNote(item):gsub("\r?\n", "<br>")
    else
        local next_item = GetNextTrackItem(track, pos)
        if next_item then
            local next_start = reaper.GetMediaItemInfo_Value(next_item, "D_POSITION")
            if (next_start - pos) <= ANTECIPACAO_POSTIT then
                note_text = reaper.ULT_GetMediaItemNote(next_item):gsub("\r?\n", "<br>")
                
                -- Captura as tags (ex: [KEYS], [GUITAR]) para o HTML decidir se pisca
                for tag in note_text:gmatch("%[(.-)%]") do
                    tags_on_radar = tags_on_radar .. "[" .. tag .. "]"
                end
            end
        end
    end

    reaper.SetProjExtState(0, EXT_NAME, "personal_notes_raw", note_text)
    reaper.SetProjExtState(0, EXT_NAME, "tags_on_radar", tags_on_radar)
end

-- ==========================================================
-- 🎤 LÓGICA DO CANTOR (PRESERVADO)
-- ==========================================================

function SendAllRegions()
    local retval, num_markers, num_regions = reaper.CountProjectMarkers(0)
    local list = {}
    for i = 0, num_markers + num_regions - 1 do
        local retval, isrgn, pos, rgnend, name = reaper.EnumProjectMarkers(i)
        if isrgn then table.insert(list, name or "") end
    end
    reaper.SetProjExtState(0, EXT_NAME, "regions_all", table.concat(list,"|"))
end

function ProcessItemNotes(item, ext_key, text_anterior)
    if not item then
        reaper.SetProjExtState(0, EXT_NAME, ext_key, str_no_text)
        return nil
    end
    local item_notes = reaper.ULT_GetMediaItemNote(item):gsub("\r?\n", "<br>")
    if item_notes ~= text_anterior then
        local valor_final = (item_notes == "") and str_no_text or item_notes
        reaper.SetProjExtState(0, EXT_NAME, ext_key, valor_final)
    end
    return item_notes
end

function UpdateVisualData(cur_pos)
    local markeridx, regionidx = reaper.GetLastMarkerAndCurRegion(0, cur_pos)
    if regionidx ~= -1 then
        local retval, isrgn, rgnstart, rgnend, name = reaper.EnumProjectMarkers(regionidx)
        if isrgn then
            local tempo_restante_rgn = rgnend - cur_pos
            local progresso = ((cur_pos - rgnstart) / (rgnend - rgnstart)) * 100
            if tempo_restante_rgn <= 0.5 then progresso = 100 end
            reaper.SetProjExtState(0, EXT_NAME, "region_pct", tostring(progresso))
            reaper.SetProjExtState(0, EXT_NAME, "region_name", name or "")
            local retval2, isrgn2, rgnstart2, rgnend2, name2 = reaper.EnumProjectMarkers(regionidx + 1)
            if isrgn2 then
                reaper.SetProjExtState(0, EXT_NAME, "next_region", name2 or "")
            else
                reaper.SetProjExtState(0, EXT_NAME, "next_region", "")
            end
        end
    else
        reaper.SetProjExtState(0, EXT_NAME, "region_pct", "0")
        reaper.SetProjExtState(0, EXT_NAME, "region_name", "")
        reaper.SetProjExtState(0, EXT_NAME, "next_region", "")
    end
end

function ProcessLyrics(pos)
    if not reaper.ValidatePtr(lyrics_track, 'MediaTrack*') then
        lyrics_track = GetTrackByName(TRACK_LYRICS)
        if not lyrics_track then return end
    end
    local items_sorted = GetSortedItems(lyrics_track)
    local item_atual, item_proximo, item_depois = nil, nil, nil
    for i = 1, #items_sorted do
        local start = reaper.GetMediaItemInfo_Value(items_sorted[i], "D_POSITION")
        local len = reaper.GetMediaItemInfo_Value(items_sorted[i], "D_LENGTH")
        if pos >= start and pos < (start + len) then
            item_atual = items_sorted[i]
            item_proximo = items_sorted[i+1]
            item_depois = items_sorted[i+2]
            break
        end
    end
    if not item_atual then 
        item_proximo = GetNextTrackItem(lyrics_track, pos)
        if item_proximo then
            for i = 1, #items_sorted do
                if items_sorted[i] == item_proximo then
                    item_depois = items_sorted[i+1]
                    break
                end
            end
        end
    end
    local item_para_exibir = item_atual
    local item_para_preview = item_proximo
    if item_atual then
        local item_end = reaper.GetMediaItemInfo_Value(item_atual, "D_POSITION") + 
                         reaper.GetMediaItemInfo_Value(item_atual, "D_LENGTH")
        if (item_end - pos) <= ANTECIPACAO_LYRICS and item_proximo then
            item_para_exibir = item_proximo
            item_para_preview = item_depois
        end
    elseif item_proximo then
        local item_start = reaper.GetMediaItemInfo_Value(item_proximo, "D_POSITION")
        if (item_start - pos) <= ANTECIPACAO_LYRICS then
            item_para_exibir = item_proximo
            item_para_preview = item_depois
        end
    end
    last_notes = ProcessItemNotes(item_para_exibir, "text", last_notes)
    last_next_notes = ProcessItemNotes(item_para_preview, "next", last_next_notes)
end

-- ==========================================================
-- 🔄 LÓGICA DO PROJETO
-- ==========================================================
function ProcessProjectName()
    -- Obtém o nome do projeto
    local proj_name = reaper.GetProjectName(0, "")

    -- Verifica se proj_name é nulo ou está vazio (projeto sem nome salvo)
    if not proj_name or proj_name == "" then
        proj_name = "Projeto Sem Nome"
    else
        -- Remove a extensão .rpp com segurança
        -- Usamos gsub para remover apenas se existir no final
        proj_name = proj_name:gsub("%.rpp$", "")
    end

    reaper.SetProjExtState(0, EXT_NAME, "project_name", proj_name)
end
-- ==========================================================
-- 🔄 LOOP PRINCIPAL
-- ==========================================================

function Main()
    local cur_pos = reaper.GetPlayState() > 0 
                    and reaper.GetPlayPosition() 
                    or reaper.GetCursorPosition()

    ProcessProjectName()                
    UpdateVisualData(cur_pos)
    ProcessLyrics(cur_pos)
    ProcessChords(cur_pos)
    ProcessDynamics(cur_pos)
    ProcessCues(cur_pos)
    ProcessNotes(cur_pos)

    reaper.defer(Main)
end

function OnExit()
    reaper.SetProjExtState(0, EXT_NAME, "text", "")
    reaper.SetProjExtState(0, EXT_NAME, "next", "")
    reaper.SetProjExtState(0, EXT_NAME, "region_pct", "0")
    reaper.SetProjExtState(0, EXT_NAME, "region_name", "")
    reaper.SetProjExtState(0, EXT_NAME, "next_region", "")
    reaper.SetProjExtState(0, EXT_NAME, "regions_all", "")
    reaper.SetProjExtState(0, EXT_NAME, "dyn_value", "0")
    reaper.SetProjExtState(0, EXT_NAME, "cue_display", "")
    reaper.SetProjExtState(0, EXT_NAME, "trigger_next", "0")
    reaper.SetProjExtState(0, EXT_NAME, "dyn_progress", "0")
    reaper.SetProjExtState(0, EXT_NAME, "postit_alert", "0")
    reaper.SetProjExtState(0, EXT_NAME, "cue_alert", "0")
    reaper.SetProjExtState(0, EXT_NAME, "project_name", "")
    reaper.SetProjExtState(0, EXT_NAME, "personal_notes_raw", "")
end

reaper.ClearConsole()
lyrics_track = GetTrackByName(TRACK_LYRICS)

if lyrics_track or GetTrackByName(TRACK_CHORDS) then
    SendAllRegions()
    reaper.atexit(OnExit)
    Main()
else
    reaper.MB('Tracks "'..TRACK_LYRICS..'" ou "'..TRACK_CHORDS..'" não encontradas!', "MEM Error", 0)
end